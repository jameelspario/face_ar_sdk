import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:face_ar_sdk/face_ar_sdk.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CoordinateMapper', () {
    test('swaps image dimensions when sensorOrientation is 90 or 270', () {
      const mapper = CoordinateMapper(
        imageSize: Size(1280, 720),
        canvasSize: Size(360, 640),
        sensorOrientation: 270,
        lensDirection: CameraLensDirection.front,
      );

      expect(mapper.effectiveImageWidth, 720);
      expect(mapper.effectiveImageHeight, 1280);
    });

    test('mirrors X coordinate for front camera when mirrorFrontCamera is true', () {
      const mapper = CoordinateMapper(
        imageSize: Size(100, 200),
        canvasSize: Size(100, 200),
        sensorOrientation: 0,
        lensDirection: CameraLensDirection.front,
        mirrorFrontCamera: true,
      );

      final mapped = mapper.mapPoint(20, 50);
      expect(mapped.dx, 80);
      expect(mapped.dy, 50);
    });

    test('does not mirror X coordinate for back camera', () {
      const mapper = CoordinateMapper(
        imageSize: Size(100, 200),
        canvasSize: Size(200, 400),
        sensorOrientation: 0,
        lensDirection: CameraLensDirection.back,
        mirrorFrontCamera: true,
      );

      final mapped = mapper.mapPoint(20, 50);
      expect(mapped.dx, 40);
      expect(mapped.dy, 100);
    });
  });
}
