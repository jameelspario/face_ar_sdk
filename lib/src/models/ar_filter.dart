import 'dart:ui';

import '../utils/coordinate_mapper.dart';
import 'detected_face.dart';

/// Grouped Banuba-style feature categories.
enum ArFilterCategory {
  beauty('Beauty'),
  accessories('Accessories'),
  masks('Masks'),
  effects('Effects');

  const ArFilterCategory(this.label);
  final String label;
}

/// Facial anchor region for positioning 2D/PNG/SVG props.
enum ArAnchorType {
  eyes,
  forehead,
  nose,
  mouth,
  cheeks,
  fullFace,
}

/// Built-in AR filter types.
enum ArFilterType {
  none,
  // Beauty & Retouching
  skinSmooth,
  eyeBagRemoval,
  acneRemoval,
  lipTint,
  eyeBrighten,
  blush,
  makeup,
  // Reshaping & Hair & Contacts
  faceReshape,
  coloredContacts,
  hairColor,
  // Accessories & Masks
  sunglasses,
  virtualGlasses,
  catEars,
  crown,
  mustache,
  // Effects & Background
  backgroundReplace,
  neonMesh,
  // Network PNG / SVG asset
  networkAsset,
  // Local bundled PNG / SVG asset
  asset,
  // Custom
  custom,
}

/// Signature for custom filter rendering delegates.
typedef ArCustomFilterPainter = void Function(
  Canvas canvas,
  Size canvasSize,
  DetectedFace face,
  CoordinateMapper mapper,
);

/// Defines an AR filter, beauty effect, or network PNG/SVG prop.
class ArFilter {
  const ArFilter({
    required this.id,
    required this.name,
    required this.type,
    this.category = ArFilterCategory.accessories,
    this.anchor = ArAnchorType.eyes,
    this.primaryColor = const Color(0xFF00E5FF),
    this.secondaryColor = const Color(0xFFFF4081),
    this.scale = 1.0,
    this.opacity = 0.75,
    this.imageUrl,
    this.svgUrl,
    this.assetPath,
    this.customPainter,
  }) : assert(type != ArFilterType.custom || customPainter != null,
            'customPainter must be provided when type is ArFilterType.custom');

  final String id;
  final String name;
  final ArFilterType type;
  final ArFilterCategory category;
  final ArAnchorType anchor;
  final Color primaryColor;
  final Color secondaryColor;
  final double scale;
  final double opacity;

  /// Optional remote PNG/WebP URL for pro-looking 2D props.
  final String? imageUrl;

  /// Optional remote SVG URL for crisp vector props.
  final String? svgUrl;

  /// Optional local Flutter asset path (PNG/WebP/SVG) declared in `pubspec.yaml`.
  final String? assetPath;

  final ArCustomFilterPainter? customPainter;

  bool get hasNetworkAsset =>
      imageUrl != null || svgUrl != null || assetPath != null;

  /// Returns presets grouped by [category].
  static List<ArFilter> byCategory(ArFilterCategory category) {
    return presets
        .where((f) => f.type == ArFilterType.none || f.category == category)
        .toList(growable: false);
  }

  /// Built-in grouped presets (Beauty, Accessories, Masks, Effects).
  static const List<ArFilter> presets = [
    ArFilter(
      id: 'none',
      name: 'None',
      type: ArFilterType.none,
      category: ArFilterCategory.beauty,
    ),
    // --- Beauty & Retouching ---
    ArFilter(
      id: 'skin_smooth',
      name: 'Skin Smooth',
      type: ArFilterType.skinSmooth,
      category: ArFilterCategory.beauty,
      primaryColor: Color(0xFFFFE0BD),
      opacity: 0.24,
    ),
    ArFilter(
      id: 'eye_bag_removal',
      name: 'Eye Bag Fix',
      type: ArFilterType.eyeBagRemoval,
      category: ArFilterCategory.beauty,
      primaryColor: Color(0xFFFFF3E0),
      opacity: 0.34,
    ),
    ArFilter(
      id: 'acne_removal',
      name: 'Acne Clear',
      type: ArFilterType.acneRemoval,
      category: ArFilterCategory.beauty,
      primaryColor: Color(0xFFFFE5CC),
      opacity: 0.26,
    ),
    ArFilter(
      id: 'makeup_glam',
      name: 'Full Makeup',
      type: ArFilterType.makeup,
      category: ArFilterCategory.beauty,
      primaryColor: Color(0xFFD81B60),
      secondaryColor: Color(0xFFFF80AB),
      opacity: 0.45,
    ),
    ArFilter(
      id: 'face_reshape',
      name: 'Face Slim',
      type: ArFilterType.faceReshape,
      category: ArFilterCategory.beauty,
      primaryColor: Color(0xFF3E2723),
      opacity: 0.18,
    ),
    ArFilter(
      id: 'lip_tint',
      name: 'Lip Tint',
      type: ArFilterType.lipTint,
      category: ArFilterCategory.beauty,
      primaryColor: Color(0xFFD81B60),
      opacity: 0.45,
    ),
    ArFilter(
      id: 'blush',
      name: 'Blush',
      type: ArFilterType.blush,
      category: ArFilterCategory.beauty,
      primaryColor: Color(0xFFFF80AB),
      opacity: 0.48,
    ),
    ArFilter(
      id: 'eye_brighten',
      name: 'Bright Eyes',
      type: ArFilterType.eyeBrighten,
      category: ArFilterCategory.beauty,
      primaryColor: Color(0xFFFFFFFF),
      opacity: 0.28,
    ),
    ArFilter(
      id: 'colored_contacts',
      name: 'Contacts',
      type: ArFilterType.coloredContacts,
      category: ArFilterCategory.beauty,
      primaryColor: Color(0xFF00BFA5),
      opacity: 0.55,
    ),
    ArFilter(
      id: 'hair_color',
      name: 'Hair Color',
      type: ArFilterType.hairColor,
      category: ArFilterCategory.beauty,
      primaryColor: Color(0xFF8E24AA),
      opacity: 0.35,
    ),
    // --- Accessories (including pro SVG props from CDN) ---
    ArFilter(
      id: 'pro_sunglasses',
      name: 'Pro Shades',
      type: ArFilterType.networkAsset,
      category: ArFilterCategory.accessories,
      anchor: ArAnchorType.eyes,
      scale: 1.35,
      svgUrl:
          'https://cdn.jsdelivr.net/gh/twitter/twemoji@14.0.2/assets/svg/1f576.svg',
    ),
    ArFilter(
      id: 'pro_crown',
      name: 'Royal Crown',
      type: ArFilterType.networkAsset,
      category: ArFilterCategory.accessories,
      anchor: ArAnchorType.forehead,
      scale: 1.15,
      svgUrl:
          'https://cdn.jsdelivr.net/gh/twitter/twemoji@14.0.2/assets/svg/1f451.svg',
    ),
    ArFilter(
      id: 'virtual_glasses',
      name: 'Glasses',
      type: ArFilterType.virtualGlasses,
      category: ArFilterCategory.accessories,
      primaryColor: Color(0xFF263238),
      secondaryColor: Color(0xFFB0BEC5),
    ),
    ArFilter(
      id: 'sunglasses',
      name: 'Neon Shades',
      type: ArFilterType.sunglasses,
      category: ArFilterCategory.accessories,
      primaryColor: Color(0xFF1A1A2E),
      secondaryColor: Color(0xFF00E5FF),
    ),
    ArFilter(
      id: 'mustache',
      name: 'Mustache',
      type: ArFilterType.mustache,
      category: ArFilterCategory.accessories,
      primaryColor: Color(0xFF3E2723),
      secondaryColor: Color(0xFF5D4037),
    ),
    // --- Masks ---
    ArFilter(
      id: 'cat_ears',
      name: 'Cat Ears',
      type: ArFilterType.catEars,
      category: ArFilterCategory.masks,
      primaryColor: Color(0xFF2D2D3A),
      secondaryColor: Color(0xFFFF80AB),
    ),
    ArFilter(
      id: 'pro_party',
      name: 'Party Mask',
      type: ArFilterType.networkAsset,
      category: ArFilterCategory.masks,
      anchor: ArAnchorType.forehead,
      scale: 1.1,
      svgUrl:
          'https://cdn.jsdelivr.net/gh/twitter/twemoji@14.0.2/assets/svg/1f389.svg',
    ),
    // --- Effects ---
    ArFilter(
      id: 'background_replace',
      name: 'BG Replace',
      type: ArFilterType.backgroundReplace,
      category: ArFilterCategory.effects,
      primaryColor: Color(0xFF1A237E),
      secondaryColor: Color(0xFF00B0FF),
      opacity: 0.85,
    ),
    ArFilter(
      id: 'neon_mesh',
      name: 'Neon Mesh',
      type: ArFilterType.neonMesh,
      category: ArFilterCategory.effects,
      primaryColor: Color(0xFF00E5FF),
      secondaryColor: Color(0xFF7C4DFF),
    ),
    ArFilter(
      id: 'pro_sparkles',
      name: 'Sparkles',
      type: ArFilterType.networkAsset,
      category: ArFilterCategory.effects,
      anchor: ArAnchorType.forehead,
      scale: 1.2,
      svgUrl:
          'https://cdn.jsdelivr.net/gh/twitter/twemoji@14.0.2/assets/svg/2728.svg',
    ),
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ArFilter && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
