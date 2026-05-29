import 'scoring_models.dart';

class RulesTestVector {
  const RulesTestVector({
    required this.name,
    required this.playerIds,
    required this.duringGameEvents,
    required this.endgameInput,
    required this.expectedScores,
  });

  final String name;
  final List<int> playerIds;
  final List<FeatureScoreEvent> duringGameEvents;
  final EndgameInput endgameInput;
  final Map<int, int> expectedScores;
}

const List<RulesTestVector> innsCathedralsVectors = <RulesTestVector>[
  RulesTestVector(
    name: 'inn on completed road doubles points',
    playerIds: <int>[1],
    duringGameEvents: <FeatureScoreEvent>[
      FeatureScoreEvent(
        playerId: 1,
        feature: FeatureKind.road,
        phase: ScorePhase.duringGame,
        tileCount: 4,
        hasInn: true,
      ),
    ],
    endgameInput: EndgameInput(),
    // 4 tiles × 2 = 8
    expectedScores: <int, int>{1: 8},
  ),
  RulesTestVector(
    name: 'inn on incomplete road scores zero at endgame',
    playerIds: <int>[1],
    duringGameEvents: <FeatureScoreEvent>[],
    endgameInput: EndgameInput(
      incompleteFeatures: <FeatureScoreEvent>[
        FeatureScoreEvent(
          playerId: 1,
          feature: FeatureKind.road,
          phase: ScorePhase.endGame,
          tileCount: 3,
          hasInn: true,
        ),
      ],
    ),
    // Incomplete inn-road → 0
    expectedScores: <int, int>{1: 0},
  ),
  RulesTestVector(
    name: 'cathedral on completed city triples points',
    playerIds: <int>[1],
    duringGameEvents: <FeatureScoreEvent>[
      FeatureScoreEvent(
        playerId: 1,
        feature: FeatureKind.city,
        phase: ScorePhase.duringGame,
        tileCount: 3,
        shieldCount: 1,
        hasCathedral: true,
      ),
    ],
    endgameInput: EndgameInput(),
    // (3 tiles + 1 shield) × 3 = 12
    expectedScores: <int, int>{1: 12},
  ),
  RulesTestVector(
    name: 'cathedral on incomplete city scores zero at endgame',
    playerIds: <int>[1],
    duringGameEvents: <FeatureScoreEvent>[],
    endgameInput: EndgameInput(
      incompleteFeatures: <FeatureScoreEvent>[
        FeatureScoreEvent(
          playerId: 1,
          feature: FeatureKind.city,
          phase: ScorePhase.endGame,
          tileCount: 4,
          shieldCount: 2,
          hasCathedral: true,
        ),
      ],
    ),
    // Incomplete cathedral-city → 0
    expectedScores: <int, int>{1: 0},
  ),
];

const List<RulesTestVector> baseFarmersVectors = <RulesTestVector>[
  RulesTestVector(
    name: 'single player mixed scoring',
    playerIds: <int>[1],
    duringGameEvents: <FeatureScoreEvent>[
      FeatureScoreEvent(
        playerId: 1,
        feature: FeatureKind.road,
        phase: ScorePhase.duringGame,
        tileCount: 5,
      ),
      FeatureScoreEvent(
        playerId: 1,
        feature: FeatureKind.city,
        phase: ScorePhase.duringGame,
        tileCount: 4,
        shieldCount: 1,
      ),
      FeatureScoreEvent(
        playerId: 1,
        feature: FeatureKind.monastery,
        phase: ScorePhase.duringGame,
        tileCount: 0,
      ),
    ],
    endgameInput: EndgameInput(
      incompleteFeatures: <FeatureScoreEvent>[
        FeatureScoreEvent(
          playerId: 1,
          feature: FeatureKind.city,
          phase: ScorePhase.endGame,
          tileCount: 3,
          shieldCount: 1,
        ),
      ],
      farmRegions: <FarmRegionInput>[
        FarmRegionInput(
          regionId: 'A',
          completedCitiesCount: 2,
          farmersByPlayer: <int, int>{1: 1},
        ),
      ],
    ),
    expectedScores: <int, int>{1: 34},
  ),
  RulesTestVector(
    name: 'two player farm tie',
    playerIds: <int>[1, 2],
    duringGameEvents: <FeatureScoreEvent>[
      FeatureScoreEvent(
        playerId: 1,
        feature: FeatureKind.city,
        phase: ScorePhase.duringGame,
        tileCount: 2,
      ),
      FeatureScoreEvent(
        playerId: 2,
        feature: FeatureKind.road,
        phase: ScorePhase.duringGame,
        tileCount: 6,
      ),
    ],
    endgameInput: EndgameInput(
      farmRegions: <FarmRegionInput>[
        FarmRegionInput(
          regionId: 'B',
          completedCitiesCount: 3,
          farmersByPlayer: <int, int>{1: 2, 2: 2},
        ),
      ],
      incompleteFeatures: <FeatureScoreEvent>[
        FeatureScoreEvent(
          playerId: 2,
          feature: FeatureKind.monastery,
          phase: ScorePhase.endGame,
          tileCount: 0,
          monasteryTilesCovered: 5,
        ),
      ],
    ),
    expectedScores: <int, int>{1: 13, 2: 20},
  ),
  RulesTestVector(
    name: 'three player farm majority',
    playerIds: <int>[1, 2, 3],
    duringGameEvents: <FeatureScoreEvent>[
      FeatureScoreEvent(
        playerId: 1,
        feature: FeatureKind.road,
        phase: ScorePhase.duringGame,
        tileCount: 4,
      ),
      FeatureScoreEvent(
        playerId: 2,
        feature: FeatureKind.city,
        phase: ScorePhase.duringGame,
        tileCount: 3,
        shieldCount: 2,
      ),
      FeatureScoreEvent(
        playerId: 3,
        feature: FeatureKind.monastery,
        phase: ScorePhase.duringGame,
        tileCount: 0,
      ),
    ],
    endgameInput: EndgameInput(
      incompleteFeatures: <FeatureScoreEvent>[
        FeatureScoreEvent(
          playerId: 1,
          feature: FeatureKind.city,
          phase: ScorePhase.endGame,
          tileCount: 2,
        ),
        FeatureScoreEvent(
          playerId: 2,
          feature: FeatureKind.road,
          phase: ScorePhase.endGame,
          tileCount: 3,
        ),
      ],
      farmRegions: <FarmRegionInput>[
        FarmRegionInput(
          regionId: 'C',
          completedCitiesCount: 1,
          farmersByPlayer: <int, int>{1: 1, 2: 3, 3: 2},
        ),
        FarmRegionInput(
          regionId: 'D',
          completedCitiesCount: 2,
          farmersByPlayer: <int, int>{1: 2, 3: 2},
        ),
      ],
    ),
    expectedScores: <int, int>{1: 12, 2: 16, 3: 15},
  ),
];
