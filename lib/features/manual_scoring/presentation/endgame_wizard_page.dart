import 'package:flutter/material.dart';

import '../../../core/rules/scoring_models.dart';

class EndgameWizardPage extends StatefulWidget {
  const EndgameWizardPage({
    required this.players,
    required this.initialInput,
    super.key,
  });

  final List<int> players;
  final EndgameInput initialInput;

  @override
  State<EndgameWizardPage> createState() => _EndgameWizardPageState();
}

class _EndgameWizardPageState extends State<EndgameWizardPage> {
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Endgame Wizard'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          const Text(
            'Incomplete roads / cities / monasteries',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final FeatureScoreDraft draft in _incompleteFeatures)
            _IncompleteFeatureCard(
              draft: draft,
              players: widget.players,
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
              label: const Text('Add incomplete feature'),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Farmers by field region',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final FarmRegionDraft draft in _farmRegions)
            _FarmRegionCard(
              draft: draft,
              players: widget.players,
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
              label: const Text('Add farm region'),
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
          child: const Text('Apply endgame scoring'),
        ),
      ),
    );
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
    required this.onDelete,
  });

  final FeatureScoreDraft draft;
  final List<int> players;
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
                    decoration: const InputDecoration(labelText: 'Player'),
                    items: players
                        .map(
                          (id) => DropdownMenuItem<int>(
                            value: id,
                            child: Text('P$id'),
                          ),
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
                    decoration: const InputDecoration(labelText: 'Feature'),
                    items: FeatureKind.values
                        .map(
                          (feature) => DropdownMenuItem<FeatureKind>(
                            value: feature,
                            child: Text(feature.name),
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
                    label: 'Tiles',
                    initialValue: draft.tileCount,
                    onChanged: (value) => draft.tileCount = value,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _IntField(
                    label: 'Shields',
                    initialValue: draft.shieldCount,
                    onChanged: (value) => draft.shieldCount = value,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _IntField(
                    label: 'Monastery cells',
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
                label: const Text('Remove'),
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
    required this.onDelete,
  });

  final FarmRegionDraft draft;
  final List<int> players;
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
                    decoration: const InputDecoration(labelText: 'Region id'),
                    onChanged: (value) => draft.regionId = value,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _IntField(
                    label: 'Completed cities',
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
                    (playerId) => SizedBox(
                      width: 120,
                      child: _IntField(
                        label: 'P$playerId farmers',
                        initialValue: draft.farmersByPlayer[playerId] ?? 0,
                        onChanged: (value) =>
                            draft.farmersByPlayer[playerId] = value,
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove'),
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
