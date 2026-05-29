import 'dart:typed_data';

import '../domain/photo_pipeline_models.dart';

abstract class CameraCaptureStage {
  Future<PhotoFrame> capture();
}

abstract class OpenCvPreprocessingStage {
  Future<PreprocessedPhotoFrame> preprocess(PhotoFrame frame);
}

abstract class LiteRtInferenceStage {
  Future<InferenceResult> infer(PreprocessedPhotoFrame frame);
}

class MockCameraCaptureStage implements CameraCaptureStage {
  const MockCameraCaptureStage();

  @override
  Future<PhotoFrame> capture() async {
    return PhotoFrame(
      bytes: Uint8List.fromList(List<int>.filled(128, 42)),
      width: 1920,
      height: 1080,
      capturedAtEpochMs: DateTime.now().millisecondsSinceEpoch,
    );
  }
}

class MockOpenCvPreprocessingStage implements OpenCvPreprocessingStage {
  const MockOpenCvPreprocessingStage();

  @override
  Future<PreprocessedPhotoFrame> preprocess(PhotoFrame frame) async {
    return PreprocessedPhotoFrame(
      bytes: frame.bytes,
      width: frame.width,
      height: frame.height,
      operations: const <String>[
        'board_boundary_detection',
        'perspective_correction',
        'histogram_equalization',
      ],
    );
  }
}

class MockLiteRtInferenceStage implements LiteRtInferenceStage {
  const MockLiteRtInferenceStage();

  @override
  Future<InferenceResult> infer(PreprocessedPhotoFrame frame) async {
    return const InferenceResult(
      modelName: 'mock_litert_carcassonne_v1',
      inferenceMs: 220,
      items: <DetectedBoardItem>[
        DetectedBoardItem(
          id: 'tile-001',
          label: 'city_tile',
          ownerPlayer: 1,
          confidence: 0.93,
        ),
        DetectedBoardItem(
          id: 'meeple-002',
          label: 'meeple',
          ownerPlayer: 2,
          confidence: 0.78,
        ),
        DetectedBoardItem(
          id: 'tile-003',
          label: 'road_tile',
          ownerPlayer: 1,
          confidence: 0.65,
        ),
      ],
    );
  }
}
