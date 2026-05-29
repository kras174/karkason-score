import 'dart:collection';

import 'sync_event.dart';

class ConflictSafeEventLog {
  ConflictSafeEventLog({
    required this.localDeviceId,
  });

  final String localDeviceId;
  final List<MultiplayerSyncEvent> _events = <MultiplayerSyncEvent>[];
  final Set<String> _knownEventIds = <String>{};

  int _lamportClock = 0;
  int _localSequence = 0;

  UnmodifiableListView<MultiplayerSyncEvent> get orderedEvents {
    final List<MultiplayerSyncEvent> snapshot = List<MultiplayerSyncEvent>.of(
      _events,
    )..sort(_compareEvents);
    return UnmodifiableListView<MultiplayerSyncEvent>(snapshot);
  }

  int get lamportClock => _lamportClock;

  MultiplayerSyncEvent appendScoreDelta({
    required int playerId,
    required int pointsDelta,
    String reason = 'manual_adjustment',
  }) {
    _lamportClock += 1;
    _localSequence += 1;
    final MultiplayerSyncEvent event = MultiplayerSyncEvent(
      eventId: '$localDeviceId:$_lamportClock:$_localSequence',
      deviceId: localDeviceId,
      lamportClock: _lamportClock,
      createdAtEpochMs: DateTime.now().millisecondsSinceEpoch,
      type: MultiplayerEventType.scoreDelta,
      payload: <String, Object?>{
        'playerId': playerId,
        'pointsDelta': pointsDelta,
        'reason': reason,
      },
    );
    _insertIfUnknown(event);
    return event;
  }

  MultiplayerSyncEvent appendUndo({
    required String targetEventId,
  }) {
    _lamportClock += 1;
    _localSequence += 1;
    final MultiplayerSyncEvent event = MultiplayerSyncEvent(
      eventId: '$localDeviceId:$_lamportClock:$_localSequence',
      deviceId: localDeviceId,
      lamportClock: _lamportClock,
      createdAtEpochMs: DateTime.now().millisecondsSinceEpoch,
      type: MultiplayerEventType.undoEvent,
      payload: <String, Object?>{
        'targetEventId': targetEventId,
      },
    );
    _insertIfUnknown(event);
    return event;
  }

  int mergeRemote(Iterable<MultiplayerSyncEvent> remoteEvents) {
    int mergedCount = 0;
    for (final MultiplayerSyncEvent event in remoteEvents) {
      if (_insertIfUnknown(event)) {
        mergedCount += 1;
      }
      if (event.lamportClock > _lamportClock) {
        _lamportClock = event.lamportClock;
      }
    }
    return mergedCount;
  }

  Map<int, int> computeTotals({
    required List<int> players,
  }) {
    final Set<String> undoneEventIds = orderedEvents
        .where((MultiplayerSyncEvent event) => event.type == MultiplayerEventType.undoEvent)
        .map((MultiplayerSyncEvent event) => event.payload['targetEventId'])
        .whereType<String>()
        .toSet();

    final Map<int, int> totals = <int, int>{
      for (final int playerId in players) playerId: 0,
    };
    for (final MultiplayerSyncEvent event in orderedEvents) {
      if (event.type != MultiplayerEventType.scoreDelta) {
        continue;
      }
      if (undoneEventIds.contains(event.eventId)) {
        continue;
      }
      final int? playerId = event.payload['playerId'] as int?;
      final int? pointsDelta = event.payload['pointsDelta'] as int?;
      if (playerId == null || pointsDelta == null) {
        continue;
      }
      totals[playerId] = (totals[playerId] ?? 0) + pointsDelta;
    }
    return totals;
  }

  bool _insertIfUnknown(MultiplayerSyncEvent event) {
    if (!_knownEventIds.add(event.eventId)) {
      return false;
    }
    _events.add(event);
    return true;
  }

  int _compareEvents(MultiplayerSyncEvent a, MultiplayerSyncEvent b) {
    final int byLamport = a.lamportClock.compareTo(b.lamportClock);
    if (byLamport != 0) {
      return byLamport;
    }
    final int byDevice = a.deviceId.compareTo(b.deviceId);
    if (byDevice != 0) {
      return byDevice;
    }
    return a.eventId.compareTo(b.eventId);
  }
}
