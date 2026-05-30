import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/game_snapshot/game_snapshot.dart';
import '../../../core/players/player_profile.dart';
import '../../../core/rules/rules_profile.dart';
import '../../../core/rules/scoring_engine.dart';
import '../../../core/rules/scoring_models.dart';
import '../data/local_database.dart';
import '../data/manual_scoring_repository.dart';

final scoringEngineProvider = Provider<ScoringEngine>((ref) {
  return const ScoringEngine();
});

final rulesProfileProvider = Provider<RulesProfile>((ref) {
  return RulesProfile.modernStandardBaseFarmers;
});

final manualScoringRepositoryProvider =
    FutureProvider<ManualScoringRepository>((ref) async {
  final ManualScoringDatabase database = await ManualScoringDatabase.open();
  ref.onDispose(database.close);
  return DriftManualScoringRepository(database);
});

final manualScoringControllerProvider =
    AsyncNotifierProvider<ManualScoringController, ManualScoringState>(
  ManualScoringController.new,
);

class ManualScoringState {
  const ManualScoringState({
    required this.players,
    required this.duringGameEvents,
    required this.endgameInput,
    required this.currentTotals,
  });

  factory ManualScoringState.empty() {
    return const ManualScoringState(
      players: <int>[1, 2],
      duringGameEvents: <FeatureScoreEvent>[],
      endgameInput: EndgameInput(),
      currentTotals: <int, int>{1: 0, 2: 0},
    );
  }

  final List<int> players;
  final List<FeatureScoreEvent> duringGameEvents;
  final EndgameInput endgameInput;
  final Map<int, int> currentTotals;

  ManualScoringState copyWith({
    List<int>? players,
    List<FeatureScoreEvent>? duringGameEvents,
    EndgameInput? endgameInput,
    Map<int, int>? currentTotals,
  }) {
    return ManualScoringState(
      players: players ?? this.players,
      duringGameEvents: duringGameEvents ?? this.duringGameEvents,
      endgameInput: endgameInput ?? this.endgameInput,
      currentTotals: currentTotals ?? this.currentTotals,
    );
  }
}

class ManualScoringController extends AsyncNotifier<ManualScoringState> {
  @override
  Future<ManualScoringState> build() async {
    final ManualScoringRepository repository =
        await ref.watch(manualScoringRepositoryProvider.future);
    final List<FeatureScoreEvent> events = await repository.loadFeatureEvents();
    return _recompute(
      players: const <int>[1, 2],
      duringGameEvents: events,
      endgameInput: const EndgameInput(),
    );
  }

  Future<void> setPlayers(int count) async {
    final ManualScoringState current = await future;
    final int safeCount = count.clamp(2, 6);
    final List<int> players = List<int>.generate(safeCount, (int i) => i + 1);
    state = AsyncData(
      _recompute(
        players: players,
        duringGameEvents: current.duringGameEvents
            .where((event) => players.contains(event.playerId))
            .toList(growable: false),
        endgameInput: _trimEndgame(current.endgameInput, players),
      ),
    );
  }

  Future<void> addDuringGameEvent(FeatureScoreEvent event) async {
    final ManualScoringRepository repository =
        await ref.read(manualScoringRepositoryProvider.future);
    await repository.appendFeatureEvent(event);

    final ManualScoringState current = await future;
    final List<FeatureScoreEvent> events = <FeatureScoreEvent>[
      ...current.duringGameEvents,
      event,
    ];
    state = AsyncData(
      _recompute(
        players: current.players,
        duringGameEvents: events,
        endgameInput: current.endgameInput,
      ),
    );
  }

  Future<void> undoLastEvent() async {
    final ManualScoringRepository repository =
        await ref.read(manualScoringRepositoryProvider.future);
    await repository.undoLatestEvent();

    final ManualScoringState current = await future;
    if (current.duringGameEvents.isEmpty) {
      return;
    }
    final List<FeatureScoreEvent> events = current.duringGameEvents
        .sublist(0, current.duringGameEvents.length - 1);
    state = AsyncData(
      _recompute(
        players: current.players,
        duringGameEvents: events,
        endgameInput: current.endgameInput,
      ),
    );
  }

  Future<void> importSnapshot(GameSnapshot snapshot) async {
    final ManualScoringRepository repository =
        await ref.read(manualScoringRepositoryProvider.future);
    await repository.clearAll();
    for (final FeatureScoreEvent event in snapshot.events) {
      await repository.appendFeatureEvent(event);
    }

    final List<int> players = snapshot.profiles
        .map((PlayerProfile p) => p.id)
        .toList(growable: false);

    final PlayerProfilesNotifier notifier =
        ref.read(playerProfilesProvider.notifier);
    for (final PlayerProfile profile in snapshot.profiles) {
      notifier.updateName(profile.id, profile.name);
      notifier.updateColor(profile.id, profile.color);
    }

    state = AsyncData<ManualScoringState>(
      _recompute(
        players: players,
        duringGameEvents: snapshot.events,
        endgameInput: const EndgameInput(),
      ),
    );
  }

  Future<void> newGame() async {
    final ManualScoringRepository repository =
        await ref.read(manualScoringRepositoryProvider.future);
    await repository.clearAll();

    final ManualScoringState current = await future;
    state = AsyncData(
      _recompute(
        players: current.players,
        duringGameEvents: const <FeatureScoreEvent>[],
        endgameInput: const EndgameInput(),
      ),
    );
  }

  Future<void> applyEndgameInput(EndgameInput endgameInput) async {
    final ManualScoringState current = await future;
    state = AsyncData(
      _recompute(
        players: current.players,
        duringGameEvents: current.duringGameEvents,
        endgameInput: endgameInput,
      ),
    );
  }

  ManualScoringState _recompute({
    required List<int> players,
    required List<FeatureScoreEvent> duringGameEvents,
    required EndgameInput endgameInput,
  }) {
    final ScoringEngine engine = ref.read(scoringEngineProvider);
    final ScoreComputation computation = engine.compute(
      playerIds: players,
      duringGameEvents: duringGameEvents,
      endgame: endgameInput,
    );
    return ManualScoringState(
      players: players,
      duringGameEvents: duringGameEvents,
      endgameInput: endgameInput,
      currentTotals: computation.toPointsMap(),
    );
  }

  EndgameInput _trimEndgame(EndgameInput input, List<int> activePlayers) {
    final List<FeatureScoreEvent> trimmedIncomplete = input.incompleteFeatures
        .where((feature) => activePlayers.contains(feature.playerId))
        .toList(growable: false);
    final List<FarmRegionInput> trimmedFarmRegions = input.farmRegions
        .map(
          (region) => FarmRegionInput(
            regionId: region.regionId,
            completedCitiesCount: region.completedCitiesCount,
            farmersByPlayer: Map<int, int>.fromEntries(
              region.farmersByPlayer.entries
                  .where((entry) => activePlayers.contains(entry.key)),
            ),
          ),
        )
        .toList(growable: false);
    return EndgameInput(
      incompleteFeatures: trimmedIncomplete,
      farmRegions: trimmedFarmRegions,
    );
  }
}
