# face_ar_sdk

A modular, configurable, MVVM-based Face AR SDK for Flutter with real-time facial landmark detection, Banuba-style grouped features, beauty effects, and remote PNG/SVG prop rendering.

## Features

- **MVVM Architecture**: Clean separation of `FaceArViewModel`, `FaceArView`, `CameraService`, `FaceDetectorService`, and `ArFilterPainter`.
- **Grouped Categories (`ArFilterCategory`)**:
  - **Beauty**: `Smooth`, `Lip Tint`, `Blush`, `Bright Eyes`
  - **Accessories**: `Pro Shades` (SVG), `Royal Crown` (SVG), `Neon Shades`, `Mustache`
  - **Masks**: `Cat Ears`, `Party Mask` (SVG)
  - **Effects**: `Neon Mesh`, `Sparkles` (SVG), plus custom `ArCustomFilterPainter`
- **Remote PNG & SVG Props**: Download and cache remote PNG/WebP (`imageUrl`) and SVG (`svgUrl`) assets anchored to facial regions (`eyes`, `forehead`, `nose`, `mouth`, `cheeks`, `fullFace`) with head-roll rotation.
- **Performance Optimized**: Fast ML Kit mode, `ResolutionPreset.low` default, zero-copy single-plane frame path, and FPS throttling (`maxFps`).
- **Testable**: Pure Dart `DetectedFace` domain models and abstract `CameraService` / `FaceDetectorService` interfaces.

## Installation

Add `face_ar_sdk` to your `pubspec.yaml`:

```yaml
dependencies:
  face_ar_sdk:
    git:
      url: https://github.com/jameelspario/face_ar_sdk.git
      ref: main
```

## Platform Setup

- **Android** (`android/app/src/main/AndroidManifest.xml`):
  ```xml
  <uses-permission android:name="android.permission.CAMERA" />
  ```
- **iOS** (`ios/Runner/Info.plist`):
  ```xml
  <key>NSCameraUsageDescription</key>
  <string>Camera access is required for live Face AR filters.</string>
  ```

## Example Usage

### 1. Basic Drop-In View

```dart
import 'package:face_ar_sdk/face_ar_sdk.dart';
import 'package:flutter/material.dart';

class SimpleFaceArPage extends StatelessWidget {
  const SimpleFaceArPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: FaceArView(
        config: FaceArConfig(
          performanceMode: FaceDetectionPerformance.fast,
          enableLandmarks: true,
          maxFps: 30,
        ),
      ),
    );
  }
}
```

### 2. Using `FaceArViewModel` with Grouped Filters & Remote SVG/PNG Props

```dart
final viewModel = FaceArViewModel(
  config: const FaceArConfig(
    performanceMode: FaceDetectionPerformance.fast,
    enableLandmarks: true,
    maxFps: 30,
  ),
);

// Select a built-in grouped preset
final beautyFilters = ArFilter.byCategory(ArFilterCategory.beauty);
viewModel.selectFilter(beautyFilters.first);

// Or use a remote SVG/PNG prop
viewModel.selectFilter(
  const ArFilter(
    id: 'custom_crown',
    name: 'Crown',
    type: ArFilterType.networkAsset,
    category: ArFilterCategory.accessories,
    anchor: ArAnchorType.forehead,
    scale: 1.15,
    svgUrl: 'https://cdn.jsdelivr.net/gh/twitter/twemoji@14.0.2/assets/svg/1f451.svg',
  ),
);

// Switch camera or toggle debug overlay
await viewModel.switchCamera();
viewModel.toggleDebugOverlay();
```

### 3. Custom Filter Painter

```dart
final haloFilter = ArFilter(
  id: 'custom_halo',
  name: 'Halo',
  type: ArFilterType.custom,
  category: ArFilterCategory.effects,
  customPainter: (canvas, size, face, mapper) {
    final rect = mapper.mapRect(face.boundingBox);
    final paint = Paint()
      ..color = Colors.amberAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(rect.center.dx, rect.top - rect.height * 0.14),
        width: rect.width * 0.6,
        height: rect.height * 0.12,
      ),
      paint,
    );
  },
);
```

### 4. Using with LiveKit (`livekit_client`)

Because `camera` and `flutter_webrtc` cannot open the hardware camera simultaneously on mobile, pass a custom `CameraService` backed by LiveKit into `FaceArViewModel`:

```dart
class LiveKitCameraService implements CameraService {
  LiveKitCameraService(this.videoTrack);

  final LocalVideoTrack videoTrack;

  @override
  bool get isInitialized => true;

  @override
  CameraLensDirection get lensDirection => CameraLensDirection.front;

  @override
  int get sensorOrientation => 270;

  @override
  double get aspectRatio => 3 / 4;

  @override
  Future<void> initialize({
    required CameraLensDirection lensDirection,
    required ResolutionPreset preset,
  }) async {}

  @override
  Future<void> startImageStream(CameraFrameCallback onFrame) async {
    // Forward frames from your native/WebRTC capturer if running local detection.
  }

  @override
  Future<void> stopImageStream() async {}

  @override
  Future<void> switchCamera(ResolutionPreset preset) async {}

  @override
  Widget buildPreview() => VideoTrackRenderer(videoTrack);

  @override
  Future<void> dispose() async {}
}

// Usage:
final viewModel = FaceArViewModel(
  cameraService: LiveKitCameraService(localVideoTrack),
);
```

> **Note**: `ArFilterPainter` draws on Flutter's `CustomPaint` canvas for local preview. To publish AR-filtered video to remote LiveKit participants, composite the overlay at the native `VideoProcessor` / `RTCVideoSource` level or use a screen-share/capture track.

