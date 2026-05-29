import 'dart:math';

import 'scoring_models.dart';

class ScoringEngine {
  const ScoringEngine();

  ScoreComputation compute({
    required List<int> playerIds,
    required List<FeatureScoreEvent> duringGameEvents,
    EndgameInput endgame = const EndgameInput(),
  }) {
    final Map<int, int> pointsByPlayer = <int, int>{
      for (final int playerId in playerIds) playerId: 0,
    };
    final Map<int, Map<String, int>> breakdownByPlayer = <int, Map<String, int>>{
      for (final int playerId in playerIds) playerId: <String, int>{},
    };

    final List<FeatureScoreEvent> orderedEvents = <FeatureScoreEvent>[
      ...duringGameEvents,
      ...endgame.incompleteFeatures,
    ];

    for (final FeatureScoreEvent event in orderedEvents) {
      final int points = _scoreFeatureEvent(event);
      _addPoints(
        pointsByPlayer: pointsByPlayer,
        breakdownByPlayer: breakdownByPlayer,
        playerId: event.playerId,
        bucket: '${event.phase.name}_${event.feature.name}',
        points: points,
      );
    }

    for (final FarmRegionInput farmRegion in endgame.farmRegions) {
      final int highestFarmers = farmRegion.farmersByPlayer.values.fold<int>(
        0,
        (int maxCount, int currentCount) => max(maxCount, currentCount),
      );
      if (highestFarmers == 0) {
        continue;
      }

      final List<int> controllingPlayers = farmRegion.farmersByPlayer.entries
          .where((entry) => entry.value == highestFarmers)
          .map((entry) => entry.key)
          .toList(growable: false);

      final int farmPoints = farmRegion.completedCitiesCount * 3;
      for (final int playerId in controllingPlayers) {
        _addPoints(
          pointsByPlayer: pointsByPlayer,
          breakdownByPlayer: breakdownByPlayer,
          playerId: playerId,
          bucket: 'endGame_farm',
          points: farmPoints,
        );
      }
    }

    final Map<int, PlayerScoreSummary> perPlayer = <int, PlayerScoreSummary>{};
    for (final int playerId in pointsByPlayer.keys) {
      perPlayer[playerId] = PlayerScoreSummary(
        playerId: playerId,
        points: pointsByPlayer[playerId] ?? 0,
        breakdown: Map<String, int>.unmodifiable(
          breakdownByPlayer[playerId] ?? const <String, int>{},
        ),
      );
    }

    return ScoreComputation(
      perPlayer: Map<int, PlayerScoreSummary>.unmodifiable(perPlayer),
      orderedEvents: List<FeatureScoreEvent>.unmodifiable(orderedEvents),
    );
  }

  int _scoreFeatureEvent(FeatureScoreEvent event) {
    switch (event.feature) {
      case FeatureKind.road:
        if (event.hasInn) {
          // Tavern: complete road scores double; incomplete at endgame scores 0.
          return event.phase == ScorePhase.duringGame ? event.tileCount * 2 : 0;
        }
        return event.tileCount;
      case FeatureKind.city:
        if (event.hasCathedral) {
          // Cathedral: complete city scores ×3 per tile+shield; incomplete scores 0.
          return event.phase == ScorePhase.duringGame
              ? (event.tileCount + event.shieldCount) * 3
              : 0;
        }
        if (event.phase == ScorePhase.duringGame) {
          return (event.tileCount * 2) + (event.shieldCount * 2);
        }
        return event.tileCount + event.shieldCount;
      case FeatureKind.monastery:
        if (event.phase == ScorePhase.duringGame) {
          return 9;
        }
        return event.monasteryTilesCovered.clamp(1, 9);
    }
  }

  void _addPoints({
    required Map<int, int> pointsByPlayer,
    required Map<int, Map<String, int>> breakdownByPlayer,
    required int playerId,
    required String bucket,
    required int points,
  }) {
    pointsByPlayer[playerId] = (pointsByPlayer[playerId] ?? 0) + points;
    final Map<String, int> breakdown =
        breakdownByPlayer.putIfAbsent(playerId, () => <String, int>{});
    breakdown[bucket] = (breakdown[bucket] ?? 0) + points;
  }
}
