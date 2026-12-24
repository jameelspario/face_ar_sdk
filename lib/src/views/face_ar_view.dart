import 'package:flutter/material.dart';

import '../config/face_ar_config.dart';
import '../rendering/ar_filter_painter.dart';
import '../utils/coordinate_mapper.dart';
import '../viewmodels/face_ar_viewmodel.dart';

/// Drop-in widget that renders a live camera feed with Face AR overlays.
class FaceArView extends StatefulWidget {
  const FaceArView({
    super.key,
    this.viewModel,
    this.config,
    this.loadingBuilder,
    this.errorBuilder,
  });

  /// Optional external [FaceArViewModel]. If omitted, one is created and managed internally.
  final FaceArViewModel? viewModel;

  /// Configuration used when creating an internal [FaceArViewModel].
  final FaceArConfig? config;

  /// Optional builder for the loading state.
  final WidgetBuilder? loadingBuilder;

  /// Optional builder for the error state.
  final Widget Function(BuildContext context, String message)? errorBuilder;

  @override
  State<FaceArView> createState() => _FaceArViewState();
}

class _FaceArViewState extends State<FaceArView> {
  late final FaceArViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ?? FaceArViewModel(config: widget.config);
    if (_viewModel.status == FaceArStatus.initial) {
      _viewModel.initialize();
    }
  }

  @override
  void dispose() {
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        switch (_viewModel.status) {
          case FaceArStatus.initial:
          case FaceArStatus.initializing:
            return widget.loadingBuilder?.call(context) ??
                const Center(child: CircularProgressIndicator());
          case FaceArStatus.error:
            final message = _viewModel.errorMessage ?? 'Camera initialization failed';
            return widget.errorBuilder?.call(context, message) ??
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ),
                );
          case FaceArStatus.ready:
            return LayoutBuilder(
              builder: (context, constraints) {
                final canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
                final mapper = CoordinateMapper(
                  imageSize: _viewModel.imageSize,
                  canvasSize: canvasSize,
                  sensorOrientation: _viewModel.sensorOrientation,
                  lensDirection: _viewModel.lensDirection,
                  mirrorFrontCamera: _viewModel.config.mirrorFrontCamera,
                );

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    _viewModel.cameraService.buildPreview(),
                    CustomPaint(
                      painter: ArFilterPainter(
                        faces: _viewModel.faces,
                        filter: _viewModel.activeFilter,
                        mapper: mapper,
                        showDebugOverlay: _viewModel.showDebugOverlay,
                        networkImage: _viewModel.activeImage,
                        networkSvg: _viewModel.activeSvg,
                      ),
                    ),
                    if (_viewModel.showDebugOverlay)
                      Positioned(
                        top: 12,
                        left: 12,
                        child: _DebugHud(
                          fps: _viewModel.currentFps,
                          faceCount: _viewModel.faces.length,
                        ),
                      ),
                  ],
                );
              },
            );
        }
      },
    );
  }
}

class _DebugHud extends StatelessWidget {
  const _DebugHud({required this.fps, required this.faceCount});

  final double fps;
  final int faceCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'FPS: ${fps.toStringAsFixed(1)} | Faces: $faceCount',
        style: const TextStyle(
          color: Colors.greenAccent,
          fontSize: 12,
          fontFamily: 'monospace',
        ),
      ),
    );
  }
}
