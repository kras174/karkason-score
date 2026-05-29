import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

    return ListView(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 24),
      children: <Widget>[
        Text(
          'Local multiplayer (MVP abstraction)',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 10),
        Text('Device ID: ${state.deviceId}'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            Chip(
              avatar: const Icon(Icons.hub, size: 18),
              label: Text('Mode: ${state.status.name}'),
            ),
            Chip(
              avatar: const Icon(Icons.group, size: 18),
              label: Text('${state.players.length} players'),
            ),
            const Chip(
              avatar: Icon(Icons.shield, size: 18),
              label: Text('Conflict-safe log'),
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
              label: const Text('Host session'),
            ),
            OutlinedButton.icon(
              onPressed: () => _showJoinDialog(context, controller),
              icon: const Icon(Icons.qr_code_2),
              label: const Text('Join by QR payload'),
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
          label: const Text('Inject mock remote update'),
        ),
        const SizedBox(height: 18),
        Text(
          'Event log',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 8),
        if (state.eventLog.isEmpty)
          const Text('No multiplayer events yet.')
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
          title: const Text('Join multiplayer session'),
          content: TextField(
            controller: _joinPayloadController,
            maxLines: 5,
            minLines: 3,
            decoration: const InputDecoration(
              hintText: 'Paste QR payload JSON',
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Join'),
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

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.state,
  });

  final MultiplayerSessionState state;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Status: ${state.status.name}'),
            if (state.sessionId != null) Text('Session: ${state.sessionId}'),
            const SizedBox(height: 10),
            const Text(
              'Live totals',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            for (final int player in state.players)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: _playerAccent(player).withValues(alpha: 0.14),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(child: Text('Player $player')),
                    Text(
                      '${state.totals[player] ?? 0}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            if (state.bootstrapPayload != null) ...<Widget>[
              const SizedBox(height: 8),
              const Text(
                'QR bootstrap payload:',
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
      decoration: const InputDecoration(labelText: 'Players in session'),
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
        onChanged(value);
      },
    );
  }
}

class _AdjustmentCard extends StatefulWidget {
  const _AdjustmentCard({
    required this.players,
    required this.onAddDelta,
    required this.onUndo,
  });

  final List<int> players;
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
              decoration: const InputDecoration(labelText: 'Player'),
              items: widget.players
                  .map(
                    (int playerId) => DropdownMenuItem<int>(
                      value: playerId,
                      child: Text('Player $playerId'),
                    ),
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
              decoration: const InputDecoration(labelText: 'Points delta'),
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
                  child: const Text('Apply event'),
                ),
                OutlinedButton.icon(
                  onPressed: widget.onUndo,
                  icon: const Icon(Icons.undo),
                  label: const Text('Undo'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
