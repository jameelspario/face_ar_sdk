import 'dart:ui';

import 'package:camera/camera.dart';

import '../models/detected_face.dart';

/// Metadata describing the source camera frame for coordinate mapping.
class FaceDetectionFrameInfo {
  const FaceDetectionFrameInfo({
    required this.imageSize,
    required this.sensorOrientation,
    required this.lensDirection,
  });

  final Size imageSize;
  final int sensorOrientation;
  final CameraLensDirection lensDirection;
}

/// Abstract interface for face detection services.
///
/// Allows swapping ML Kit for MediaPipe, TFLite, or a mock in unit tests.
abstract class FaceDetectorService {
  /// Initializes underlying detector resources.
  Future<void> initialize();

  /// Detects faces in a [CameraImage] frame.
  Future<List<DetectedFace>> detectFromCameraImage(
    CameraImage image,
    int sensorOrientation,
    CameraLensDirection lensDirection,
  );

  /// Releases detector resources.
  Future<void> dispose();
}
