import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/players/player_profile.dart';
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
    final AsyncValue<ManualScoringState> stateValue =
        ref.watch(manualScoringControllerProvider);
    final Map<int, PlayerProfile> profiles = ref.watch(playerProfilesProvider);

    final Widget body = stateValue.when(
        data: (ManualScoringState state) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 24),
            children: <Widget>[
              Text(
                'Очки',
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
                        'Текущий счёт',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 10),
                      for (final int player in ([...state.players]
                        ..sort((a, b) => (state.currentTotals[b] ?? 0)
                            .compareTo(state.currentTotals[a] ?? 0))))
                        _PlayerScoreRow(
                          profile: profiles[player] ??
                              PlayerProfile.defaultFor(player),
                          score: state.currentTotals[player] ?? 0,
                          onTap: () => _showEditPlayerDialog(
                            context: context,
                            ref: ref,
                            playerId: player,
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
                      profiles: profiles,
                      feature: FeatureKind.road,
                    ),
                    child: const Text('+ Дорога'),
                  ),
                  FilledButton.tonal(
                    onPressed: () => _showFeatureDialog(
                      context: context,
                      ref: ref,
                      players: state.players,
                      profiles: profiles,
                      feature: FeatureKind.city,
                    ),
                    child: const Text('+ Город'),
                  ),
                  FilledButton.tonal(
                    onPressed: () => _showFeatureDialog(
                      context: context,
                      ref: ref,
                      players: state.players,
                      profiles: profiles,
                      feature: FeatureKind.monastery,
                    ),
                    child: const Text('+ Монастырь'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      ref
                          .read(manualScoringControllerProvider.notifier)
                          .undoLastEvent();
                    },
                    icon: const Icon(Icons.undo),
                    label: const Text('Отменить'),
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
                label: const Text('Итоги игры'),
              ),
              const SizedBox(height: 18),
              Text(
                'Журнал событий',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              if (state.duringGameEvents.isEmpty)
                const Text('Событий пока нет.')
              else
                ...state.duringGameEvents.reversed.map(
                  (FeatureScoreEvent event) {
                    final PlayerProfile profile =
                        profiles[event.playerId] ??
                            PlayerProfile.defaultFor(event.playerId);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: profile.color,
                          foregroundColor: Colors.white,
                          child: Text(
                            profile.name.isNotEmpty
                                ? profile.name[0].toUpperCase()
                                : '${event.playerId}',
                          ),
                        ),
                        title: Text(
                          '${profile.name} — ${_featureLabel(event.feature)} (${_phaseLabel(event.phase)})',
                        ),
                        subtitle: Text(
                          'тайлы=${event.tileCount}, щиты=${event.shieldCount}, '
                          'клетки=${event.monasteryTilesCovered}',
                        ),
                      ),
                    );
                  },
                ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object err, StackTrace stack) {
          return Center(
            child: Text('Ошибка загрузки: $err'),
          );
        },
      );

    if (embedInScaffold) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Каркассон'),
      ),
      body: body,
    );
  }

  Future<void> _showFeatureDialog({
    required BuildContext context,
    required WidgetRef ref,
    required List<int> players,
    required Map<int, PlayerProfile> profiles,
    required FeatureKind feature,
  }) async {
    int selectedPlayer = players.first;
    int tileCount = feature == FeatureKind.monastery ? 0 : 1;
    int shieldCount = 0;

    final bool? shouldSave = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('+ ${_featureLabel(feature)}'),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  DropdownButtonFormField<int>(
                    initialValue: selectedPlayer,
                    decoration: const InputDecoration(labelText: 'Игрок'),
                    items: players
                        .map(
                          (id) => DropdownMenuItem<int>(
                            value: id,
                            child: Row(
                              children: <Widget>[
                                CircleAvatar(
                                  radius: 10,
                                  backgroundColor: (profiles[id] ??
                                          PlayerProfile.defaultFor(id))
                                      .color,
                                ),
                                const SizedBox(width: 8),
                                Text((profiles[id] ??
                                        PlayerProfile.defaultFor(id))
                                    .name),
                              ],
                            ),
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
                      decoration:
                          const InputDecoration(labelText: 'Количество тайлов'),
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
                      decoration:
                          const InputDecoration(labelText: 'Количество щитов'),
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
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Сохранить'),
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

String _phaseLabel(ScorePhase phase) {
  switch (phase) {
    case ScorePhase.duringGame:
      return 'в игре';
    case ScorePhase.endGame:
      return 'финал';
  }
}

Future<void> _showEditPlayerDialog({
  required BuildContext context,
  required WidgetRef ref,
  required int playerId,
}) async {
  final PlayerProfilesNotifier notifier =
      ref.read(playerProfilesProvider.notifier);
  final PlayerProfile initial =
      ref.read(playerProfilesProvider)[playerId] ??
          PlayerProfile.defaultFor(playerId);

  final TextEditingController nameController =
      TextEditingController(text: initial.name);

  await showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      Color selectedColor = initial.color;
      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          return AlertDialog(
            title: Text('Игрок ${initial.id}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Имя'),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Цвет',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  children: kPlayerPalette.map((Color color) {
                    final bool selected = selectedColor == color;
                    return GestureDetector(
                      onTap: () => setState(() => selectedColor = color),
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: color,
                        child: selected
                            ? const Icon(Icons.check,
                                color: Colors.white, size: 18)
                            : null,
                      ),
                    );
                  }).toList(growable: false),
                ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Отмена'),
              ),
              FilledButton(
                onPressed: () {
                  notifier.updateName(playerId, nameController.text);
                  notifier.updateColor(playerId, selectedColor);
                  Navigator.of(context).pop();
                },
                child: const Text('Сохранить'),
              ),
            ],
          );
        },
      );
    },
  );

  nameController.dispose();
}

class _PlayerScoreRow extends StatelessWidget {
  const _PlayerScoreRow({
    required this.profile,
    required this.score,
    required this.onTap,
  });

  final PlayerProfile profile;
  final int score;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            colors: <Color>[
              profile.color.withValues(alpha: 0.22),
              profile.color.withValues(alpha: 0.10),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: <Widget>[
            CircleAvatar(
              radius: 14,
              backgroundColor: profile.color,
              foregroundColor: Colors.white,
              child: Text(
                profile.name.isNotEmpty
                    ? profile.name[0].toUpperCase()
                    : '${profile.id}',
                style: const TextStyle(fontSize: 13),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                profile.name,
                style: theme.textTheme.titleMedium,
              ),
            ),
            Icon(Icons.edit_outlined,
                size: 16,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.35)),
            const SizedBox(width: 8),
            Text(
              '$score',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerCountPicker extends ConsumerWidget {
  const _PlayerCountPicker({required this.initialCount});

  final int initialCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    int selectedCount = initialCount;
    return DropdownButtonFormField<int>(
      initialValue: selectedCount,
      decoration: const InputDecoration(labelText: 'Игроки'),
      items: List<DropdownMenuItem<int>>.generate(
        5,
        (int index) {
          final int count = index + 2;
          return DropdownMenuItem<int>(
            value: count,
            child: Text(_playersLabel(count)),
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

String _playersLabel(int n) {
  if (n >= 2 && n <= 4) return '$n игрока';
  return '$n игроков';
}
