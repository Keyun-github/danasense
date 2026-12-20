import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

/// The three glass levels of the design (spec §6.2).
enum GlassLevel { glass, strong, frost }

/// The one widget every glass component draws with. It alone decides the
/// fill, the blur, and the high-contrast fallback.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.level = GlassLevel.glass,
    this.blur = false,
    this.floating = false,
    this.shape = const RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(24)),
    ),
  });

  final Widget child;
  final GlassLevel level;

  /// Real blur of what is behind. Only for the tab bar, the compact title bar,
  /// and the glass menu (performance rule, spec §6.3).
  final bool blur;

  /// Adds the soft shadow of a bar or menu that floats over content.
  final bool floating;
  final OutlinedBorder shape;

  static const _lumR = 0.2126;
  static const _lumG = 0.7152;
  static const _lumB = 0.0722;

  static List<double> _saturation(double s) => [
    _lumR * (1 - s) + s, _lumG * (1 - s), _lumB * (1 - s), 0, 0, //
    _lumR * (1 - s), _lumG * (1 - s) + s, _lumB * (1 - s), 0, 0,
    _lumR * (1 - s), _lumG * (1 - s), _lumB * (1 - s) + s, 0, 0,
    0, 0, 0, 1, 0,
  ];

  double get _sigma => switch (level) {
    GlassLevel.glass => 22,
    GlassLevel.strong => 40,
    GlassLevel.frost => 24,
  };

  Widget _clip(Widget child) {
    final s = shape;
    if (s is RoundedSuperellipseBorder) {
      return ClipRSuperellipse(
        borderRadius: s.borderRadius.resolve(TextDirection.ltr),
        child: child,
      );
    }
    if (s is CircleBorder) return ClipOval(child: child);
    if (s is StadiumBorder) {
      return ClipRRect(borderRadius: BorderRadius.circular(1e4), child: child);
    }
    if (s is RoundedRectangleBorder) {
      return ClipRRect(
        borderRadius: s.borderRadius.resolve(TextDirection.ltr),
        child: child,
      );
    }
    return ClipPath(
      clipper: ShapeBorderClipper(shape: s),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final light = Theme.of(context).brightness == Brightness.light;

    final (levelFill, levelBorder) = switch (level) {
      GlassLevel.glass => (colors.glassFill, colors.glassBorder),
      GlassLevel.strong => (colors.strongFill, colors.strongBorder),
      GlassLevel.frost => (colors.frostFill, colors.frostBorder),
    };
    final fillColor = highContrast ? colors.solidSurface : levelFill;
    final side = BorderSide(
      color: highContrast ? colors.solidBorder : levelBorder,
      width: highContrast ? 1 : 0.5,
      strokeAlign: BorderSide.strokeAlignInside,
    );

    Widget content = child;
    if (light && level == GlassLevel.glass && !highContrast) {
      content = DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x59FFFFFF), Color(0x00FFFFFF)],
            stops: [0, 0.35],
          ),
        ),
        child: content,
      );
    }

    Widget surface = DecoratedBox(
      key: const ValueKey('glass-fill'),
      decoration: ShapeDecoration(
        color: fillColor,
        shape: shape.copyWith(side: side),
      ),
      child: content,
    );

    if (blur && !highContrast) {
      surface = BackdropFilter(
        filter: ImageFilter.compose(
          outer: ColorFilter.matrix(_saturation(1.8)),
          inner: ImageFilter.blur(sigmaX: _sigma, sigmaY: _sigma),
        ),
        child: surface,
      );
    }

    surface = _clip(surface);

    if (floating && !highContrast) {
      surface = DecoratedBox(
        decoration: ShapeDecoration(
          shape: shape,
          shadows: [
            BoxShadow(
              color: colors.shadow,
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: surface,
      );
    }
    return surface;
  }
}
