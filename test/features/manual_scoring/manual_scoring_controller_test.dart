import 'package:carcassonne_score_app/core/rules/scoring_models.dart';
import 'package:carcassonne_score_app/features/manual_scoring/application/manual_scoring_controller.dart';
import 'package:carcassonne_score_app/features/manual_scoring/data/manual_scoring_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  test('manual scoring flow supports undo and endgame wizard input', () async {
    final FakeManualScoringRepository repository = FakeManualScoringRepository();
    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        manualScoringRepositoryProvider.overrideWith(
          (ref) async => repository,
        ),
      ],
    );
    addTearDown(container.dispose);

    final ManualScoringController controller =
        container.read(manualScoringControllerProvider.notifier);
    await container.read(manualScoringControllerProvider.future);

    await controller.addDuringGameEvent(
      const FeatureScoreEvent(
        playerId: 1,
        feature: FeatureKind.city,
        phase: ScorePhase.duringGame,
        tileCount: 2,
        shieldCount: 1,
      ),
    );
    await controller.addDuringGameEvent(
      const FeatureScoreEvent(
        playerId: 2,
        feature: FeatureKind.road,
        phase: ScorePhase.duringGame,
        tileCount: 4,
      ),
    );

    ManualScoringState state = await container.read(
      manualScoringControllerProvider.future,
    );
    expect(state.currentTotals, <int, int>{1: 6, 2: 4});

    await controller.undoLastEvent();
    state = await container.read(manualScoringControllerProvider.future);
    expect(state.currentTotals, <int, int>{1: 6, 2: 0});

    await controller.applyEndgameInput(
      const EndgameInput(
        incompleteFeatures: <FeatureScoreEvent>[
          FeatureScoreEvent(
            playerId: 2,
            feature: FeatureKind.city,
            phase: ScorePhase.endGame,
            tileCount: 3,
          ),
        ],
        farmRegions: <FarmRegionInput>[
          FarmRegionInput(
            regionId: 'X',
            completedCitiesCount: 2,
            farmersByPlayer: <int, int>{1: 1, 2: 1},
          ),
        ],
      ),
    );

    state = await container.read(manualScoringControllerProvider.future);
    expect(state.currentTotals, <int, int>{1: 12, 2: 9});
  });
}

class FakeManualScoringRepository implements ManualScoringRepository {
  final List<FeatureScoreEvent> _events = <FeatureScoreEvent>[];

  @override
  Future<void> appendFeatureEvent(FeatureScoreEvent event) async {
    _events.add(event);
  }

  @override
  Future<void> clearAll() async {
    _events.clear();
  }

  @override
  Future<List<FeatureScoreEvent>> loadFeatureEvents() async {
    return List<FeatureScoreEvent>.unmodifiable(_events);
  }

  @override
  Future<void> undoLatestEvent() async {
    if (_events.isNotEmpty) {
      _events.removeLast();
    }
  }
}
