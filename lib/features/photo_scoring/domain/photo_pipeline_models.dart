import 'dart:typed_data';

class PhotoFrame {
  const PhotoFrame({
    required this.bytes,
    required this.width,
    required this.height,
    required this.capturedAtEpochMs,
  });

  final Uint8List bytes;
  final int width;
  final int height;
  final int capturedAtEpochMs;
}

class PreprocessedPhotoFrame {
  const PreprocessedPhotoFrame({
    required this.bytes,
    required this.width,
    required this.height,
    required this.operations,
  });

  final Uint8List bytes;
  final int width;
  final int height;
  final List<String> operations;
}

class DetectedBoardItem {
  const DetectedBoardItem({
    required this.id,
    required this.label,
    required this.ownerPlayer,
    required this.confidence,
  });

  final String id;
  final String label;
  final int ownerPlayer;
  final double confidence;

  DetectedBoardItem copyWith({
    String? id,
    String? label,
    int? ownerPlayer,
    double? confidence,
  }) {
    return DetectedBoardItem(
      id: id ?? this.id,
      label: label ?? this.label,
      ownerPlayer: ownerPlayer ?? this.ownerPlayer,
      confidence: confidence ?? this.confidence,
    );
  }
}

class InferenceResult {
  const InferenceResult({
    required this.items,
    required this.modelName,
    required this.inferenceMs,
  });

  final List<DetectedBoardItem> items;
  final String modelName;
  final int inferenceMs;
}
