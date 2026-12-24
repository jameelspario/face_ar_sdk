import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';

import 'camera_service.dart';

/// Default [CameraService] backed by the Flutter `camera` plugin.
class FlutterCameraService implements CameraService {
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  CameraLensDirection _lensDirection = CameraLensDirection.front;

  @override
  bool get isInitialized => _controller?.value.isInitialized ?? false;

  @override
  CameraLensDirection get lensDirection => _lensDirection;

  @override
  int get sensorOrientation =>
      _controller?.description.sensorOrientation ?? 270;

  @override
  double get aspectRatio {
    final value = _controller?.value;
    if (value == null || !value.isInitialized) return 3 / 4;
    // CameraController.value.aspectRatio is landscape (width / height).
    return 1 / value.aspectRatio;
  }

  @override
  Future<void> initialize({
    required CameraLensDirection lensDirection,
    required ResolutionPreset preset,
  }) async {
    _cameras = await availableCameras();
    if (_cameras.isEmpty) {
      throw StateError('No cameras available on this device.');
    }

    _lensDirection = lensDirection;
    final selected = _cameras.firstWhere(
      (c) => c.lensDirection == lensDirection,
      orElse: () => _cameras.first,
    );
    _lensDirection = selected.lensDirection;

    await _controller?.dispose();
    final controller = CameraController(
      selected,
      preset,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21,
    );
    await controller.initialize();
    _controller = controller;
  }

  @override
  Future<void> startImageStream(CameraFrameCallback onFrame) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isStreamingImages) return;
    await controller.startImageStream(onFrame);
  }

  @override
  Future<void> stopImageStream() async {
    final controller = _controller;
    if (controller == null || !controller.value.isStreamingImages) return;
    await controller.stopImageStream();
  }

  @override
  Future<void> switchCamera(ResolutionPreset preset) async {
    final nextDirection = _lensDirection == CameraLensDirection.front
        ? CameraLensDirection.back
        : CameraLensDirection.front;
    await stopImageStream();
    await initialize(lensDirection: nextDirection, preset: preset);
  }

  @override
  Widget buildPreview() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }
    return CameraPreview(controller);
  }

  @override
  Future<void> dispose() async {
    await stopImageStream();
    await _controller?.dispose();
    _controller = null;
  }
}
