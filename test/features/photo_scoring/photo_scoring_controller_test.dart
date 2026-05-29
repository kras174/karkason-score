import 'package:carcassonne_score_app/features/photo_scoring/application/photo_scoring_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  test('photo scoring pipeline collects detections and metrics', () async {
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);

    final PhotoScoringController controller = container.read(
      photoScoringControllerProvider.notifier,
    );

    await controller.runPipeline();
    final PhotoScoringState state = container.read(photoScoringControllerProvider);

    expect(state.status, PhotoPipelineStatus.readyForCorrection);
    expect(state.detectedItems, isNotEmpty);
    expect(state.pipelineSteps, isNotEmpty);
    expect(
      state.performanceSamples.map((sample) => sample.name),
      containsAll(<String>['photo.capture', 'photo.preprocess', 'photo.inference']),
    );
  });

  test('photo correction can edit and remove detected items', () async {
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);
    final PhotoScoringController controller = container.read(
      photoScoringControllerProvider.notifier,
    );

    await controller.runPipeline();
    final String firstItemId =
        container.read(photoScoringControllerProvider).detectedItems.first.id;

    controller.updateDetectedItem(
      itemId: firstItemId,
      label: 'corrected_tile',
      ownerPlayer: 3,
      confidence: 0.99,
    );
    var state = container.read(photoScoringControllerProvider);
    expect(state.detectedItems.first.label, 'corrected_tile');
    expect(state.detectedItems.first.ownerPlayer, 3);

    controller.removeDetectedItem(firstItemId);
    state = container.read(photoScoringControllerProvider);
    expect(
      state.detectedItems.where((item) => item.id == firstItemId),
      isEmpty,
    );
  });
}
