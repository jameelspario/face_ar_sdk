import 'package:camera/camera.dart';

/// Performance mode for facial landmark detection.
enum FaceDetectionPerformance {
  /// Prioritizes frame rate and low latency.
  fast,

  /// Prioritizes landmark and contour accuracy.
  accurate,
}

/// Immutable configuration for the Face AR SDK.
class FaceArConfig {
  const FaceArConfig({
    this.lensDirection = CameraLensDirection.front,
    this.resolutionPreset = ResolutionPreset.low,
    this.performanceMode = FaceDetectionPerformance.fast,
    this.enableLandmarks = true,
    this.enableContours = false,
    this.enableClassification = false,
    this.enableTracking = true,
    this.minFaceSize = 0.15,
    this.maxFps = 30,
    this.mirrorFrontCamera = true,
    this.showDebugOverlay = false,
  }) : assert(minFaceSize > 0.0 && minFaceSize <= 1.0),
       assert(maxFps > 0 && maxFps <= 120);

  /// Initial camera lens direction (front or back).
  final CameraLensDirection lensDirection;

  /// Camera stream resolution preset.
  final ResolutionPreset resolutionPreset;

  /// ML Kit face detection performance mode.
  final FaceDetectionPerformance performanceMode;

  /// Whether to detect facial landmarks (eyes, nose, mouth, ears, cheeks).
  final bool enableLandmarks;

  /// Whether to detect facial contours (face oval, eyebrows, lips, etc.).
  final bool enableContours;

  /// Whether to classify smiling and eye-open probabilities.
  final bool enableClassification;

  /// Whether to assign a persistent tracking ID to each detected face.
  final bool enableTracking;

  /// Minimum face size relative to image width (0.0 to 1.0).
  final double minFaceSize;

  /// Maximum frames per second to process through the face detector.
  final int maxFps;

  /// Whether to horizontally mirror overlays when using the front camera.
  final bool mirrorFrontCamera;

  /// Whether to render bounding boxes, landmarks, and FPS debug info.
  final bool showDebugOverlay;

  FaceArConfig copyWith({
    CameraLensDirection? lensDirection,
    ResolutionPreset? resolutionPreset,
    FaceDetectionPerformance? performanceMode,
    bool? enableLandmarks,
    bool? enableContours,
    bool? enableClassification,
    bool? enableTracking,
    double? minFaceSize,
    int? maxFps,
    bool? mirrorFrontCamera,
    bool? showDebugOverlay,
  }) {
    return FaceArConfig(
      lensDirection: lensDirection ?? this.lensDirection,
      resolutionPreset: resolutionPreset ?? this.resolutionPreset,
      performanceMode: performanceMode ?? this.performanceMode,
      enableLandmarks: enableLandmarks ?? this.enableLandmarks,
      enableContours: enableContours ?? this.enableContours,
      enableClassification: enableClassification ?? this.enableClassification,
      enableTracking: enableTracking ?? this.enableTracking,
      minFaceSize: minFaceSize ?? this.minFaceSize,
      maxFps: maxFps ?? this.maxFps,
      mirrorFrontCamera: mirrorFrontCamera ?? this.mirrorFrontCamera,
      showDebugOverlay: showDebugOverlay ?? this.showDebugOverlay,
    );
  }
}
