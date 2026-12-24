import 'package:camera/camera.dart';
import 'package:face_ar_sdk/face_ar_sdk.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCameraService implements CameraService {
  bool _initialized = false;
  CameraLensDirection _lens = CameraLensDirection.front;
  bool shouldThrowOnInit = false;

  @override
  double get aspectRatio => 3 / 4;

  @override
  Widget buildPreview() => const SizedBox.shrink();

  @override
  Future<void> dispose() async {
    _initialized = false;
  }

  @override
  Future<void> initialize({
    required CameraLensDirection lensDirection,
    required ResolutionPreset preset,
  }) async {
    if (shouldThrowOnInit) {
      throw StateError('Camera unavailable');
    }
    _lens = lensDirection;
    _initialized = true;
  }

  @override
  bool get isInitialized => _initialized;

  @override
  CameraLensDirection get lensDirection => _lens;

  @override
  int get sensorOrientation => 270;

  @override
  Future<void> startImageStream(CameraFrameCallback onFrame) async {}

  @override
  Future<void> stopImageStream() async {}

  @override
  Future<void> switchCamera(ResolutionPreset preset) async {
    _lens = _lens == CameraLensDirection.front
        ? CameraLensDirection.back
        : CameraLensDirection.front;
  }
}

class _FakeFaceDetectorService implements FaceDetectorService {
  bool initialized = false;

  @override
  Future<List<DetectedFace>> detectFromCameraImage(
    CameraImage image,
    int sensorOrientation,
    CameraLensDirection lensDirection,
  ) async {
    return const [];
  }

  @override
  Future<void> dispose() async {
    initialized = false;
  }

  @override
  Future<void> initialize() async {
    initialized = true;
  }
}

void main() {
  group('FaceArViewModel', () {
    test('initializes camera and detector and transitions to ready', () async {
      final camera = _FakeCameraService();
      final detector = _FakeFaceDetectorService();
      final vm = FaceArViewModel(
        cameraService: camera,
        faceDetectorService: detector,
      );

      expect(vm.status, FaceArStatus.initial);
      await vm.initialize();

      expect(vm.status, FaceArStatus.ready);
      expect(camera.isInitialized, isTrue);
      expect(detector.initialized, isTrue);
      vm.dispose();
    });

    test('transitions to error when camera initialization fails', () async {
      final camera = _FakeCameraService()..shouldThrowOnInit = true;
      final detector = _FakeFaceDetectorService();
      final vm = FaceArViewModel(
        cameraService: camera,
        faceDetectorService: detector,
      );

      await vm.initialize();

      expect(vm.status, FaceArStatus.error);
      expect(vm.errorMessage, contains('Camera unavailable'));
      vm.dispose();
    });

    test('selectFilter, toggleDebugOverlay, and switchCamera update state', () async {
      final camera = _FakeCameraService();
      final detector = _FakeFaceDetectorService();
      final vm = FaceArViewModel(
        cameraService: camera,
        faceDetectorService: detector,
      );

      await vm.initialize();

      final sunglasses = ArFilter.presets[1];
      vm.selectFilter(sunglasses);
      expect(vm.activeFilter, sunglasses);

      expect(vm.showDebugOverlay, isFalse);
      vm.toggleDebugOverlay();
      expect(vm.showDebugOverlay, isTrue);

      expect(vm.lensDirection, CameraLensDirection.front);
      await vm.switchCamera();
      expect(vm.lensDirection, CameraLensDirection.back);

      vm.dispose();
    });
  });
}
