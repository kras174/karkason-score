import 'package:collection/collection.dart';

enum FeatureKind {
  road,
  city,
  monastery,
}

enum ScorePhase {
  duringGame,
  endGame,
}

class FeatureScoreEvent {
  const FeatureScoreEvent({
    required this.playerId,
    required this.feature,
    required this.phase,
    required this.tileCount,
    this.shieldCount = 0,
    this.monasteryTilesCovered = 0,
    this.hasInn = false,
    this.hasCathedral = false,
  });

  final int playerId;
  final FeatureKind feature;
  final ScorePhase phase;
  final int tileCount;
  final int shieldCount;
  final int monasteryTilesCovered;
  /// Inns & Cathedrals: tavern on road → ×2 when complete, 0 when incomplete.
  final bool hasInn;
  /// Inns & Cathedrals: cathedral in city → ×3 when complete, 0 when incomplete.
  final bool hasCathedral;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'playerId': playerId,
      'feature': feature.name,
      'phase': phase.name,
      'tileCount': tileCount,
      'shieldCount': shieldCount,
      'monasteryTilesCovered': monasteryTilesCovered,
      'hasInn': hasInn,
      'hasCathedral': hasCathedral,
    };
  }

  factory FeatureScoreEvent.fromJson(Map<String, Object?> json) {
    return FeatureScoreEvent(
      playerId: json['playerId']! as int,
      feature: FeatureKind.values.firstWhere(
        (value) => value.name == json['feature'],
      ),
      phase: ScorePhase.values.firstWhere(
        (value) => value.name == json['phase'],
      ),
      tileCount: json['tileCount']! as int,
      shieldCount: (json['shieldCount'] as int?) ?? 0,
      monasteryTilesCovered: (json['monasteryTilesCovered'] as int?) ?? 0,
      hasInn: (json['hasInn'] as bool?) ?? false,
      hasCathedral: (json['hasCathedral'] as bool?) ?? false,
    );
  }
}

class FarmRegionInput {
  const FarmRegionInput({
    required this.regionId,
    required this.completedCitiesCount,
    required this.farmersByPlayer,
  });

  final String regionId;
  final int completedCitiesCount;
  final Map<int, int> farmersByPlayer;
}

class EndgameInput {
  const EndgameInput({
    this.incompleteFeatures = const <FeatureScoreEvent>[],
    this.farmRegions = const <FarmRegionInput>[],
  });

  final List<FeatureScoreEvent> incompleteFeatures;
  final List<FarmRegionInput> farmRegions;
}

class PlayerScoreSummary {
  const PlayerScoreSummary({
    required this.playerId,
    required this.points,
    this.breakdown = const <String, int>{},
  });

  final int playerId;
  final int points;
  final Map<String, int> breakdown;
}

class ScoreComputation {
  const ScoreComputation({
    required this.perPlayer,
    required this.orderedEvents,
  });

  final Map<int, PlayerScoreSummary> perPlayer;
  final List<FeatureScoreEvent> orderedEvents;

  int pointsForPlayer(int playerId) => perPlayer[playerId]?.points ?? 0;

  Map<int, int> toPointsMap() {
    return perPlayer.map(
      (playerId, summary) => MapEntry<int, int>(playerId, summary.points),
    );
  }

  List<int> rankings() {
    return perPlayer.values
        .sorted((a, b) => b.points.compareTo(a.points))
        .map((summary) => summary.playerId)
        .toList(growable: false);
  }
}
