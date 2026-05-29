import 'package:carcassonne_score_app/features/photo_scoring/data/photo_pipeline_stages.dart';
import 'package:carcassonne_score_app/features/photo_scoring/tools/photo_pipeline_profiler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('photo pipeline profiler returns per-stage summaries', () async {
    final PhotoPipelineProfileResult result = await runPhotoPipelineProfile(
      iterations: 3,
      camera: const MockCameraCaptureStage(),
      preprocessing: const MockOpenCvPreprocessingStage(),
      inference: const MockLiteRtInferenceStage(),
    );

    expect(result.iterations, 3);
    expect(result.captureSummary.count, 3);
    expect(result.preprocessSummary.count, 3);
    expect(result.inferenceSummary.count, 3);
    expect(result.endToEndSummary.count, 3);
    expect(result.endToEndSummary.maxMs, greaterThanOrEqualTo(0));
  });
}
