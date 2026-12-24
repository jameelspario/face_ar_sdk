import 'dart:ui';

/// Facial landmark types supported by the Face AR SDK.
enum ArFaceLandmarkType {
  leftEye,
  rightEye,
  noseBase,
  leftCheek,
  rightCheek,
  leftMouth,
  rightMouth,
  bottomMouth,
  leftEar,
  rightEar,
}

/// Facial contour types supported by the Face AR SDK.
enum ArFaceContourType {
  face,
  leftEyebrowTop,
  leftEyebrowBottom,
  rightEyebrowTop,
  rightEyebrowBottom,
  leftEye,
  rightEye,
  upperLipTop,
  upperLipBottom,
  lowerLipTop,
  lowerLipBottom,
  noseBridge,
  noseBottom,
}

/// A 2D point in image coordinates.
class FacePoint {
  const FacePoint(this.x, this.y);

  final double x;
  final double y;

  Offset toOffset() => Offset(x, y);
}

/// Pure Dart representation of a detected face, decoupled from ML Kit.
class DetectedFace {
  const DetectedFace({
    required this.boundingBox,
    this.trackingId,
    this.landmarks = const {},
    this.contours = const {},
    this.headEulerAngleX,
    this.headEulerAngleY,
    this.headEulerAngleZ,
    this.smilingProbability,
    this.leftEyeOpenProbability,
    this.rightEyeOpenProbability,
  });

  /// Face bounding box in image coordinates.
  final Rect boundingBox;

  /// Persistent tracking ID across frames when tracking is enabled.
  final int? trackingId;

  /// Detected facial landmarks keyed by [ArFaceLandmarkType].
  final Map<ArFaceLandmarkType, FacePoint> landmarks;

  /// Detected facial contours keyed by [ArFaceContourType].
  final Map<ArFaceContourType, List<FacePoint>> contours;

  /// Head pitch (up/down) in degrees.
  final double? headEulerAngleX;

  /// Head yaw (left/right) in degrees.
  final double? headEulerAngleY;

  /// Head roll (tilt) in degrees.
  final double? headEulerAngleZ;

  /// Probability that the person is smiling (0.0 to 1.0).
  final double? smilingProbability;

  /// Probability that the left eye is open (0.0 to 1.0).
  final double? leftEyeOpenProbability;

  /// Probability that the right eye is open (0.0 to 1.0).
  final double? rightEyeOpenProbability;
}
