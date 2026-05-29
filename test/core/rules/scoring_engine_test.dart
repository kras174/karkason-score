import 'package:carcassonne_score_app/core/rules/scoring_engine.dart';
import 'package:carcassonne_score_app/core/rules/scoring_models.dart';
import 'package:carcassonne_score_app/core/rules/test_vectors.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ScoringEngine test vectors', () {
    const ScoringEngine engine = ScoringEngine();

    for (final RulesTestVector vector in baseFarmersVectors) {
      test(vector.name, () {
        final ScoreComputation computation = engine.compute(
          playerIds: vector.playerIds,
          duringGameEvents: vector.duringGameEvents,
          endgame: vector.endgameInput,
        );

        expect(computation.toPointsMap(), vector.expectedScores);
      });
    }
  });

  group('Inns & Cathedrals vectors', () {
    const ScoringEngine engine = ScoringEngine();

    for (final RulesTestVector vector in innsCathedralsVectors) {
      test(vector.name, () {
        final ScoreComputation computation = engine.compute(
          playerIds: vector.playerIds,
          duringGameEvents: vector.duringGameEvents,
          endgame: vector.endgameInput,
        );

        expect(computation.toPointsMap(), vector.expectedScores);
      });
    }
  });

  test('farm majority zero farmers scores nothing', () {
    const ScoringEngine engine = ScoringEngine();
    final ScoreComputation result = engine.compute(
      playerIds: const <int>[1, 2],
      duringGameEvents: const <FeatureScoreEvent>[],
      endgame: const EndgameInput(
        farmRegions: <FarmRegionInput>[
          FarmRegionInput(
            regionId: 'E',
            completedCitiesCount: 4,
            farmersByPlayer: <int, int>{1: 0, 2: 0},
          ),
        ],
      ),
    );

    expect(result.toPointsMap(), const <int, int>{1: 0, 2: 0});
  });
}
