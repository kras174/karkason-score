import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/performance/performance_metrics.dart';
import '../data/photo_pipeline_stages.dart';
import '../domain/photo_pipeline_models.dart';

final cameraCaptureStageProvider = Provider<CameraCaptureStage>((ref) {
  return const MockCameraCaptureStage();
});

final openCvPreprocessingStageProvider = Provider<OpenCvPreprocessingStage>((ref) {
  return const MockOpenCvPreprocessingStage();
});

final liteRtInferenceStageProvider = Provider<LiteRtInferenceStage>((ref) {
  return const MockLiteRtInferenceStage();
});

final photoScoringControllerProvider =
    NotifierProvider<PhotoScoringController, PhotoScoringState>(
  PhotoScoringController.new,
);

enum PhotoPipelineStatus {
  idle,
  running,
  readyForCorrection,
  failed,
}

class PhotoScoringState {
  const PhotoScoringState({
    required this.status,
    required this.detectedItems,
    required this.pipelineSteps,
    required this.performanceSamples,
    this.error,
    this.modelName,
  });

  factory PhotoScoringState.initial() {
    return const PhotoScoringState(
      status: PhotoPipelineStatus.idle,
      detectedItems: <DetectedBoardItem>[],
      pipelineSteps: <String>[],
      performanceSamples: <PerformanceSample>[],
    );
  }

  final PhotoPipelineStatus status;
  final List<DetectedBoardItem> detectedItems;
  final List<String> pipelineSteps;
  final List<PerformanceSample> performanceSamples;
  final String? error;
  final String? modelName;

  PhotoScoringState copyWith({
    PhotoPipelineStatus? status,
    List<DetectedBoardItem>? detectedItems,
    List<String>? pipelineSteps,
    List<PerformanceSample>? performanceSamples,
    String? error,
    String? modelName,
    bool clearError = false,
  }) {
    return PhotoScoringState(
      status: status ?? this.status,
      detectedItems: detectedItems ?? this.detectedItems,
      pipelineSteps: pipelineSteps ?? this.pipelineSteps,
      performanceSamples: performanceSamples ?? this.performanceSamples,
      error: clearError ? null : (error ?? this.error),
      modelName: modelName ?? this.modelName,
    );
  }
}

class PhotoScoringController extends Notifier<PhotoScoringState> {
  final PerformanceTracker _performance = PerformanceTracker();

  @override
  PhotoScoringState build() {
    return PhotoScoringState.initial();
  }

  Future<void> runPipeline() async {
    state = state.copyWith(
      status: PhotoPipelineStatus.running,
      pipelineSteps: const <String>[],
      clearError: true,
    );

    try {
      final CameraCaptureStage cameraStage = ref.read(cameraCaptureStageProvider);
      final OpenCvPreprocessingStage preprocessingStage = ref.read(
        openCvPreprocessingStageProvider,
      );
      final LiteRtInferenceStage inferenceStage = ref.read(
        liteRtInferenceStageProvider,
      );

      final PhotoFrame captured = await _performance.measure<PhotoFrame>(
        'photo.capture',
        cameraStage.capture,
      );
      final PreprocessedPhotoFrame preprocessed =
          await _performance.measure<PreprocessedPhotoFrame>(
        'photo.preprocess',
        () => preprocessingStage.preprocess(captured),
        metadata: <String, Object?>{
          'sourceWidth': captured.width,
          'sourceHeight': captured.height,
        },
      );
      final InferenceResult inference = await _performance.measure<InferenceResult>(
        'photo.inference',
        () => inferenceStage.infer(preprocessed),
        metadata: <String, Object?>{
          'operations': preprocessed.operations.join(','),
        },
      );

      state = state.copyWith(
        status: PhotoPipelineStatus.readyForCorrection,
        detectedItems: inference.items,
        pipelineSteps: preprocessed.operations,
        modelName: inference.modelName,
        performanceSamples: _performance.samples,
      );
    } on Object catch (error) {
      state = state.copyWith(
        status: PhotoPipelineStatus.failed,
        error: error.toString(),
      );
    }
  }

  void updateDetectedItem({
    required String itemId,
    String? label,
    int? ownerPlayer,
    double? confidence,
  }) {
    state = state.copyWith(
      detectedItems: state.detectedItems
          .map(
            (DetectedBoardItem item) => item.id == itemId
                ? item.copyWith(
                    label: label,
                    ownerPlayer: ownerPlayer,
                    confidence: confidence,
                  )
                : item,
          )
          .toList(growable: false),
    );
  }

  void removeDetectedItem(String itemId) {
    state = state.copyWith(
      detectedItems: state.detectedItems
          .where((DetectedBoardItem item) => item.id != itemId)
          .toList(growable: false),
    );
  }
}
