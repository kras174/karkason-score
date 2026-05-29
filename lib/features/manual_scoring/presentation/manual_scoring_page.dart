import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/rules/scoring_models.dart';
import '../application/manual_scoring_controller.dart';
import 'endgame_wizard_page.dart';

class ManualScoringPage extends ConsumerWidget {
  const ManualScoringPage({
    super.key,
    this.embedInScaffold = false,
  });

  final bool embedInScaffold;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AsyncValue<ManualScoringState> stateValue =
        ref.watch(manualScoringControllerProvider);

    final Widget body = stateValue.when(
        data: (ManualScoringState state) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 24),
            children: <Widget>[
              Text(
                'Live scoring',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              _PlayerCountPicker(initialCount: state.players.length),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Current totals',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 10),
                      for (final int player in state.players)
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: LinearGradient(
                              colors: <Color>[
                                _playerAccent(player).withValues(alpha: 0.22),
                                _playerAccent(player).withValues(alpha: 0.10),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              CircleAvatar(
                                radius: 14,
                                backgroundColor: _playerAccent(player),
                                foregroundColor: Colors.white,
                                child: Text('$player'),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Player $player',
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              Text(
                                '${state.currentTotals[player] ?? 0}',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  FilledButton.tonal(
                    onPressed: () => _showFeatureDialog(
                      context: context,
                      ref: ref,
                      players: state.players,
                      feature: FeatureKind.road,
                    ),
                    child: const Text('+ Road'),
                  ),
                  FilledButton.tonal(
                    onPressed: () => _showFeatureDialog(
                      context: context,
                      ref: ref,
                      players: state.players,
                      feature: FeatureKind.city,
                    ),
                    child: const Text('+ City'),
                  ),
                  FilledButton.tonal(
                    onPressed: () => _showFeatureDialog(
                      context: context,
                      ref: ref,
                      players: state.players,
                      feature: FeatureKind.monastery,
                    ),
                    child: const Text('+ Monastery'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      ref
                          .read(manualScoringControllerProvider.notifier)
                          .undoLastEvent();
                    },
                    icon: const Icon(Icons.undo),
                    label: const Text('Undo'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  Chip(
                    avatar: Icon(Icons.bolt, size: 18),
                    label: Text('Fast scoring'),
                  ),
                  Chip(
                    avatar: Icon(Icons.offline_bolt, size: 18),
                    label: Text('Offline ready'),
                  ),
                  Chip(
                    avatar: Icon(Icons.verified, size: 18),
                    label: Text('Rules-safe'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () async {
                  final EndgameInput? endgameInput =
                      await Navigator.of(context).push<EndgameInput>(
                    MaterialPageRoute<EndgameInput>(
                      builder: (_) => EndgameWizardPage(
                        players: state.players,
                        initialInput: state.endgameInput,
                      ),
                    ),
                  );
                  if (endgameInput == null) {
                    return;
                  }
                  await ref
                      .read(manualScoringControllerProvider.notifier)
                      .applyEndgameInput(endgameInput);
                },
                icon: const Icon(Icons.flag),
                label: const Text('Endgame wizard'),
              ),
              const SizedBox(height: 18),
              Text(
                'During-game event log',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              if (state.duringGameEvents.isEmpty)
                const Text('No events yet.')
              else
                ...state.duringGameEvents.reversed.map(
                  (FeatureScoreEvent event) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: CircleAvatar(
                        child: Text('${event.playerId}'),
                      ),
                      title: Text(
                        '${event.feature.name} (${event.phase.name})',
                      ),
                      subtitle: Text(
                        'tiles=${event.tileCount}, shields=${event.shieldCount}, '
                        'monasteryCells=${event.monasteryTilesCovered}',
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object err, StackTrace stack) {
          return Center(
            child: Text('Failed to load: $err'),
          );
        },
      );

    if (embedInScaffold) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Carcassonne MVP Scorer'),
      ),
      body: body,
    );
  }

  Future<void> _showFeatureDialog({
    required BuildContext context,
    required WidgetRef ref,
    required List<int> players,
    required FeatureKind feature,
  }) async {
    int selectedPlayer = players.first;
    int tileCount = feature == FeatureKind.monastery ? 0 : 1;
    int shieldCount = 0;

    final bool? shouldSave = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Add ${feature.name} score'),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  DropdownButtonFormField<int>(
                    initialValue: selectedPlayer,
                    decoration: const InputDecoration(labelText: 'Player'),
                    items: players
                        .map(
                          (id) => DropdownMenuItem<int>(
                            value: id,
                            child: Text('Player $id'),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (int? value) {
                      if (value != null) {
                        setState(() => selectedPlayer = value);
                      }
                    },
                  ),
                  if (feature != FeatureKind.monastery) ...<Widget>[
                    const SizedBox(height: 8),
                    TextFormField(
                      initialValue: tileCount.toString(),
                      decoration: const InputDecoration(labelText: 'Tile count'),
                      keyboardType: TextInputType.number,
                      onChanged: (String value) {
                        tileCount = int.tryParse(value) ?? 1;
                      },
                    ),
                  ],
                  if (feature == FeatureKind.city) ...<Widget>[
                    const SizedBox(height: 8),
                    TextFormField(
                      initialValue: shieldCount.toString(),
                      decoration: const InputDecoration(labelText: 'Shield count'),
                      keyboardType: TextInputType.number,
                      onChanged: (String value) {
                        shieldCount = int.tryParse(value) ?? 0;
                      },
                    ),
                  ],
                ],
              );
            },
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (shouldSave != true) {
      return;
    }

    final FeatureScoreEvent event = FeatureScoreEvent(
      playerId: selectedPlayer,
      feature: feature,
      phase: ScorePhase.duringGame,
      tileCount: tileCount,
      shieldCount: shieldCount,
    );
    await ref
        .read(manualScoringControllerProvider.notifier)
        .addDuringGameEvent(event);
  }
}

Color _playerAccent(int playerId) {
  const List<Color> palette = <Color>[
    Color(0xFF2E7D32),
    Color(0xFF1565C0),
    Color(0xFF6A1B9A),
    Color(0xFFE65100),
    Color(0xFFAD1457),
    Color(0xFF00838F),
  ];
  return palette[(playerId - 1) % palette.length];
}

class _PlayerCountPicker extends ConsumerWidget {
  const _PlayerCountPicker({required this.initialCount});

  final int initialCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    int selectedCount = initialCount;
    return DropdownButtonFormField<int>(
      initialValue: selectedCount,
      decoration: const InputDecoration(labelText: 'Players'),
      items: List<DropdownMenuItem<int>>.generate(
        5,
        (int index) {
          final int count = index + 2;
          return DropdownMenuItem<int>(
            value: count,
            child: Text('$count players'),
          );
        },
      ),
      onChanged: (int? value) {
        if (value == null) {
          return;
        }
        selectedCount = value;
        ref.read(manualScoringControllerProvider.notifier).setPlayers(value);
      },
    );
  }
}
