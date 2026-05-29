import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/data_channel.dart';
import '../data/qr_bootstrap.dart';
import '../domain/event_log.dart';
import '../domain/sync_event.dart';

final multiplayerTransportProvider = Provider<DataChannelTransport>((ref) {
  return InMemoryDataChannelTransport.instance;
});

final qrBootstrapCodecProvider = Provider<QrBootstrapCodec>((ref) {
  return const JsonQrBootstrapCodec();
});

final multiplayerSessionControllerProvider = NotifierProvider<
    MultiplayerSessionController, MultiplayerSessionState>(
  MultiplayerSessionController.new,
);

enum MultiplayerConnectionStatus {
  disconnected,
  hosting,
  joined,
}

class MultiplayerSessionState {
  const MultiplayerSessionState({
    required this.deviceId,
    required this.players,
    required this.status,
    required this.eventLog,
    required this.totals,
    this.sessionId,
    this.bootstrapPayload,
    this.lastError,
  });

  factory MultiplayerSessionState.initial() {
    final String deviceId = _newId(prefix: 'peer');
    return MultiplayerSessionState(
      deviceId: deviceId,
      players: const <int>[1, 2],
      status: MultiplayerConnectionStatus.disconnected,
      eventLog: const <MultiplayerSyncEvent>[],
      totals: const <int, int>{1: 0, 2: 0},
    );
  }

  final String deviceId;
  final List<int> players;
  final MultiplayerConnectionStatus status;
  final String? sessionId;
  final String? bootstrapPayload;
  final List<MultiplayerSyncEvent> eventLog;
  final Map<int, int> totals;
  final String? lastError;

  MultiplayerSessionState copyWith({
    String? deviceId,
    List<int>? players,
    MultiplayerConnectionStatus? status,
    String? sessionId,
    String? bootstrapPayload,
    List<MultiplayerSyncEvent>? eventLog,
    Map<int, int>? totals,
    String? lastError,
    bool clearError = false,
  }) {
    return MultiplayerSessionState(
      deviceId: deviceId ?? this.deviceId,
      players: players ?? this.players,
      status: status ?? this.status,
      sessionId: sessionId ?? this.sessionId,
      bootstrapPayload: bootstrapPayload ?? this.bootstrapPayload,
      eventLog: eventLog ?? this.eventLog,
      totals: totals ?? this.totals,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

class MultiplayerSessionController extends Notifier<MultiplayerSessionState> {
  late ConflictSafeEventLog _eventLog;
  DataChannelPeer? _peer;
  StreamSubscription<String>? _incomingSubscription;

  @override
  MultiplayerSessionState build() {
    final MultiplayerSessionState initial = MultiplayerSessionState.initial();
    _eventLog = ConflictSafeEventLog(localDeviceId: initial.deviceId);
    ref.onDispose(() async {
      await _incomingSubscription?.cancel();
      await _peer?.dispose();
    });
    return initial;
  }

  Future<void> setPlayersCount(int count) async {
    final int safeCount = count.clamp(2, 6);
    final List<int> players = List<int>.generate(safeCount, (int i) => i + 1);
    state = state.copyWith(
      players: players,
      totals: _eventLog.computeTotals(players: players),
    );
  }

  Future<void> startHosting() async {
    await _disconnect();
    final String sessionId = _newId(prefix: 'session');
    final DataChannelTransport transport = ref.read(multiplayerTransportProvider);
    final DataChannelPeer peer = await transport.host(
      sessionId: sessionId,
      peerId: state.deviceId,
    );
    _attachPeer(peer);

    final QrBootstrapCodec codec = ref.read(qrBootstrapCodecProvider);
    final String payload = codec.encode(
      MultiplayerBootstrapToken(
        sessionId: sessionId,
        hostPeerId: state.deviceId,
        issuedAtEpochMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );

    state = state.copyWith(
      status: MultiplayerConnectionStatus.hosting,
      sessionId: sessionId,
      bootstrapPayload: payload,
      clearError: true,
    );
  }

  Future<void> joinFromBootstrap(String payload) async {
    try {
      await _disconnect();
      final QrBootstrapCodec codec = ref.read(qrBootstrapCodecProvider);
      final MultiplayerBootstrapToken token = codec.decode(payload);

      final DataChannelTransport transport = ref.read(multiplayerTransportProvider);
      final DataChannelPeer peer = await transport.join(
        sessionId: token.sessionId,
        peerId: state.deviceId,
      );
      _attachPeer(peer);

      state = state.copyWith(
        status: MultiplayerConnectionStatus.joined,
        sessionId: token.sessionId,
        bootstrapPayload: payload,
        clearError: true,
      );
    } on Object catch (error) {
      state = state.copyWith(
        lastError: 'Failed to join: $error',
      );
    }
  }

  Future<void> addScoreDelta({
    required int playerId,
    required int delta,
    String reason = 'manual_adjustment',
  }) async {
    final MultiplayerSyncEvent event = _eventLog.appendScoreDelta(
      playerId: playerId,
      pointsDelta: delta,
      reason: reason,
    );
    await _broadcastEvents(<MultiplayerSyncEvent>[event]);
    _refreshState();
  }

  Future<void> undoLatestScoringEvent() async {
    final Iterable<MultiplayerSyncEvent> scoreEvents = state.eventLog.reversed
        .where((MultiplayerSyncEvent event) => event.type == MultiplayerEventType.scoreDelta);
    if (scoreEvents.isEmpty) {
      return;
    }
    final MultiplayerSyncEvent targetEvent = scoreEvents.first;
    final MultiplayerSyncEvent undoEvent =
        _eventLog.appendUndo(targetEventId: targetEvent.eventId);
    await _broadcastEvents(<MultiplayerSyncEvent>[undoEvent]);
    _refreshState();
  }

  Future<void> injectMockRemoteDelta({
    required int playerId,
    required int delta,
  }) async {
    final MultiplayerSyncEvent fakeRemote = MultiplayerSyncEvent(
      eventId: 'remote:${DateTime.now().microsecondsSinceEpoch}',
      deviceId: 'remote-peer',
      lamportClock: _eventLog.lamportClock + 1,
      createdAtEpochMs: DateTime.now().millisecondsSinceEpoch,
      type: MultiplayerEventType.scoreDelta,
      payload: <String, Object?>{
        'playerId': playerId,
        'pointsDelta': delta,
        'reason': 'mock_remote_update',
      },
    );
    _eventLog.mergeRemote(<MultiplayerSyncEvent>[fakeRemote]);
    _refreshState();
  }

  Future<void> _broadcastEvents(List<MultiplayerSyncEvent> events) async {
    final DataChannelPeer? activePeer = _peer;
    if (activePeer == null) {
      return;
    }
    await activePeer.send(encodeEventBatch(events));
  }

  Future<void> _disconnect() async {
    await _incomingSubscription?.cancel();
    _incomingSubscription = null;
    await _peer?.dispose();
    _peer = null;
  }

  void _attachPeer(DataChannelPeer peer) {
    _peer = peer;
    _incomingSubscription = peer.incomingMessages.listen((String payload) {
      final List<MultiplayerSyncEvent> remoteEvents = decodeEventBatch(payload);
      if (remoteEvents.isEmpty) {
        return;
      }
      _eventLog.mergeRemote(remoteEvents);
      _refreshState();
    });
  }

  void _refreshState() {
    state = state.copyWith(
      eventLog: _eventLog.orderedEvents.toList(growable: false),
      totals: _eventLog.computeTotals(players: state.players),
    );
  }
}

final Random _random = Random();

String _newId({
  required String prefix,
}) {
  final int timestamp = DateTime.now().microsecondsSinceEpoch;
  final int randomSuffix = _random.nextInt(1 << 20);
  return '$prefix-$timestamp-$randomSuffix';
}
