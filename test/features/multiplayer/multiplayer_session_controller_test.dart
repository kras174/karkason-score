import 'dart:async';

import 'package:carcassonne_score_app/features/multiplayer/application/multiplayer_session_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  test('host and join peers synchronize score events', () async {
    final ProviderContainer hostContainer = ProviderContainer();
    final ProviderContainer joinContainer = ProviderContainer();
    addTearDown(hostContainer.dispose);
    addTearDown(joinContainer.dispose);

    final MultiplayerSessionController hostController = hostContainer.read(
      multiplayerSessionControllerProvider.notifier,
    );
    final MultiplayerSessionController joinController = joinContainer.read(
      multiplayerSessionControllerProvider.notifier,
    );

    await hostController.startHosting();
    final String payload =
        hostContainer.read(multiplayerSessionControllerProvider).bootstrapPayload!;
    await joinController.joinFromBootstrap(payload);
    await hostController.addScoreDelta(playerId: 1, delta: 4);

    await Future<void>.delayed(const Duration(milliseconds: 20));

    final hostState = hostContainer.read(multiplayerSessionControllerProvider);
    final joinState = joinContainer.read(multiplayerSessionControllerProvider);

    expect(hostState.totals[1], 4);
    expect(joinState.totals[1], 4);
    expect(joinState.eventLog, isNotEmpty);
  });
}
