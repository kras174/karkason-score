import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/players/player_profile.dart';
import '../application/multiplayer_session_controller.dart';
import '../domain/sync_event.dart';

class MultiplayerPage extends ConsumerStatefulWidget {
  const MultiplayerPage({super.key});

  @override
  ConsumerState<MultiplayerPage> createState() => _MultiplayerPageState();
}

class _MultiplayerPageState extends ConsumerState<MultiplayerPage> {
  final TextEditingController _joinPayloadController = TextEditingController();

  @override
  void dispose() {
    _joinPayloadController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final MultiplayerSessionState state = ref.watch(
      multiplayerSessionControllerProvider,
    );
    final MultiplayerSessionController controller = ref.read(
      multiplayerSessionControllerProvider.notifier,
    );
    final Map<int, PlayerProfile> profiles = ref.watch(playerProfilesProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 24),
      children: <Widget>[
        Text(
          'Мультиплеер',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 10),
        Text('ID устройства: ${state.deviceId}'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            Chip(
              avatar: const Icon(Icons.hub, size: 18),
              label: Text('Режим: ${_statusLabel(state.status)}'),
            ),
            Chip(
              avatar: const Icon(Icons.group, size: 18),
              label: Text(_playersLabel(state.players.length)),
            ),
            const Chip(
              avatar: Icon(Icons.shield, size: 18),
              label: Text('Синхронизация'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            FilledButton.icon(
              onPressed: () => controller.startHosting(),
              icon: const Icon(Icons.wifi_tethering),
              label: const Text('Создать сессию'),
            ),
            OutlinedButton.icon(
              onPressed: () => _showJoinDialog(context, controller),
              icon: const Icon(Icons.qr_code_2),
              label: const Text('Войти по QR'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _StatusCard(state: state),
        if (state.lastError != null) ...<Widget>[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: theme.colorScheme.errorContainer.withValues(alpha: 0.45),
            ),
            child: Text(
              state.lastError!,
              style: TextStyle(color: theme.colorScheme.onErrorContainer),
            ),
          ),
        ],
        const SizedBox(height: 16),
        _PlayersPicker(
          currentCount: state.players.length,
          onChanged: controller.setPlayersCount,
        ),
        const SizedBox(height: 16),
        _AdjustmentCard(
          players: state.players,
          profiles: profiles,
          onAddDelta: (int playerId, int delta) async {
            await controller.addScoreDelta(
              playerId: playerId,
              delta: delta,
            );
          },
          onUndo: controller.undoLatestScoringEvent,
        ),
        const SizedBox(height: 16),
        FilledButton.tonalIcon(
          onPressed: () => controller.injectMockRemoteDelta(
            playerId: state.players.first,
            delta: 2,
          ),
          icon: const Icon(Icons.bug_report),
          label: const Text('Тест: удалённое обновление'),
        ),
        const SizedBox(height: 18),
        Text(
          'Журнал событий',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 8),
        if (state.eventLog.isEmpty)
          const Text('Событий пока нет.')
        else
          ...state.eventLog.reversed.map(
            (MultiplayerSyncEvent event) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                title: Text('${event.type.name} @${event.lamportClock}'),
                subtitle: Text(event.payload.toString()),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _showJoinDialog(
    BuildContext context,
    MultiplayerSessionController controller,
  ) async {
    _joinPayloadController.clear();
    final bool? join = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Войти в сессию'),
          content: TextField(
            controller: _joinPayloadController,
            maxLines: 5,
            minLines: 3,
            decoration: const InputDecoration(
              hintText: 'Вставьте JSON из QR-кода',
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Войти'),
            ),
          ],
        );
      },
    );

    if (join != true) {
      return;
    }
    await controller.joinFromBootstrap(_joinPayloadController.text);
  }
}

class _StatusCard extends ConsumerWidget {
  const _StatusCard({
    required this.state,
  });

  final MultiplayerSessionState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Map<int, PlayerProfile> profiles = ref.watch(playerProfilesProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Статус: ${_statusLabel(state.status)}'),
            if (state.sessionId != null) Text('Сессия: ${state.sessionId}'),
            const SizedBox(height: 10),
            const Text(
              'Текущий счёт',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            for (final int player in ([...state.players]
              ..sort((a, b) =>
                  (state.totals[b] ?? 0).compareTo(state.totals[a] ?? 0))))
              _PlayerTotalRow(
                profile:
                    profiles[player] ?? PlayerProfile.defaultFor(player),
                score: state.totals[player] ?? 0,
              ),
            if (state.bootstrapPayload != null) ...<Widget>[
              const SizedBox(height: 8),
              const Text(
                'QR данные сессии:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              SelectableText(state.bootstrapPayload!),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlayerTotalRow extends StatelessWidget {
  const _PlayerTotalRow({required this.profile, required this.score});

  final PlayerProfile profile;
  final int score;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: profile.color.withValues(alpha: 0.14),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 12,
            backgroundColor: profile.color,
            foregroundColor: Colors.white,
            child: Text(
              profile.name.isNotEmpty
                  ? profile.name[0].toUpperCase()
                  : '${profile.id}',
              style: const TextStyle(fontSize: 12),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(profile.name)),
          Text(
            '$score',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

String _statusLabel(MultiplayerConnectionStatus status) {
  switch (status) {
    case MultiplayerConnectionStatus.disconnected:
      return 'не подключён';
    case MultiplayerConnectionStatus.hosting:
      return 'хост';
    case MultiplayerConnectionStatus.joined:
      return 'подключён';
  }
}

String _playersLabel(int n) {
  if (n >= 2 && n <= 4) return '$n игрока';
  return '$n игроков';
}

class _PlayersPicker extends StatelessWidget {
  const _PlayersPicker({
    required this.currentCount,
    required this.onChanged,
  });

  final int currentCount;
  final Future<void> Function(int count) onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      initialValue: currentCount,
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
        onChanged(value);
      },
    );
  }
}

class _AdjustmentCard extends StatefulWidget {
  const _AdjustmentCard({
    required this.players,
    required this.profiles,
    required this.onAddDelta,
    required this.onUndo,
  });

  final List<int> players;
  final Map<int, PlayerProfile> profiles;
  final Future<void> Function(int playerId, int delta) onAddDelta;
  final Future<void> Function() onUndo;

  @override
  State<_AdjustmentCard> createState() => _AdjustmentCardState();
}

class _AdjustmentCardState extends State<_AdjustmentCard> {
  late int _selectedPlayer;
  int _delta = 2;

  @override
  void initState() {
    super.initState();
    _selectedPlayer = widget.players.first;
  }

  @override
  void didUpdateWidget(covariant _AdjustmentCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.players.contains(_selectedPlayer)) {
      _selectedPlayer = widget.players.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: <Widget>[
            DropdownButtonFormField<int>(
              initialValue: _selectedPlayer,
              decoration: const InputDecoration(labelText: 'Игрок'),
              items: widget.players
                  .map(
                    (int playerId) {
                      final PlayerProfile profile = widget.profiles[playerId] ??
                          PlayerProfile.defaultFor(playerId);
                      return DropdownMenuItem<int>(
                        value: playerId,
                        child: Row(
                          children: <Widget>[
                            CircleAvatar(
                              radius: 10,
                              backgroundColor: profile.color,
                            ),
                            const SizedBox(width: 8),
                            Text(profile.name),
                          ],
                        ),
                      );
                    },
                  )
                  .toList(growable: false),
              onChanged: (int? value) {
                if (value != null) {
                  setState(() => _selectedPlayer = value);
                }
              },
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: _delta,
              decoration: const InputDecoration(labelText: 'Изменение очков'),
              items: const <DropdownMenuItem<int>>[
                DropdownMenuItem<int>(value: -4, child: Text('-4')),
                DropdownMenuItem<int>(value: -2, child: Text('-2')),
                DropdownMenuItem<int>(value: -1, child: Text('-1')),
                DropdownMenuItem<int>(value: 1, child: Text('+1')),
                DropdownMenuItem<int>(value: 2, child: Text('+2')),
                DropdownMenuItem<int>(value: 4, child: Text('+4')),
                DropdownMenuItem<int>(value: 8, child: Text('+8')),
              ],
              onChanged: (int? value) {
                if (value != null) {
                  setState(() => _delta = value);
                }
              },
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                FilledButton(
                  onPressed: () => widget.onAddDelta(_selectedPlayer, _delta),
                  child: const Text('Применить'),
                ),
                OutlinedButton.icon(
                  onPressed: widget.onUndo,
                  icon: const Icon(Icons.undo),
                  label: const Text('Отменить'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
