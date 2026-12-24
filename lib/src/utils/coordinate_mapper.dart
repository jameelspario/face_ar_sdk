import 'dart:ui';

import 'package:camera/camera.dart';

import '../models/detected_face.dart';

/// Translates facial coordinates from raw camera image space to widget canvas space.
class CoordinateMapper {
  const CoordinateMapper({
    required this.imageSize,
    required this.canvasSize,
    required this.sensorOrientation,
    required this.lensDirection,
    this.mirrorFrontCamera = true,
  });

  final Size imageSize;
  final Size canvasSize;
  final int sensorOrientation;
  final CameraLensDirection lensDirection;
  final bool mirrorFrontCamera;

  bool get _isRotated => sensorOrientation == 90 || sensorOrientation == 270;

  bool get _shouldMirror =>
      mirrorFrontCamera && lensDirection == CameraLensDirection.front;

  /// Effective image width after accounting for sensor rotation.
  double get effectiveImageWidth =>
      _isRotated ? imageSize.height : imageSize.width;

  /// Effective image height after accounting for sensor rotation.
  double get effectiveImageHeight =>
      _isRotated ? imageSize.width : imageSize.height;

  /// Maps an image-space [x], [y] point to canvas coordinates.
  Offset mapPoint(double x, double y) {
    if (effectiveImageWidth <= 0 || effectiveImageHeight <= 0) {
      return Offset.zero;
    }

    final scaleX = canvasSize.width / effectiveImageWidth;
    final scaleY = canvasSize.height / effectiveImageHeight;

    final mappedX = _shouldMirror
        ? canvasSize.width - (x * scaleX)
        : x * scaleX;
    final mappedY = y * scaleY;

    return Offset(mappedX, mappedY);
  }

  /// Maps a [FacePoint] to canvas coordinates.
  Offset mapFacePoint(FacePoint point) => mapPoint(point.x, point.y);

  /// Maps an image-space [Rect] to canvas coordinates.
  Rect mapRect(Rect rect) {
    final topLeft = mapPoint(rect.left, rect.top);
    final bottomRight = mapPoint(rect.right, rect.bottom);

    return Rect.fromLTRB(
      topLeft.dx < bottomRight.dx ? topLeft.dx : bottomRight.dx,
      topLeft.dy < bottomRight.dy ? topLeft.dy : bottomRight.dy,
      topLeft.dx > bottomRight.dx ? topLeft.dx : bottomRight.dx,
      topLeft.dy > bottomRight.dy ? topLeft.dy : bottomRight.dy,
    );
  }

  /// Uniform scale factor from image space to canvas space.
  double get averageScale {
    if (effectiveImageWidth <= 0 || effectiveImageHeight <= 0) return 1.0;
    final scaleX = canvasSize.width / effectiveImageWidth;
    final scaleY = canvasSize.height / effectiveImageHeight;
    return (scaleX + scaleY) / 2.0;
  }
}
