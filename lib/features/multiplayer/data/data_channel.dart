import 'dart:async';

abstract class DataChannelPeer {
  Stream<String> get incomingMessages;

  Future<void> send(String message);

  Future<void> dispose();
}

abstract class DataChannelTransport {
  Future<DataChannelPeer> host({
    required String sessionId,
    required String peerId,
  });

  Future<DataChannelPeer> join({
    required String sessionId,
    required String peerId,
  });
}

class InMemoryDataChannelTransport implements DataChannelTransport {
  InMemoryDataChannelTransport._();

  static final InMemoryDataChannelTransport instance =
      InMemoryDataChannelTransport._();

  final Map<String, _InMemoryRoom> _rooms = <String, _InMemoryRoom>{};

  @override
  Future<DataChannelPeer> host({
    required String sessionId,
    required String peerId,
  }) async {
    final _InMemoryRoom room = _rooms.putIfAbsent(
      sessionId,
      () => _InMemoryRoom(sessionId: sessionId),
    );
    return room.attachPeer(peerId: peerId);
  }

  @override
  Future<DataChannelPeer> join({
    required String sessionId,
    required String peerId,
  }) async {
    final _InMemoryRoom room = _rooms.putIfAbsent(
      sessionId,
      () => _InMemoryRoom(sessionId: sessionId),
    );
    return room.attachPeer(peerId: peerId);
  }
}

class _InMemoryRoom {
  _InMemoryRoom({
    required this.sessionId,
  });

  final String sessionId;
  final StreamController<_RoomMessage> _bus =
      StreamController<_RoomMessage>.broadcast();
  final Set<String> _peerIds = <String>{};

  DataChannelPeer attachPeer({
    required String peerId,
  }) {
    _peerIds.add(peerId);
    return _InMemoryDataChannelPeer(
      peerId: peerId,
      sessionId: sessionId,
      roomBus: _bus,
      onDispose: () async {
        _peerIds.remove(peerId);
        if (_peerIds.isEmpty) {
          await _bus.close();
        }
      },
    );
  }
}

class _InMemoryDataChannelPeer implements DataChannelPeer {
  _InMemoryDataChannelPeer({
    required this.peerId,
    required this.sessionId,
    required StreamController<_RoomMessage> roomBus,
    required Future<void> Function() onDispose,
  })  : _roomBus = roomBus,
        _onDispose = onDispose {
    _subscription = _roomBus.stream.listen((_RoomMessage roomMessage) {
      if (roomMessage.senderPeerId == peerId) {
        return;
      }
      _incomingController.add(roomMessage.payload);
    });
  }

  final String peerId;
  final String sessionId;
  final StreamController<_RoomMessage> _roomBus;
  final Future<void> Function() _onDispose;

  final StreamController<String> _incomingController =
      StreamController<String>.broadcast();
  late final StreamSubscription<_RoomMessage> _subscription;

  @override
  Stream<String> get incomingMessages => _incomingController.stream;

  @override
  Future<void> send(String message) async {
    _roomBus.add(
      _RoomMessage(
        senderPeerId: peerId,
        payload: message,
      ),
    );
  }

  @override
  Future<void> dispose() async {
    await _subscription.cancel();
    await _incomingController.close();
    await _onDispose();
  }
}

class _RoomMessage {
  const _RoomMessage({
    required this.senderPeerId,
    required this.payload,
  });

  final String senderPeerId;
  final String payload;
}
