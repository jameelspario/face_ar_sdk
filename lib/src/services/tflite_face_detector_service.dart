import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:face_detection_tflite/face_detection_tflite.dart' as tflite;
import 'package:image/image.dart' as img;

import '../models/detected_face.dart';
import 'face_detector_service.dart';

/// MediaPipe BlazeFace + LiteRT (TFLite) implementation of [FaceDetectorService].
///
/// Runs 100% offline/on-device without Google Play Services or ML Kit.
class TfliteFaceDetectorService implements FaceDetectorService {
  tflite.FaceDetector? _detector;

  @override
  Future<void> initialize() async {
    if (_detector != null) return;
    final detector = tflite.FaceDetector();
    await detector.initialize();
    _detector = detector;
  }

  @override
  Future<List<DetectedFace>> detectFromCameraImage(
    CameraImage image,
    int sensorOrientation,
    CameraLensDirection lensDirection,
  ) async {
    final detector = _detector;
    if (detector == null) {
      throw StateError('TfliteFaceDetectorService must be initialized first.');
    }

    final jpgBytes = _cameraImageToJpg(image);
    if (jpgBytes == null) return const [];

    final detections = await detector.detectFaces(jpgBytes);
    final fallbackSize = Size(image.width.toDouble(), image.height.toDouble());
    return detections
        .map((d) => _mapDetection(d, fallbackSize))
        .toList(growable: false);
  }

  Uint8List? _cameraImageToJpg(CameraImage image) {
    if (image.planes.isEmpty) return null;
    final width = image.width;
    final height = image.height;

    final rgb = img.Image(width: width, height: height);

    if (Platform.isIOS && image.planes.length == 1) {
      // BGRA8888
      final bytes = image.planes[0].bytes;
      final stride = image.planes[0].bytesPerRow;
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          final idx = y * stride + x * 4;
          rgb.setPixelRgba(x, y, bytes[idx + 2], bytes[idx + 1], bytes[idx], 255);
        }
      }
    } else {
      // NV21 / YUV420: sample Y plane as fast grayscale-RGB for BlazeFace
      final yBytes = image.planes[0].bytes;
      final yStride = image.planes[0].bytesPerRow;
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          final lum = yBytes[y * yStride + x];
          rgb.setPixelRgb(x, y, lum, lum, lum);
        }
      }
    }

    return Uint8List.fromList(img.encodeJpg(rgb, quality: 70));
  }

  DetectedFace _mapDetection(tflite.Detection det, Size fallbackSize) {
    final box = det.bbox;
    final imgSize = det.imageSize ?? fallbackSize;
    final rect = Rect.fromLTRB(
      box.xmin * imgSize.width,
      box.ymin * imgSize.height,
      box.xmax * imgSize.width,
      box.ymax * imgSize.height,
    );

    final landmarks = <ArFaceLandmarkType, FacePoint>{};
    final lm = det.landmarks;

    if (lm.containsKey(tflite.FaceIndex.leftEye)) {
      final p = lm[tflite.FaceIndex.leftEye]!;
      landmarks[ArFaceLandmarkType.leftEye] = FacePoint(p.dx, p.dy);
    }
    if (lm.containsKey(tflite.FaceIndex.rightEye)) {
      final p = lm[tflite.FaceIndex.rightEye]!;
      landmarks[ArFaceLandmarkType.rightEye] = FacePoint(p.dx, p.dy);
    }
    if (lm.containsKey(tflite.FaceIndex.noseTip)) {
      final p = lm[tflite.FaceIndex.noseTip]!;
      landmarks[ArFaceLandmarkType.noseBase] = FacePoint(p.dx, p.dy);
    }
    if (lm.containsKey(tflite.FaceIndex.mouth)) {
      final p = lm[tflite.FaceIndex.mouth]!;
      landmarks[ArFaceLandmarkType.bottomMouth] = FacePoint(p.dx, p.dy);
      landmarks[ArFaceLandmarkType.leftMouth] =
          FacePoint(p.dx - rect.width * 0.18, p.dy - rect.height * 0.03);
      landmarks[ArFaceLandmarkType.rightMouth] =
          FacePoint(p.dx + rect.width * 0.18, p.dy - rect.height * 0.03);
    }

    return DetectedFace(
      boundingBox: rect,
      landmarks: landmarks,
    );
  }

  @override
  Future<void> dispose() async {
    _detector?.dispose();
    _detector = null;
  }
}
