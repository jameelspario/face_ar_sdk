import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';

/// Callback invoked for each incoming camera frame.
typedef CameraFrameCallback = void Function(CameraImage image);

/// Abstract interface for camera lifecycle and frame streaming.
///
/// Enables mocking camera hardware in widget and ViewModel tests.
abstract class CameraService {
  /// Whether the camera is initialized and ready.
  bool get isInitialized;

  /// Current camera lens direction.
  CameraLensDirection get lensDirection;

  /// Sensor orientation in degrees (0, 90, 180, 270).
  int get sensorOrientation;

  /// Aspect ratio of the camera preview (width / height in portrait).
  double get aspectRatio;

  /// Initializes the camera with the given [lensDirection] and [preset].
  Future<void> initialize({
    required CameraLensDirection lensDirection,
    required ResolutionPreset preset,
  });

  /// Starts streaming [CameraImage] frames to [onFrame].
  Future<void> startImageStream(CameraFrameCallback onFrame);

  /// Stops the active image stream.
  Future<void> stopImageStream();

  /// Switches between front and back cameras.
  Future<void> switchCamera(ResolutionPreset preset);

  /// Builds the camera preview widget.
  Widget buildPreview();

  /// Releases camera resources.
  Future<void> dispose();
}
