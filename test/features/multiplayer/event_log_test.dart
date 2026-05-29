import 'package:carcassonne_score_app/features/multiplayer/domain/event_log.dart';
import 'package:carcassonne_score_app/features/multiplayer/domain/sync_event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('conflict-safe log merges remote updates deterministically', () {
    final ConflictSafeEventLog hostLog = ConflictSafeEventLog(
      localDeviceId: 'host',
    );
    final ConflictSafeEventLog peerLog = ConflictSafeEventLog(
      localDeviceId: 'peer',
    );

    final MultiplayerSyncEvent hostEvent = hostLog.appendScoreDelta(
      playerId: 1,
      pointsDelta: 4,
      reason: 'road',
    );
    final MultiplayerSyncEvent peerEvent = peerLog.appendScoreDelta(
      playerId: 2,
      pointsDelta: 5,
      reason: 'city',
    );

    hostLog.mergeRemote(<MultiplayerSyncEvent>[peerEvent]);
    peerLog.mergeRemote(<MultiplayerSyncEvent>[hostEvent]);

    expect(hostLog.orderedEvents.map((e) => e.eventId).toList(), equals(peerLog.orderedEvents.map((e) => e.eventId).toList()));
    expect(
      hostLog.computeTotals(players: const <int>[1, 2]),
      equals(<int, int>{1: 4, 2: 5}),
    );
  });

  test('undo event tombstones targeted score event', () {
    final ConflictSafeEventLog log = ConflictSafeEventLog(localDeviceId: 'host');
    final MultiplayerSyncEvent first = log.appendScoreDelta(
      playerId: 1,
      pointsDelta: 8,
      reason: 'city_with_shield',
    );
    log.appendUndo(targetEventId: first.eventId);

    expect(
      log.computeTotals(players: const <int>[1, 2]),
      equals(<int, int>{1: 0, 2: 0}),
    );
  });
}
