import '../../../core/performance/performance_metrics.dart';
import '../data/photo_pipeline_stages.dart';

class PhotoPipelineProfileResult {
  const PhotoPipelineProfileResult({
    required this.iterations,
    required this.captureSummary,
    required this.preprocessSummary,
    required this.inferenceSummary,
    required this.endToEndSummary,
  });

  final int iterations;
  final PerformanceSummary captureSummary;
  final PerformanceSummary preprocessSummary;
  final PerformanceSummary inferenceSummary;
  final PerformanceSummary endToEndSummary;
}

Future<PhotoPipelineProfileResult> runPhotoPipelineProfile({
  required int iterations,
  required CameraCaptureStage camera,
  required OpenCvPreprocessingStage preprocessing,
  required LiteRtInferenceStage inference,
}) async {
  final PerformanceTracker tracker = PerformanceTracker();
  for (int i = 0; i < iterations; i += 1) {
    await tracker.measure<void>('photo.e2e', () async {
      final frame = await tracker.measure('photo.capture', camera.capture);
      final preprocessed = await tracker.measure(
        'photo.preprocess',
        () => preprocessing.preprocess(frame),
      );
      await tracker.measure(
        'photo.inference',
        () => inference.infer(preprocessed),
      );
    });
  }

  return PhotoPipelineProfileResult(
    iterations: iterations,
    captureSummary: tracker.summarizeByPrefix('photo.capture'),
    preprocessSummary: tracker.summarizeByPrefix('photo.preprocess'),
    inferenceSummary: tracker.summarizeByPrefix('photo.inference'),
    endToEndSummary: tracker.summarizeByPrefix('photo.e2e'),
  );
}
