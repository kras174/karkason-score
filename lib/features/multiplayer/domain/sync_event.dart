import 'dart:convert';

enum MultiplayerEventType {
  scoreDelta,
  undoEvent,
}

class MultiplayerSyncEvent {
  const MultiplayerSyncEvent({
    required this.eventId,
    required this.deviceId,
    required this.lamportClock,
    required this.createdAtEpochMs,
    required this.type,
    required this.payload,
  });

  final String eventId;
  final String deviceId;
  final int lamportClock;
  final int createdAtEpochMs;
  final MultiplayerEventType type;
  final Map<String, Object?> payload;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'eventId': eventId,
      'deviceId': deviceId,
      'lamportClock': lamportClock,
      'createdAtEpochMs': createdAtEpochMs,
      'type': type.name,
      'payload': payload,
    };
  }

  factory MultiplayerSyncEvent.fromJson(Map<String, Object?> json) {
    return MultiplayerSyncEvent(
      eventId: json['eventId']! as String,
      deviceId: json['deviceId']! as String,
      lamportClock: json['lamportClock']! as int,
      createdAtEpochMs: json['createdAtEpochMs']! as int,
      type: MultiplayerEventType.values.firstWhere(
        (MultiplayerEventType value) => value.name == json['type'],
      ),
      payload: Map<String, Object?>.from(
        json['payload']! as Map<String, Object?>,
      ),
    );
  }
}

String encodeEventBatch(List<MultiplayerSyncEvent> events) {
  return jsonEncode(
    <String, Object?>{
      'kind': 'eventBatch',
      'events': events.map((MultiplayerSyncEvent event) => event.toJson()).toList(),
    },
  );
}

List<MultiplayerSyncEvent> decodeEventBatch(String payload) {
  final Map<String, Object?> parsed =
      jsonDecode(payload) as Map<String, Object?>;
  if (parsed['kind'] != 'eventBatch') {
    return const <MultiplayerSyncEvent>[];
  }
  final List<Object?> encodedEvents = parsed['events']! as List<Object?>;
  return encodedEvents
      .map(
        (Object? entry) => MultiplayerSyncEvent.fromJson(
          Map<String, Object?>.from(entry! as Map<String, Object?>),
        ),
      )
      .toList(growable: false);
}
