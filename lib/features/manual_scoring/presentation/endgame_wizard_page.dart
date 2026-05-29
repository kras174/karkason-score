import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/players/player_profile.dart';
import '../../../core/rules/scoring_models.dart';

class EndgameWizardPage extends ConsumerStatefulWidget {
  const EndgameWizardPage({
    required this.players,
    required this.initialInput,
    super.key,
  });

  final List<int> players;
  final EndgameInput initialInput;

  @override
  ConsumerState<EndgameWizardPage> createState() => _EndgameWizardPageState();
}

class _EndgameWizardPageState extends ConsumerState<EndgameWizardPage> {
  late final List<FeatureScoreDraft> _incompleteFeatures;
  late final List<FarmRegionDraft> _farmRegions;

  @override
  void initState() {
    super.initState();
    _incompleteFeatures = widget.initialInput.incompleteFeatures
        .map(FeatureScoreDraft.fromEvent)
        .toList(growable: true);
    _farmRegions = widget.initialInput.farmRegions
        .map(FarmRegionDraft.fromInput)
        .toList(growable: true);
  }

  @override
  Widget build(BuildContext context) {
    final Map<int, PlayerProfile> profiles = ref.watch(playerProfilesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Итоги игры'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          const Text(
            'Незавершённые объекты',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final FeatureScoreDraft draft in _incompleteFeatures)
            _IncompleteFeatureCard(
              draft: draft,
              players: widget.players,
              profiles: profiles,
              onDelete: () {
                setState(() => _incompleteFeatures.remove(draft));
              },
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              onPressed: () {
                setState(
                  () => _incompleteFeatures.add(
                    FeatureScoreDraft(
                      playerId: widget.players.first,
                      feature: FeatureKind.road,
                      phase: ScorePhase.endGame,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Добавить объект'),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Фермеры по регионам полей',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final FarmRegionDraft draft in _farmRegions)
            _FarmRegionCard(
              draft: draft,
              players: widget.players,
              profiles: profiles,
              onDelete: () {
                setState(() => _farmRegions.remove(draft));
              },
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              onPressed: () {
                setState(
                  () => _farmRegions.add(
                    FarmRegionDraft(
                      regionId: 'R${_farmRegions.length + 1}',
                      completedCitiesCount: 0,
                      farmersByPlayer: <int, int>{
                        for (final int player in widget.players) player: 0,
                      },
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Добавить регион'),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: () {
            Navigator.of(context).pop(
              EndgameInput(
                incompleteFeatures:
                    _incompleteFeatures.map((draft) => draft.toEvent()).toList(),
                farmRegions: _farmRegions
                    .map((draft) => draft.toFarmRegionInput())
                    .toList(),
              ),
            );
          },
          child: const Text('Применить итоговый подсчёт'),
        ),
      ),
    );
  }
}

String _featureLabel(FeatureKind feature) {
  switch (feature) {
    case FeatureKind.road:
      return 'Дорога';
    case FeatureKind.city:
      return 'Город';
    case FeatureKind.monastery:
      return 'Монастырь';
  }
}

class FeatureScoreDraft {
  FeatureScoreDraft({
    required this.playerId,
    required this.feature,
    required this.phase,
    this.tileCount = 1,
    this.shieldCount = 0,
    this.monasteryTilesCovered = 1,
  });

  factory FeatureScoreDraft.fromEvent(FeatureScoreEvent event) {
    return FeatureScoreDraft(
      playerId: event.playerId,
      feature: event.feature,
      phase: event.phase,
      tileCount: event.tileCount,
      shieldCount: event.shieldCount,
      monasteryTilesCovered: event.monasteryTilesCovered,
    );
  }

  int playerId;
  FeatureKind feature;
  ScorePhase phase;
  int tileCount;
  int shieldCount;
  int monasteryTilesCovered;

  FeatureScoreEvent toEvent() {
    return FeatureScoreEvent(
      playerId: playerId,
      feature: feature,
      phase: phase,
      tileCount: tileCount,
      shieldCount: shieldCount,
      monasteryTilesCovered: monasteryTilesCovered,
    );
  }
}

class FarmRegionDraft {
  FarmRegionDraft({
    required this.regionId,
    required this.completedCitiesCount,
    required this.farmersByPlayer,
  });

  factory FarmRegionDraft.fromInput(FarmRegionInput input) {
    return FarmRegionDraft(
      regionId: input.regionId,
      completedCitiesCount: input.completedCitiesCount,
      farmersByPlayer: Map<int, int>.from(input.farmersByPlayer),
    );
  }

  String regionId;
  int completedCitiesCount;
  Map<int, int> farmersByPlayer;

  FarmRegionInput toFarmRegionInput() {
    return FarmRegionInput(
      regionId: regionId,
      completedCitiesCount: completedCitiesCount,
      farmersByPlayer: farmersByPlayer,
    );
  }
}

class _IncompleteFeatureCard extends StatelessWidget {
  const _IncompleteFeatureCard({
    required this.draft,
    required this.players,
    required this.profiles,
    required this.onDelete,
  });

  final FeatureScoreDraft draft;
  final List<int> players;
  final Map<int, PlayerProfile> profiles;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: draft.playerId,
                    decoration: const InputDecoration(labelText: 'Игрок'),
                    items: players
                        .map(
                          (id) {
                            final PlayerProfile profile =
                                profiles[id] ?? PlayerProfile.defaultFor(id);
                            return DropdownMenuItem<int>(
                              value: id,
                              child: Row(
                                children: <Widget>[
                                  CircleAvatar(
                                    radius: 9,
                                    backgroundColor: profile.color,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(profile.name),
                                ],
                              ),
                            );
                          },
                        )
                        .toList(growable: false),
                    onChanged: (int? value) {
                      if (value != null) {
                        draft.playerId = value;
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<FeatureKind>(
                    initialValue: draft.feature,
                    decoration: const InputDecoration(labelText: 'Тип объекта'),
                    items: FeatureKind.values
                        .map(
                          (feature) => DropdownMenuItem<FeatureKind>(
                            value: feature,
                            child: Text(_featureLabel(feature)),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (FeatureKind? value) {
                      if (value != null) {
                        draft.feature = value;
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: _IntField(
                    label: 'Тайлы',
                    initialValue: draft.tileCount,
                    onChanged: (value) => draft.tileCount = value,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _IntField(
                    label: 'Щиты',
                    initialValue: draft.shieldCount,
                    onChanged: (value) => draft.shieldCount = value,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _IntField(
                    label: 'Клетки',
                    initialValue: draft.monasteryTilesCovered,
                    onChanged: (value) => draft.monasteryTilesCovered = value,
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Удалить'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FarmRegionCard extends StatelessWidget {
  const _FarmRegionCard({
    required this.draft,
    required this.players,
    required this.profiles,
    required this.onDelete,
  });

  final FarmRegionDraft draft;
  final List<int> players;
  final Map<int, PlayerProfile> profiles;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    initialValue: draft.regionId,
                    decoration: const InputDecoration(labelText: 'ID региона'),
                    onChanged: (value) => draft.regionId = value,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _IntField(
                    label: 'Завершённых городов',
                    initialValue: draft.completedCitiesCount,
                    onChanged: (value) => draft.completedCitiesCount = value,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: players
                  .map(
                    (playerId) {
                      final PlayerProfile profile =
                          profiles[playerId] ?? PlayerProfile.defaultFor(playerId);
                      return SizedBox(
                        width: 130,
                        child: _IntField(
                          label: '${profile.name} (фермеры)',
                          initialValue: draft.farmersByPlayer[playerId] ?? 0,
                          onChanged: (value) =>
                              draft.farmersByPlayer[playerId] = value,
                        ),
                      );
                    },
                  )
                  .toList(growable: false),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Удалить'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntField extends StatelessWidget {
  const _IntField({
    required this.label,
    required this.initialValue,
    required this.onChanged,
  });

  final String label;
  final int initialValue;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: initialValue.toString(),
      decoration: InputDecoration(labelText: label),
      keyboardType: TextInputType.number,
      onChanged: (String value) => onChanged(int.tryParse(value) ?? 0),
    );
  }
}
