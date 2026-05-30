import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/game_snapshot/game_snapshot.dart';
import '../../../core/players/player_profile.dart';
import '../../../core/rules/scoring_models.dart';
import '../application/manual_scoring_controller.dart';
import '../../sharing/presentation/scan_page.dart';
import '../../sharing/presentation/share_sheet.dart';
import 'endgame_wizard_page.dart';

// ─── Page ────────────────────────────────────────────────────────────────────

class ManualScoringPage extends ConsumerStatefulWidget {
  const ManualScoringPage({super.key, this.embedInScaffold = false});

  final bool embedInScaffold;

  @override
  ConsumerState<ManualScoringPage> createState() => _ManualScoringPageState();
}

class _ManualScoringPageState extends ConsumerState<ManualScoringPage> {
  /// Which player's feature input is currently open.
  int? _expandedPlayerId;
  FeatureKind? _expandedFeature;

  void _onFeatureTapped(int playerId, FeatureKind feature) {
    if (feature == FeatureKind.monastery) {
      // Монастырь всегда 9 — сразу добавляем без раскрытия.
      ref.read(manualScoringControllerProvider.notifier).addDuringGameEvent(
            FeatureScoreEvent(
              playerId: playerId,
              feature: FeatureKind.monastery,
              phase: ScorePhase.duringGame,
              tileCount: 0,
            ),
          );
      _collapse();
      return;
    }

    setState(() {
      if (_expandedPlayerId == playerId && _expandedFeature == feature) {
        _expandedPlayerId = null;
        _expandedFeature = null;
      } else {
        _expandedPlayerId = playerId;
        _expandedFeature = feature;
      }
    });
  }

  void _onConfirm(FeatureScoreEvent event) {
    ref
        .read(manualScoringControllerProvider.notifier)
        .addDuringGameEvent(event);
    _collapse();
  }

  void _collapse() {
    setState(() {
      _expandedPlayerId = null;
      _expandedFeature = null;
    });
  }

  Future<void> _shareGame(
      BuildContext context, ManualScoringState state) async {
    final Map<int, PlayerProfile> profiles = ref.read(playerProfilesProvider);
    final GameSnapshot snapshot = GameSnapshot(
      profiles: state.players
          .map((int id) =>
              profiles[id] ?? PlayerProfile.defaultFor(id))
          .toList(growable: false),
      events: state.duringGameEvents,
    );
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ShareSheet(snapshot: snapshot),
    );
  }

  Future<void> _scanGame(BuildContext context) async {
    final GameSnapshot? snapshot = await Navigator.of(context).push<GameSnapshot>(
      MaterialPageRoute<GameSnapshot>(builder: (_) => const ScanPage()),
    );
    if (snapshot == null || !context.mounted) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Импортировать игру?'),
        content: Text(
          'Будет загружена игра: ${snapshot.profiles.map((p) => p.name).join(', ')}.\n'
          'Текущие данные будут заменены.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Импортировать'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    _collapse();
    await ref
        .read(manualScoringControllerProvider.notifier)
        .importSnapshot(snapshot);
  }

  Future<void> _confirmNewGame(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Новая игра?'),
        content: const Text(
          'Все очки и события будут сброшены. Имена и цвета игроков сохранятся.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Сбросить'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    _collapse();
    await ref.read(manualScoringControllerProvider.notifier).newGame();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<ManualScoringState> stateValue =
        ref.watch(manualScoringControllerProvider);
    final Map<int, PlayerProfile> profiles = ref.watch(playerProfilesProvider);

    final Widget body = stateValue.when(
      data: (ManualScoringState state) {
        final List<int> sortedPlayers = <int>[...state.players]
          ..sort((int a, int b) => (state.currentTotals[b] ?? 0)
              .compareTo(state.currentTotals[a] ?? 0));

        return ListView(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 32),
          children: <Widget>[
            _PlayerCountPicker(initialCount: state.players.length),
            const SizedBox(height: 12),
            for (final int playerId in sortedPlayers)
              _PlayerScoringCard(
                key: ValueKey<int>(playerId),
                profile: profiles[playerId] ?? PlayerProfile.defaultFor(playerId),
                score: state.currentTotals[playerId] ?? 0,
                expandedFeature: _expandedPlayerId == playerId
                    ? _expandedFeature
                    : null,
                onFeatureTap: (FeatureKind f) =>
                    _onFeatureTapped(playerId, f),
                onConfirm: _onConfirm,
                onEditTap: () => _showEditPlayerDialog(
                  context: context,
                  ref: ref,
                  playerId: playerId,
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: () => ref
                      .read(manualScoringControllerProvider.notifier)
                      .undoLastEvent(),
                  icon: const Icon(Icons.undo),
                  label: const Text('Отменить'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      _collapse();
                      final EndgameInput? endgameInput =
                          await Navigator.of(context).push<EndgameInput>(
                        MaterialPageRoute<EndgameInput>(
                          builder: (_) => EndgameWizardPage(
                            players: state.players,
                            initialInput: state.endgameInput,
                          ),
                        ),
                      );
                      if (endgameInput == null) return;
                      await ref
                          .read(manualScoringControllerProvider.notifier)
                          .applyEndgameInput(endgameInput);
                    },
                    icon: const Icon(Icons.flag),
                    label: const Text('Итоги игры'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _shareGame(context, state),
                    icon: const Icon(Icons.qr_code, size: 18),
                    label: const Text('Поделиться'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _scanGame(context),
                    icon: const Icon(Icons.qr_code_scanner, size: 18),
                    label: const Text('Сканировать'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _confirmNewGame(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor:
                      Theme.of(context).colorScheme.error,
                  side: BorderSide(
                    color: Theme.of(context)
                        .colorScheme
                        .error
                        .withValues(alpha: 0.5),
                  ),
                ),
                icon: const Icon(Icons.restart_alt),
                label: const Text('Новая игра'),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Журнал событий',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            if (state.duringGameEvents.isEmpty)
              const Text('Событий пока нет.')
            else
              ...state.duringGameEvents.reversed.map(
                (FeatureScoreEvent event) {
                  final PlayerProfile p = profiles[event.playerId] ??
                      PlayerProfile.defaultFor(event.playerId);
                  return _EventLogTile(event: event, profile: p);
                },
              ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object err, StackTrace _) =>
          Center(child: Text('Ошибка загрузки: $err')),
    );

    if (widget.embedInScaffold) return body;

    return Scaffold(
      appBar: AppBar(title: const Text('Каркассон')),
      body: body,
    );
  }
}

// ─── Player scoring card ──────────────────────────────────────────────────────

class _PlayerScoringCard extends StatefulWidget {
  const _PlayerScoringCard({
    super.key,
    required this.profile,
    required this.score,
    required this.expandedFeature,
    required this.onFeatureTap,
    required this.onConfirm,
    required this.onEditTap,
  });

  final PlayerProfile profile;
  final int score;
  final FeatureKind? expandedFeature;
  final void Function(FeatureKind feature) onFeatureTap;
  final void Function(FeatureScoreEvent event) onConfirm;
  final VoidCallback onEditTap;

  @override
  State<_PlayerScoringCard> createState() => _PlayerScoringCardState();
}

class _PlayerScoringCardState extends State<_PlayerScoringCard> {
  int _tiles = 1;
  int _shields = 0;
  bool _hasInn = false;
  bool _hasCathedral = false;

  @override
  void didUpdateWidget(covariant _PlayerScoringCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expandedFeature != widget.expandedFeature) {
      _tiles = 1;
      _shields = 0;
      _hasInn = false;
      _hasCathedral = false;
    }
  }

  int _previewScore() {
    switch (widget.expandedFeature) {
      case FeatureKind.road:
        return _hasInn ? _tiles * 2 : _tiles;
      case FeatureKind.city:
        return _hasCathedral
            ? (_tiles + _shields) * 3
            : _tiles * 2 + _shields * 2;
      case FeatureKind.monastery:
      case null:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = widget.profile.color;
    final bool isExpanded = widget.expandedFeature != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // ── Header row ──
            Row(
              children: <Widget>[
                GestureDetector(
                  onTap: widget.onEditTap,
                  child: CircleAvatar(
                    radius: 17,
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    child: Text(
                      widget.profile.name.isNotEmpty
                          ? widget.profile.name[0].toUpperCase()
                          : '${widget.profile.id}',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: widget.onEditTap,
                    child: Text(
                      widget.profile.name,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                Text(
                  '${widget.score}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // ── Feature chips ──
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                _FeatureChip(
                  label: 'Дорога',
                  color: color,
                  isActive: widget.expandedFeature == FeatureKind.road,
                  onTap: () => widget.onFeatureTap(FeatureKind.road),
                ),
                _FeatureChip(
                  label: 'Город',
                  color: color,
                  isActive: widget.expandedFeature == FeatureKind.city,
                  onTap: () => widget.onFeatureTap(FeatureKind.city),
                ),
                _FeatureChip(
                  label: 'Монастырь',
                  badge: '+9',
                  color: color,
                  isActive: false,
                  onTap: () => widget.onFeatureTap(FeatureKind.monastery),
                ),
              ],
            ),
            // ── Inline stepper ──
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeInOut,
              child: isExpanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const SizedBox(height: 12),
                        Divider(
                            height: 1,
                            color: theme.colorScheme.outlineVariant),
                        const SizedBox(height: 10),
                        // Modifier toggles (Inns & Cathedrals)
                        if (widget.expandedFeature ==
                            FeatureKind.road) ...<Widget>[
                          _ToggleChip(
                            label: 'Таверна ×2',
                            value: _hasInn,
                            color: color,
                            onToggle: () =>
                                setState(() => _hasInn = !_hasInn),
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (widget.expandedFeature ==
                            FeatureKind.city) ...<Widget>[
                          _ToggleChip(
                            label: 'Собор ×3',
                            value: _hasCathedral,
                            color: color,
                            onToggle: () => setState(
                                () => _hasCathedral = !_hasCathedral),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Row(
                          children: <Widget>[
                            _Stepper(
                              label: 'Тайлы',
                              value: _tiles,
                              min: 1,
                              onDecrement: () =>
                                  setState(() => _tiles--),
                              onIncrement: () =>
                                  setState(() => _tiles++),
                            ),
                            if (widget.expandedFeature ==
                                FeatureKind.city) ...<Widget>[
                              const SizedBox(width: 12),
                              _Stepper(
                                label: 'Щиты',
                                value: _shields,
                                min: 0,
                                onDecrement: () =>
                                    setState(() => _shields--),
                                onIncrement: () =>
                                    setState(() => _shields++),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: color,
                              minimumSize: const Size(88, 44),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20),
                            ),
                            onPressed: () => widget.onConfirm(
                              FeatureScoreEvent(
                                playerId: widget.profile.id,
                                feature: widget.expandedFeature!,
                                phase: ScorePhase.duringGame,
                                tileCount: _tiles,
                                shieldCount: _shields,
                                hasInn: _hasInn,
                                hasCathedral: _hasCathedral,
                              ),
                            ),
                            child: Text(
                              '+${_previewScore()}',
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Feature chip ─────────────────────────────────────────────────────────────

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({
    required this.label,
    required this.color,
    required this.isActive,
    required this.onTap,
    this.badge,
  });

  final String label;
  final Color color;
  final bool isActive;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color:
              isActive ? color : color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? color
                : color.withValues(alpha: 0.30),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isActive ? Colors.white : color,
              ),
            ),
            if (badge != null) ...<Widget>[
              const SizedBox(width: 4),
              Text(
                badge!,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isActive
                      ? Colors.white.withValues(alpha: 0.75)
                      : color.withValues(alpha: 0.65),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Toggle chip (expansion modifiers) ───────────────────────────────────────

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
    required this.label,
    required this.value,
    required this.color,
    required this.onToggle,
  });

  final String label;
  final bool value;
  final Color color;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: value ? color.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: value ? color : color.withValues(alpha: 0.30),
            width: 1.4,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              value ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 15,
              color: value ? color : color.withValues(alpha: 0.5),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Stepper ─────────────────────────────────────────────────────────────────

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.min,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String label;
  final int value;
  final int min;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label,
            style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface
                    .withValues(alpha: 0.6))),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _StepButton(
              icon: Icons.remove,
              onPressed: value > min ? onDecrement : null,
            ),
            SizedBox(
              width: 38,
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            _StepButton(
              icon: Icons.add,
              onPressed: onIncrement,
            ),
          ],
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 34,
      child: IconButton.outlined(
        padding: EdgeInsets.zero,
        iconSize: 16,
        icon: Icon(icon),
        onPressed: onPressed,
      ),
    );
  }
}

// ─── Event log tile ───────────────────────────────────────────────────────────

class _EventLogTile extends StatelessWidget {
  const _EventLogTile({required this.event, required this.profile});

  final FeatureScoreEvent event;
  final PlayerProfile profile;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          radius: 14,
          backgroundColor: profile.color,
          foregroundColor: Colors.white,
          child: Text(
            profile.name.isNotEmpty
                ? profile.name[0].toUpperCase()
                : '${event.playerId}',
            style: const TextStyle(fontSize: 12),
          ),
        ),
        title: Text(
          '${profile.name} — ${_featureLabel(event.feature)}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${_phaseLabel(event.phase)} · '
          'тайлы ${event.tileCount}'
          '${event.shieldCount > 0 ? ' · щиты ${event.shieldCount}' : ''}'
          '${event.hasInn ? ' · Таверна' : ''}'
          '${event.hasCathedral ? ' · Собор' : ''}',
          style: const TextStyle(fontSize: 12),
        ),
      ),
    );
  }
}

// ─── Player count picker ──────────────────────────────────────────────────────

class _PlayerCountPicker extends ConsumerWidget {
  const _PlayerCountPicker({required this.initialCount});

  final int initialCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    int selectedCount = initialCount;
    return DropdownButtonFormField<int>(
      initialValue: selectedCount,
      decoration: const InputDecoration(labelText: 'Игроки'),
      items: List<DropdownMenuItem<int>>.generate(5, (int i) {
        final int n = i + 2;
        return DropdownMenuItem<int>(
            value: n, child: Text(_playersLabel(n)));
      }),
      onChanged: (int? value) {
        if (value == null) return;
        selectedCount = value;
        ref
            .read(manualScoringControllerProvider.notifier)
            .setPlayers(value);
      },
    );
  }
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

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

String _playersLabel(int n) {
  if (n >= 2 && n <= 4) return '$n игрока';
  return '$n игроков';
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
                const Text('Цвет',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  children: kPlayerPalette.map((Color color) {
                    final bool selected = selectedColor == color;
                    return GestureDetector(
                      onTap: () =>
                          setState(() => selectedColor = color),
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
