import 'dart:io';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../config/face_ar_config.dart';
import '../models/detected_face.dart';
import 'face_detector_service.dart';

/// Google ML Kit implementation of [FaceDetectorService].
class MlKitFaceDetectorService implements FaceDetectorService {
  MlKitFaceDetectorService({required this.config});

  final FaceArConfig config;
  FaceDetector? _detector;

  @override
  Future<void> initialize() async {
    _detector ??= FaceDetector(
      options: FaceDetectorOptions(
        enableLandmarks: config.enableLandmarks,
        enableContours: config.enableContours,
        enableClassification: config.enableClassification,
        enableTracking: config.enableTracking,
        minFaceSize: config.minFaceSize,
        performanceMode: config.performanceMode == FaceDetectionPerformance.fast
            ? FaceDetectorMode.fast
            : FaceDetectorMode.accurate,
      ),
    );
  }

  @override
  Future<List<DetectedFace>> detectFromCameraImage(
    CameraImage image,
    int sensorOrientation,
    CameraLensDirection lensDirection,
  ) async {
    final detector = _detector;
    if (detector == null) {
      throw StateError('MlKitFaceDetectorService must be initialized first.');
    }

    final inputImage = _toInputImage(image, sensorOrientation);
    if (inputImage == null) return const [];

    final faces = await detector.processImage(inputImage);
    return faces.map(_mapFace).toList(growable: false);
  }

  InputImage? _toInputImage(CameraImage image, int sensorOrientation) {
    final rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null ||
        (Platform.isAndroid && format != InputImageFormat.nv21) ||
        (Platform.isIOS && format != InputImageFormat.bgra8888)) {
      // Fallback: concatenate planes for YUV420/NV21 or BGRA8888.
      if (image.planes.isEmpty) return null;
    }

    final Uint8List bytes;
    if (image.planes.length == 1) {
      bytes = image.planes.first.bytes;
    } else {
      final bytesBuilder = WriteBuffer();
      for (final plane in image.planes) {
        bytesBuilder.putUint8List(plane.bytes);
      }
      bytes = bytesBuilder.done().buffer.asUint8List();
    }

    final resolvedFormat = format ??
        (Platform.isIOS ? InputImageFormat.bgra8888 : InputImageFormat.nv21);

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: resolvedFormat,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  DetectedFace _mapFace(Face face) {
    final landmarks = <ArFaceLandmarkType, FacePoint>{};
    for (final entry in face.landmarks.entries) {
      final landmark = entry.value;
      final mappedType = _mapLandmarkType(entry.key);
      if (landmark != null && mappedType != null) {
        landmarks[mappedType] = FacePoint(
          landmark.position.x.toDouble(),
          landmark.position.y.toDouble(),
        );
      }
    }

    final contours = <ArFaceContourType, List<FacePoint>>{};
    for (final entry in face.contours.entries) {
      final contour = entry.value;
      final mappedType = _mapContourType(entry.key);
      if (contour != null && mappedType != null) {
        contours[mappedType] = contour.points
            .map((p) => FacePoint(p.x.toDouble(), p.y.toDouble()))
            .toList(growable: false);
      }
    }

    return DetectedFace(
      boundingBox: face.boundingBox,
      trackingId: face.trackingId,
      landmarks: landmarks,
      contours: contours,
      headEulerAngleX: face.headEulerAngleX,
      headEulerAngleY: face.headEulerAngleY,
      headEulerAngleZ: face.headEulerAngleZ,
      smilingProbability: face.smilingProbability,
      leftEyeOpenProbability: face.leftEyeOpenProbability,
      rightEyeOpenProbability: face.rightEyeOpenProbability,
    );
  }

  ArFaceLandmarkType? _mapLandmarkType(FaceLandmarkType type) {
    return switch (type) {
      FaceLandmarkType.leftEye => ArFaceLandmarkType.leftEye,
      FaceLandmarkType.rightEye => ArFaceLandmarkType.rightEye,
      FaceLandmarkType.noseBase => ArFaceLandmarkType.noseBase,
      FaceLandmarkType.leftCheek => ArFaceLandmarkType.leftCheek,
      FaceLandmarkType.rightCheek => ArFaceLandmarkType.rightCheek,
      FaceLandmarkType.leftMouth => ArFaceLandmarkType.leftMouth,
      FaceLandmarkType.rightMouth => ArFaceLandmarkType.rightMouth,
      FaceLandmarkType.bottomMouth => ArFaceLandmarkType.bottomMouth,
      FaceLandmarkType.leftEar => ArFaceLandmarkType.leftEar,
      FaceLandmarkType.rightEar => ArFaceLandmarkType.rightEar,
    };
  }

  ArFaceContourType? _mapContourType(FaceContourType type) {
    return switch (type) {
      FaceContourType.face => ArFaceContourType.face,
      FaceContourType.leftEyebrowTop => ArFaceContourType.leftEyebrowTop,
      FaceContourType.leftEyebrowBottom => ArFaceContourType.leftEyebrowBottom,
      FaceContourType.rightEyebrowTop => ArFaceContourType.rightEyebrowTop,
      FaceContourType.rightEyebrowBottom =>
        ArFaceContourType.rightEyebrowBottom,
      FaceContourType.leftEye => ArFaceContourType.leftEye,
      FaceContourType.rightEye => ArFaceContourType.rightEye,
      FaceContourType.upperLipTop => ArFaceContourType.upperLipTop,
      FaceContourType.upperLipBottom => ArFaceContourType.upperLipBottom,
      FaceContourType.lowerLipTop => ArFaceContourType.lowerLipTop,
      FaceContourType.lowerLipBottom => ArFaceContourType.lowerLipBottom,
      FaceContourType.noseBridge => ArFaceContourType.noseBridge,
      FaceContourType.noseBottom => ArFaceContourType.noseBottom,
      _ => null,
    };
  }

  @override
  Future<void> dispose() async {
    await _detector?.close();
    _detector = null;
  }
}
