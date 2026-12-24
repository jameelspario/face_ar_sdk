import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/ar_filter.dart';
import '../models/detected_face.dart';
import '../utils/coordinate_mapper.dart';

/// Renders AR filters, Banuba-style beauty effects, network PNG/SVG props, and debug overlays.
class ArFilterPainter extends CustomPainter {
  const ArFilterPainter({
    required this.faces,
    required this.filter,
    required this.mapper,
    this.showDebugOverlay = false,
    this.networkImage,
    this.networkSvg,
  });

  final List<DetectedFace> faces;
  final ArFilter filter;
  final CoordinateMapper mapper;
  final bool showDebugOverlay;
  final ui.Image? networkImage;
  final PictureInfo? networkSvg;

  @override
  void paint(Canvas canvas, Size size) {
    for (final face in faces) {
      if (showDebugOverlay) {
        _paintDebugOverlay(canvas, face);
      }

      switch (filter.type) {
        case ArFilterType.none:
          break;
        case ArFilterType.skinSmooth:
          _paintSkinSmooth(canvas, face);
        case ArFilterType.eyeBagRemoval:
          _paintEyeBagRemoval(canvas, face);
        case ArFilterType.acneRemoval:
          _paintAcneRemoval(canvas, face);
        case ArFilterType.lipTint:
          _paintLipTint(canvas, face);
        case ArFilterType.eyeBrighten:
          _paintEyeBrighten(canvas, face);
        case ArFilterType.blush:
          _paintBlush(canvas, face);
        case ArFilterType.makeup:
          _paintMakeup(canvas, face);
        case ArFilterType.faceReshape:
          _paintFaceReshape(canvas, face);
        case ArFilterType.coloredContacts:
          _paintColoredContacts(canvas, face);
        case ArFilterType.hairColor:
          _paintHairColor(canvas, face);
        case ArFilterType.sunglasses:
          _paintSunglasses(canvas, face);
        case ArFilterType.virtualGlasses:
          _paintVirtualGlasses(canvas, face);
        case ArFilterType.catEars:
          _paintCatEars(canvas, face);
        case ArFilterType.crown:
          _paintCrown(canvas, face);
        case ArFilterType.mustache:
          _paintMustache(canvas, face);
        case ArFilterType.backgroundReplace:
          _paintBackgroundReplace(canvas, size, face);
        case ArFilterType.neonMesh:
          _paintNeonMesh(canvas, face);
        case ArFilterType.networkAsset:
        case ArFilterType.asset:
          _paintNetworkAsset(canvas, face);
        case ArFilterType.custom:
          filter.customPainter?.call(canvas, size, face, mapper);
      }
    }
  }

  void _paintDebugOverlay(Canvas canvas, DetectedFace face) {
    final boxPaint = Paint()
      ..color = Colors.greenAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRect(mapper.mapRect(face.boundingBox), boxPaint);

    final landmarkPaint = Paint()
      ..color = Colors.amberAccent
      ..style = PaintingStyle.fill;
    for (final point in face.landmarks.values) {
      canvas.drawCircle(mapper.mapFacePoint(point), 4.0, landmarkPaint);
    }
  }

  void _paintSunglasses(Canvas canvas, DetectedFace face) {
    final leftEye = face.landmarks[ArFaceLandmarkType.leftEye];
    final rightEye = face.landmarks[ArFaceLandmarkType.rightEye];
    if (leftEye == null || rightEye == null) return;

    final pLeft = mapper.mapFacePoint(leftEye);
    final pRight = mapper.mapFacePoint(rightEye);
    final eyeCenter = Offset((pLeft.dx + pRight.dx) / 2, (pLeft.dy + pRight.dy) / 2);
    final eyeDist = (pRight - pLeft).distance;
    final angle = math.atan2(pRight.dy - pLeft.dy, pRight.dx - pLeft.dx);

    canvas.save();
    canvas.translate(eyeCenter.dx, eyeCenter.dy);
    canvas.rotate(angle);

    final lensWidth = eyeDist * 0.62 * filter.scale;
    final lensHeight = lensWidth * 0.62;
    final halfGap = eyeDist * 0.5;

    final lensPaint = Paint()
      ..color = filter.primaryColor.withValues(alpha: 0.88)
      ..style = PaintingStyle.fill;
    final framePaint = Paint()
      ..color = filter.secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.5, eyeDist * 0.045);

    final leftRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(-halfGap, 0), width: lensWidth, height: lensHeight),
      Radius.circular(lensHeight * 0.28),
    );
    final rightRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(halfGap, 0), width: lensWidth, height: lensHeight),
      Radius.circular(lensHeight * 0.28),
    );

    canvas.drawRRect(leftRect, lensPaint);
    canvas.drawRRect(rightRect, lensPaint);
    canvas.drawRRect(leftRect, framePaint);
    canvas.drawRRect(rightRect, framePaint);

    // Bridge
    canvas.drawLine(
      Offset(-halfGap + lensWidth / 2, -lensHeight * 0.1),
      Offset(halfGap - lensWidth / 2, -lensHeight * 0.1),
      framePaint,
    );

    canvas.restore();
  }

  void _paintCatEars(Canvas canvas, DetectedFace face) {
    final rect = mapper.mapRect(face.boundingBox);
    final earWidth = rect.width * 0.28 * filter.scale;
    final earHeight = rect.height * 0.26 * filter.scale;
    final rollRad = (face.headEulerAngleZ ?? 0) * math.pi / 180;

    canvas.save();
    canvas.translate(rect.center.dx, rect.top);
    canvas.rotate(-rollRad);

    final outerPaint = Paint()
      ..color = filter.primaryColor
      ..style = PaintingStyle.fill;
    final innerPaint = Paint()
      ..color = filter.secondaryColor
      ..style = PaintingStyle.fill;

    for (final side in [-1.0, 1.0]) {
      final baseCenterX = side * rect.width * 0.28;
      final outerPath = Path()
        ..moveTo(baseCenterX - earWidth * 0.5, 0)
        ..lineTo(baseCenterX + side * earWidth * 0.12, -earHeight)
        ..lineTo(baseCenterX + earWidth * 0.5, 0)
        ..close();

      final innerPath = Path()
        ..moveTo(baseCenterX - earWidth * 0.28, -earHeight * 0.1)
        ..lineTo(baseCenterX + side * earWidth * 0.08, -earHeight * 0.72)
        ..lineTo(baseCenterX + earWidth * 0.28, -earHeight * 0.1)
        ..close();

      canvas.drawPath(outerPath, outerPaint);
      canvas.drawPath(innerPath, innerPaint);
    }

    canvas.restore();
  }

  void _paintCrown(Canvas canvas, DetectedFace face) {
    final rect = mapper.mapRect(face.boundingBox);
    final crownWidth = rect.width * 0.65 * filter.scale;
    final crownHeight = rect.height * 0.24 * filter.scale;
    final rollRad = (face.headEulerAngleZ ?? 0) * math.pi / 180;

    canvas.save();
    canvas.translate(rect.center.dx, rect.top - crownHeight * 0.1);
    canvas.rotate(-rollRad);

    final crownPaint = Paint()
      ..color = filter.primaryColor
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = const Color(0xFFFFA000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final halfW = crownWidth / 2;
    final path = Path()
      ..moveTo(-halfW, 0)
      ..lineTo(-halfW * 0.9, -crownHeight * 0.75)
      ..lineTo(-halfW * 0.45, -crownHeight * 0.35)
      ..lineTo(0, -crownHeight)
      ..lineTo(halfW * 0.45, -crownHeight * 0.35)
      ..lineTo(halfW * 0.9, -crownHeight * 0.75)
      ..lineTo(halfW, 0)
      ..close();

    canvas.drawPath(path, crownPaint);
    canvas.drawPath(path, borderPaint);

    // Jewels
    final jewelPaint = Paint()..color = filter.secondaryColor;
    canvas.drawCircle(Offset(0, -crownHeight * 0.35), crownWidth * 0.045, jewelPaint);
    canvas.drawCircle(Offset(-halfW * 0.48, -crownHeight * 0.22), crownWidth * 0.032, jewelPaint);
    canvas.drawCircle(Offset(halfW * 0.48, -crownHeight * 0.22), crownWidth * 0.032, jewelPaint);

    canvas.restore();
  }

  void _paintMustache(Canvas canvas, DetectedFace face) {
    final nose = face.landmarks[ArFaceLandmarkType.noseBase];
    final leftMouth = face.landmarks[ArFaceLandmarkType.leftMouth];
    final rightMouth = face.landmarks[ArFaceLandmarkType.rightMouth];
    if (nose == null || leftMouth == null || rightMouth == null) return;

    final pNose = mapper.mapFacePoint(nose);
    final pLeftM = mapper.mapFacePoint(leftMouth);
    final pRightM = mapper.mapFacePoint(rightMouth);

    final mouthCenter = Offset((pLeftM.dx + pRightM.dx) / 2, (pLeftM.dy + pRightM.dy) / 2);
    final anchor = Offset(pNose.dx, (pNose.dy + mouthCenter.dy) / 2);
    final width = (pRightM - pLeftM).distance * 1.15 * filter.scale;
    final height = width * 0.26;
    final angle = math.atan2(pRightM.dy - pLeftM.dy, pRightM.dx - pLeftM.dx);

    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.rotate(angle);

    final paint = Paint()
      ..color = filter.primaryColor
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, -height * 0.2)
      ..cubicTo(-width * 0.25, -height, -width * 0.5, -height * 0.1, -width * 0.55, height * 0.3)
      ..cubicTo(-width * 0.3, height * 0.65, -width * 0.1, height * 0.2, 0, height * 0.1)
      ..cubicTo(width * 0.1, height * 0.2, width * 0.3, height * 0.65, width * 0.55, height * 0.3)
      ..cubicTo(width * 0.5, -height * 0.1, width * 0.25, -height, 0, -height * 0.2)
      ..close();

    canvas.drawPath(path, paint);
    canvas.restore();
  }

  void _paintBlush(Canvas canvas, DetectedFace face) {
    final leftCheek = face.landmarks[ArFaceLandmarkType.leftCheek];
    final rightCheek = face.landmarks[ArFaceLandmarkType.rightCheek];
    if (leftCheek == null || rightCheek == null) return;

    final rect = mapper.mapRect(face.boundingBox);
    final radius = rect.width * 0.11 * filter.scale;

    for (final cheek in [leftCheek, rightCheek]) {
      final center = mapper.mapFacePoint(cheek);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            filter.primaryColor.withValues(alpha: 0.55),
            filter.primaryColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }
  }

  void _paintNeonMesh(Canvas canvas, DetectedFace face) {
    final contourPaint = Paint()
      ..color = filter.primaryColor.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    for (final entry in face.contours.entries) {
      final points = entry.value;
      if (points.length < 2) continue;

      final path = Path();
      final first = mapper.mapFacePoint(points.first);
      path.moveTo(first.dx, first.dy);
      for (var i = 1; i < points.length; i++) {
        final pt = mapper.mapFacePoint(points[i]);
        path.lineTo(pt.dx, pt.dy);
      }
      if (entry.key == ArFaceContourType.face ||
          entry.key == ArFaceContourType.leftEye ||
          entry.key == ArFaceContourType.rightEye) {
        path.close();
      }
      canvas.drawPath(path, contourPaint);
    }
  }

  void _paintSkinSmooth(Canvas canvas, DetectedFace face) {
    final rect = mapper.mapRect(face.boundingBox);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          filter.primaryColor.withValues(alpha: filter.opacity),
          filter.primaryColor.withValues(alpha: 0.0),
        ],
      ).createShader(rect)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawOval(rect, paint);
  }

  void _paintLipTint(Canvas canvas, DetectedFace face) {
    final upperTop = face.contours[ArFaceContourType.upperLipTop];
    final upperBottom = face.contours[ArFaceContourType.upperLipBottom];
    final lowerTop = face.contours[ArFaceContourType.lowerLipTop];
    final lowerBottom = face.contours[ArFaceContourType.lowerLipBottom];

    final paint = Paint()
      ..color = filter.primaryColor.withValues(alpha: filter.opacity)
      ..style = PaintingStyle.fill;

    if (upperTop != null &&
        upperBottom != null &&
        lowerTop != null &&
        lowerBottom != null &&
        upperTop.isNotEmpty &&
        lowerTop.isNotEmpty) {
      canvas.drawPath(_closedBandPath(upperTop, upperBottom), paint);
      canvas.drawPath(_closedBandPath(lowerTop, lowerBottom), paint);
      return;
    }

    final leftMouth = face.landmarks[ArFaceLandmarkType.leftMouth];
    final rightMouth = face.landmarks[ArFaceLandmarkType.rightMouth];
    final bottomMouth = face.landmarks[ArFaceLandmarkType.bottomMouth];
    if (leftMouth == null || rightMouth == null || bottomMouth == null) return;

    final pLeft = mapper.mapFacePoint(leftMouth);
    final pRight = mapper.mapFacePoint(rightMouth);
    final pBottom = mapper.mapFacePoint(bottomMouth);
    final mouthWidth = (pRight - pLeft).distance;
    final centerX = (pLeft.dx + pRight.dx) / 2;
    final centerY = (pLeft.dy + pRight.dy) / 2;
    final lipHeight = math.max(mouthWidth * 0.24, (pBottom.dy - centerY).abs());

    // Draw cupid's bow upper lip + fuller lower lip
    final lipPath = Path()
      ..moveTo(pLeft.dx, pLeft.dy)
      ..quadraticBezierTo(
        centerX - mouthWidth * 0.16,
        centerY - lipHeight * 0.75,
        centerX,
        centerY - lipHeight * 0.45,
      )
      ..quadraticBezierTo(
        centerX + mouthWidth * 0.16,
        centerY - lipHeight * 0.75,
        pRight.dx,
        pRight.dy,
      )
      ..quadraticBezierTo(
        centerX + mouthWidth * 0.22,
        centerY + lipHeight * 0.95,
        centerX,
        centerY + lipHeight * 1.05,
      )
      ..quadraticBezierTo(
        centerX - mouthWidth * 0.22,
        centerY + lipHeight * 0.95,
        pLeft.dx,
        pLeft.dy,
      )
      ..close();

    canvas.drawPath(lipPath, paint);
  }

  Path _closedBandPath(List<FacePoint> top, List<FacePoint> bottom) {
    final path = Path();
    final first = mapper.mapFacePoint(top.first);
    path.moveTo(first.dx, first.dy);
    for (var i = 1; i < top.length; i++) {
      final p = mapper.mapFacePoint(top[i]);
      path.lineTo(p.dx, p.dy);
    }
    for (var i = bottom.length - 1; i >= 0; i--) {
      final p = mapper.mapFacePoint(bottom[i]);
      path.lineTo(p.dx, p.dy);
    }
    path.close();
    return path;
  }

  void _paintEyeBrighten(Canvas canvas, DetectedFace face) {
    final leftEye = face.landmarks[ArFaceLandmarkType.leftEye];
    final rightEye = face.landmarks[ArFaceLandmarkType.rightEye];
    if (leftEye == null || rightEye == null) return;

    final pLeft = mapper.mapFacePoint(leftEye);
    final pRight = mapper.mapFacePoint(rightEye);
    final radius = (pRight - pLeft).distance * 0.16;

    for (final center in [pLeft, pRight]) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            filter.primaryColor.withValues(alpha: filter.opacity),
            filter.primaryColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }
  }

  void _paintNetworkAsset(Canvas canvas, DetectedFace face) {
    final img = networkImage;
    final svg = networkSvg;
    if (img == null && svg == null) return;

    final rect = mapper.mapRect(face.boundingBox);
    final rollRad = (face.headEulerAngleZ ?? 0) * math.pi / 180;

    late final Offset anchor;
    late final double targetWidth;

    switch (filter.anchor) {
      case ArAnchorType.eyes:
        final leftEye = face.landmarks[ArFaceLandmarkType.leftEye];
        final rightEye = face.landmarks[ArFaceLandmarkType.rightEye];
        if (leftEye != null && rightEye != null) {
          final pL = mapper.mapFacePoint(leftEye);
          final pR = mapper.mapFacePoint(rightEye);
          anchor = Offset((pL.dx + pR.dx) / 2, (pL.dy + pR.dy) / 2);
          targetWidth = (pR - pL).distance * 1.8 * filter.scale;
        } else {
          anchor = Offset(rect.center.dx, rect.top + rect.height * 0.38);
          targetWidth = rect.width * 0.75 * filter.scale;
        }
      case ArAnchorType.forehead:
        anchor = Offset(rect.center.dx, rect.top - rect.height * 0.08);
        targetWidth = rect.width * 0.65 * filter.scale;
      case ArAnchorType.nose:
        final nose = face.landmarks[ArFaceLandmarkType.noseBase];
        anchor = nose != null ? mapper.mapFacePoint(nose) : rect.center;
        targetWidth = rect.width * 0.35 * filter.scale;
      case ArAnchorType.mouth:
        final bottom = face.landmarks[ArFaceLandmarkType.bottomMouth];
        anchor = bottom != null
            ? mapper.mapFacePoint(bottom)
            : Offset(rect.center.dx, rect.top + rect.height * 0.75);
        targetWidth = rect.width * 0.45 * filter.scale;
      case ArAnchorType.cheeks:
      case ArAnchorType.fullFace:
        anchor = rect.center;
        targetWidth = rect.width * filter.scale;
    }

    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.rotate(-rollRad);

    if (img != null) {
      final aspect = img.height / img.width;
      final targetHeight = targetWidth * aspect;
      final dst = Rect.fromCenter(
        center: Offset.zero,
        width: targetWidth,
        height: targetHeight,
      );
      final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
      canvas.drawImageRect(img, src, dst, Paint()..filterQuality = FilterQuality.high);
    } else if (svg != null) {
      final svgSize = svg.size;
      final scale = targetWidth / svgSize.width;
      final targetHeight = svgSize.height * scale;
      canvas.translate(-targetWidth / 2, -targetHeight / 2);
      canvas.scale(scale, scale);
      canvas.drawPicture(svg.picture);
    }

    canvas.restore();
  }

  void _paintEyeBagRemoval(Canvas canvas, DetectedFace face) {
    final leftEye = face.landmarks[ArFaceLandmarkType.leftEye];
    final rightEye = face.landmarks[ArFaceLandmarkType.rightEye];
    if (leftEye == null || rightEye == null) return;

    final pLeft = mapper.mapFacePoint(leftEye);
    final pRight = mapper.mapFacePoint(rightEye);
    final eyeDist = (pRight - pLeft).distance;

    for (final eye in [pLeft, pRight]) {
      final center = Offset(eye.dx, eye.dy + eyeDist * 0.14);
      final rect = Rect.fromCenter(
        center: center,
        width: eyeDist * 0.34,
        height: eyeDist * 0.16,
      );
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            filter.primaryColor.withValues(alpha: filter.opacity),
            filter.primaryColor.withValues(alpha: 0.0),
          ],
        ).createShader(rect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawOval(rect, paint);
    }
  }

  void _paintAcneRemoval(Canvas canvas, DetectedFace face) {
    final rect = mapper.mapRect(face.boundingBox);
    final zones = [
      Offset(rect.center.dx, rect.top + rect.height * 0.25),
      Offset(rect.left + rect.width * 0.28, rect.top + rect.height * 0.58),
      Offset(rect.right - rect.width * 0.28, rect.top + rect.height * 0.58),
    ];
    for (final zone in zones) {
      final zoneRect = Rect.fromCircle(center: zone, radius: rect.width * 0.18);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            filter.primaryColor.withValues(alpha: filter.opacity),
            filter.primaryColor.withValues(alpha: 0.0),
          ],
        ).createShader(zoneRect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
      canvas.drawCircle(zone, rect.width * 0.18, paint);
    }
  }

  void _paintMakeup(Canvas canvas, DetectedFace face) {
    _paintSkinSmooth(canvas, face);
    _paintBlush(canvas, face);
    _paintLipTint(canvas, face);
  }

  void _paintFaceReshape(Canvas canvas, DetectedFace face) {
    final rect = mapper.mapRect(face.boundingBox);
    for (final side in [-1.0, 1.0]) {
      final center = Offset(
        rect.center.dx + side * rect.width * 0.44,
        rect.top + rect.height * 0.65,
      );
      final contourRect = Rect.fromCenter(
        center: center,
        width: rect.width * 0.22,
        height: rect.height * 0.42,
      );
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            filter.primaryColor.withValues(alpha: filter.opacity),
            filter.primaryColor.withValues(alpha: 0.0),
          ],
        ).createShader(contourRect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
      canvas.drawOval(contourRect, paint);
    }
  }

  void _paintColoredContacts(Canvas canvas, DetectedFace face) {
    final leftEye = face.landmarks[ArFaceLandmarkType.leftEye];
    final rightEye = face.landmarks[ArFaceLandmarkType.rightEye];
    if (leftEye == null || rightEye == null) return;

    final pLeft = mapper.mapFacePoint(leftEye);
    final pRight = mapper.mapFacePoint(rightEye);
    final irisRadius = (pRight - pLeft).distance * 0.11;

    for (final center in [pLeft, pRight]) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.black.withValues(alpha: 0.65),
            filter.primaryColor.withValues(alpha: filter.opacity),
            filter.primaryColor.withValues(alpha: 0.0),
          ],
          stops: const [0.22, 0.72, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: irisRadius));
      canvas.drawCircle(center, irisRadius, paint);
    }
  }

  void _paintHairColor(Canvas canvas, DetectedFace face) {
    final rect = mapper.mapRect(face.boundingBox);
    final hairRect = Rect.fromCenter(
      center: Offset(rect.center.dx, rect.top - rect.height * 0.02),
      width: rect.width * 1.18,
      height: rect.height * 0.55,
    );
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          filter.primaryColor.withValues(alpha: filter.opacity),
          filter.primaryColor.withValues(alpha: 0.0),
        ],
      ).createShader(hairRect)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawOval(hairRect, paint);
  }

  void _paintVirtualGlasses(Canvas canvas, DetectedFace face) {
    final leftEye = face.landmarks[ArFaceLandmarkType.leftEye];
    final rightEye = face.landmarks[ArFaceLandmarkType.rightEye];
    if (leftEye == null || rightEye == null) return;

    final pLeft = mapper.mapFacePoint(leftEye);
    final pRight = mapper.mapFacePoint(rightEye);
    final eyeCenter =
        Offset((pLeft.dx + pRight.dx) / 2, (pLeft.dy + pRight.dy) / 2);
    final eyeDist = (pRight - pLeft).distance;
    final angle = math.atan2(pRight.dy - pLeft.dy, pRight.dx - pLeft.dx);

    canvas.save();
    canvas.translate(eyeCenter.dx, eyeCenter.dy);
    canvas.rotate(angle);

    final lensWidth = eyeDist * 0.58 * filter.scale;
    final lensHeight = lensWidth * 0.68;
    final halfGap = eyeDist * 0.5;

    final glassTint = Paint()
      ..color = filter.secondaryColor.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;
    final framePaint = Paint()
      ..color = filter.primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.5, eyeDist * 0.04);

    final leftRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: Offset(-halfGap, 0), width: lensWidth, height: lensHeight),
      Radius.circular(lensHeight * 0.22),
    );
    final rightRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: Offset(halfGap, 0), width: lensWidth, height: lensHeight),
      Radius.circular(lensHeight * 0.22),
    );

    canvas.drawRRect(leftRect, glassTint);
    canvas.drawRRect(rightRect, glassTint);
    canvas.drawRRect(leftRect, framePaint);
    canvas.drawRRect(rightRect, framePaint);
    canvas.drawLine(
      Offset(-halfGap + lensWidth / 2, -lensHeight * 0.12),
      Offset(halfGap - lensWidth / 2, -lensHeight * 0.12),
      framePaint,
    );

    canvas.restore();
  }

  void _paintBackgroundReplace(Canvas canvas, Size size, DetectedFace face) {
    final rect = mapper.mapRect(face.boundingBox);
    final personOval = Rect.fromCenter(
      center: Offset(rect.center.dx, rect.center.dy + rect.height * 0.35),
      width: rect.width * 1.45,
      height: rect.height * 2.2,
    );

    final bgPath = Path()
      ..addRect(Offset.zero & size)
      ..addOval(personOval)
      ..fillType = PathFillType.evenOdd;

    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          filter.primaryColor.withValues(alpha: filter.opacity),
          filter.secondaryColor.withValues(alpha: filter.opacity),
        ],
      ).createShader(Offset.zero & size);

    canvas.drawPath(bgPath, bgPaint);
  }

  @override
  bool shouldRepaint(covariant ArFilterPainter oldDelegate) {
    return oldDelegate.faces != faces ||
        oldDelegate.filter != filter ||
        oldDelegate.showDebugOverlay != showDebugOverlay ||
        oldDelegate.networkImage != networkImage ||
        oldDelegate.networkSvg != networkSvg ||
        oldDelegate.mapper.canvasSize != mapper.canvasSize;
  }
}
