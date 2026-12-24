import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Downloads and caches remote PNG/WebP (`ui.Image`) and SVG (`PictureInfo`) assets.
class ArAssetLoader {
  final Map<String, ui.Image> _imageCache = {};
  final Map<String, PictureInfo> _svgCache = {};
  final Set<String> _inFlight = {};

  ui.Image? getCachedImage(String url) => _imageCache[url];
  PictureInfo? getCachedSvg(String url) => _svgCache[url];

  Future<ui.Image?> loadImage(String url) async {
    if (_imageCache.containsKey(url)) return _imageCache[url];
    if (_inFlight.contains(url)) return null;
    _inFlight.add(url);

    try {
      final bytes = await _fetchBytes(url);
      if (bytes == null) return null;
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      _imageCache[url] = frame.image;
      return frame.image;
    } catch (e) {
      debugPrint('ArAssetLoader.loadImage error ($url): $e');
      return null;
    } finally {
      _inFlight.remove(url);
    }
  }

  Future<ui.Image?> loadAssetImage(String assetPath) async {
    if (_imageCache.containsKey(assetPath)) return _imageCache[assetPath];
    if (_inFlight.contains(assetPath)) return null;
    _inFlight.add(assetPath);

    try {
      final data = await rootBundle.load(assetPath);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      _imageCache[assetPath] = frame.image;
      return frame.image;
    } catch (e) {
      debugPrint('ArAssetLoader.loadAssetImage error ($assetPath): $e');
      return null;
    } finally {
      _inFlight.remove(assetPath);
    }
  }

  Future<PictureInfo?> loadAssetSvg(String assetPath) async {
    if (_svgCache.containsKey(assetPath)) return _svgCache[assetPath];
    if (_inFlight.contains(assetPath)) return null;
    _inFlight.add(assetPath);

    try {
      final pictureInfo = await vg.loadPicture(
        SvgAssetLoader(assetPath),
        null,
      );
      _svgCache[assetPath] = pictureInfo;
      return pictureInfo;
    } catch (e) {
      debugPrint('ArAssetLoader.loadAssetSvg error ($assetPath): $e');
      return null;
    } finally {
      _inFlight.remove(assetPath);
    }
  }

  Future<PictureInfo?> loadSvg(String url) async {
    if (_svgCache.containsKey(url)) return _svgCache[url];
    if (_inFlight.contains(url)) return null;
    _inFlight.add(url);

    try {
      final bytes = await _fetchBytes(url);
      if (bytes == null) return null;
      final pictureInfo = await vg.loadPicture(
        SvgBytesLoader(bytes),
        null,
      );
      _svgCache[url] = pictureInfo;
      return pictureInfo;
    } catch (e) {
      debugPrint('ArAssetLoader.loadSvg error ($url): $e');
      return null;
    } finally {
      _inFlight.remove(url);
    }
  }

  Future<Uint8List?> _fetchBytes(String url) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) return null;
      return await consolidateHttpClientResponseBytes(response);
    } finally {
      client.close(force: true);
    }
  }

  void dispose() {
    for (final img in _imageCache.values) {
      img.dispose();
    }
    _imageCache.clear();
    for (final svg in _svgCache.values) {
      svg.picture.dispose();
    }
    _svgCache.clear();
  }
}
