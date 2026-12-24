import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../config/face_ar_config.dart';
import '../models/ar_filter.dart';
import '../models/detected_face.dart';
import '../services/ar_asset_loader.dart';
import '../services/camera_service.dart';
import '../services/face_detector_service.dart';
import '../services/flutter_camera_service.dart';
import '../services/mlkit_face_detector_service.dart';

/// Lifecycle status of the Face AR session.
enum FaceArStatus {
  initial,
  initializing,
  ready,
  error,
}

/// MVVM ViewModel managing camera streaming, face detection, and active AR filters.
class FaceArViewModel extends ChangeNotifier {
  FaceArViewModel({
    FaceArConfig? config,
    CameraService? cameraService,
    FaceDetectorService? faceDetectorService,
  }) : _config = config ?? const FaceArConfig(),
       _cameraService = cameraService ?? FlutterCameraService(),
       _faceDetectorService =
           faceDetectorService ??
           MlKitFaceDetectorService(config: config ?? const FaceArConfig()) {
    _showDebugOverlay = _config.showDebugOverlay;
  }

  final FaceArConfig _config;
  final CameraService _cameraService;
  final FaceDetectorService _faceDetectorService;
  final ArAssetLoader _assetLoader = ArAssetLoader();

  FaceArStatus _status = FaceArStatus.initial;
  String? _errorMessage;
  ArFilter _activeFilter = ArFilter.presets.first;
  List<DetectedFace> _faces = const [];
  Size _imageSize = Size.zero;
  bool _isProcessing = false;
  bool _isDisposed = false;
  bool _showDebugOverlay = false;
  DateTime _lastProcessedAt = DateTime.fromMillisecondsSinceEpoch(0);
  double _currentFps = 0;

  FaceArConfig get config => _config;
  FaceArStatus get status => _status;
  String? get errorMessage => _errorMessage;
  ArFilter get activeFilter => _activeFilter;
  List<DetectedFace> get faces => _faces;
  Size get imageSize => _imageSize;
  bool get showDebugOverlay => _showDebugOverlay;
  double get currentFps => _currentFps;
  CameraService get cameraService => _cameraService;
  CameraLensDirection get lensDirection => _cameraService.lensDirection;
  int get sensorOrientation => _cameraService.sensorOrientation;

  ui.Image? get activeImage {
    if (_activeFilter.imageUrl != null) {
      return _assetLoader.getCachedImage(_activeFilter.imageUrl!);
    }
    final path = _activeFilter.assetPath;
    if (path != null && !path.toLowerCase().endsWith('.svg')) {
      return _assetLoader.getCachedImage(path);
    }
    return null;
  }

  PictureInfo? get activeSvg {
    if (_activeFilter.svgUrl != null) {
      return _assetLoader.getCachedSvg(_activeFilter.svgUrl!);
    }
    final path = _activeFilter.assetPath;
    if (path != null && path.toLowerCase().endsWith('.svg')) {
      return _assetLoader.getCachedSvg(path);
    }
    return null;
  }

  /// Initializes the face detector, camera, and starts the frame stream.
  Future<void> initialize() async {
    if (_status == FaceArStatus.initializing || _isDisposed) return;

    _status = FaceArStatus.initializing;
    _errorMessage = null;
    _safeNotify();

    try {
      await _faceDetectorService.initialize();
      await _cameraService.initialize(
        lensDirection: _config.lensDirection,
        preset: _config.resolutionPreset,
      );
      await _cameraService.startImageStream(_onCameraFrame);

      if (_isDisposed) return;
      _status = FaceArStatus.ready;
      _safeNotify();
    } catch (e) {
      if (_isDisposed) return;
      _status = FaceArStatus.error;
      _errorMessage = e.toString();
      _safeNotify();
    }
  }

  /// Selects an [ArFilter] to render over detected faces.
  void selectFilter(ArFilter filter) {
    if (_activeFilter == filter) return;
    _activeFilter = filter;
    _safeNotify();
    _preloadFilterAsset(filter);
  }

  Future<void> _preloadFilterAsset(ArFilter filter) async {
    if (filter.imageUrl != null) {
      await _assetLoader.loadImage(filter.imageUrl!);
      if (!_isDisposed && _activeFilter == filter) _safeNotify();
    }
    if (filter.svgUrl != null) {
      await _assetLoader.loadSvg(filter.svgUrl!);
      if (!_isDisposed && _activeFilter == filter) _safeNotify();
    }
    final assetPath = filter.assetPath;
    if (assetPath != null) {
      if (assetPath.toLowerCase().endsWith('.svg')) {
        await _assetLoader.loadAssetSvg(assetPath);
      } else {
        await _assetLoader.loadAssetImage(assetPath);
      }
      if (!_isDisposed && _activeFilter == filter) _safeNotify();
    }
  }

  /// Toggles the debug overlay (bounding boxes, landmarks, FPS).
  void toggleDebugOverlay() {
    _showDebugOverlay = !_showDebugOverlay;
    _safeNotify();
  }

  /// Switches between front and back cameras.
  Future<void> switchCamera() async {
    if (_status != FaceArStatus.ready || _isDisposed) return;
    try {
      _faces = const [];
      _safeNotify();
      await _cameraService.switchCamera(_config.resolutionPreset);
      await _cameraService.startImageStream(_onCameraFrame);
      _safeNotify();
    } catch (e) {
      _errorMessage = e.toString();
      _safeNotify();
    }
  }

  void _onCameraFrame(CameraImage image) {
    if (_isProcessing || _isDisposed || _status != FaceArStatus.ready) return;

    final now = DateTime.now();
    final minIntervalMs = (1000 / _config.maxFps).round();
    final elapsedMs = now.difference(_lastProcessedAt).inMilliseconds;
    if (elapsedMs < minIntervalMs) return;

    _isProcessing = true;
    _lastProcessedAt = now;
    _imageSize = Size(image.width.toDouble(), image.height.toDouble());

    _processFrame(image, elapsedMs);
  }

  Future<void> _processFrame(CameraImage image, int elapsedMs) async {
    try {
      final detected = await _faceDetectorService.detectFromCameraImage(
        image,
        _cameraService.sensorOrientation,
        _cameraService.lensDirection,
      );
      if (_isDisposed) return;

      final hadNoFaces = _faces.isEmpty;
      _faces = detected;
      if (elapsedMs > 0) {
        final instantFps = 1000.0 / elapsedMs;
        _currentFps = _currentFps == 0
            ? instantFps
            : (_currentFps * 0.8) + (instantFps * 0.2);
      }
      if (!hadNoFaces || detected.isNotEmpty || _showDebugOverlay) {
        _safeNotify();
      }
    } catch (e) {
      debugPrint('FaceArViewModel frame error: $e');
    } finally {
      _isProcessing = false;
    }
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _assetLoader.dispose();
    _cameraService.dispose();
    _faceDetectorService.dispose();
    super.dispose();
  }
}
