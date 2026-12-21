import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

/// The three glass levels of the design (spec §6.3).
enum GlassLevel { dark, canvas, strong }

/// The one widget every glass component draws with. It alone decides the
/// fill, the blur, and the high-contrast fallback.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.level = GlassLevel.strong,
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

  double get _sigma => level == GlassLevel.strong ? 40 : 24;
  double get _saturate => level == GlassLevel.strong ? 1.9 : 1.8;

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

    final (levelFill, levelBorder) = switch (level) {
      GlassLevel.dark => (colors.tabBar, colors.tabBarBorder),
      GlassLevel.canvas => (colors.compactBar, null),
      GlassLevel.strong => (colors.menu, colors.menuBorder),
    };
    final fillColor = highContrast
        ? (level == GlassLevel.dark ? colors.tabBarSolid : colors.card)
        : levelFill;
    final BorderSide side;
    if (highContrast) {
      side = BorderSide(
        color: colors.firmBorder,
        strokeAlign: BorderSide.strokeAlignInside,
      );
    } else if (levelBorder == null) {
      side = BorderSide.none.copyWith(
        strokeAlign: BorderSide.strokeAlignInside,
      );
    } else {
      side = BorderSide(
        color: levelBorder,
        width: 0.5,
        strokeAlign: BorderSide.strokeAlignInside,
      );
    }

    Widget content = child;
    if (level == GlassLevel.dark && !highContrast) {
      content = DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x1AFFFFFF), Color(0x00FFFFFF)],
            stops: [0, 0.5],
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
          outer: ColorFilter.matrix(_saturation(_saturate)),
          inner: ImageFilter.blur(sigmaX: _sigma, sigmaY: _sigma),
        ),
        child: surface,
      );
    }

    surface = _clip(surface);

    final shadow = switch (level) {
      GlassLevel.dark => BoxShadow(
        color: colors.tabBarShadow,
        blurRadius: 34,
        offset: const Offset(0, 14),
      ),
      GlassLevel.strong => BoxShadow(
        color: colors.menuShadow,
        blurRadius: 60,
        offset: const Offset(0, 24),
      ),
      GlassLevel.canvas => null,
    };
    if (floating && !highContrast && shadow != null) {
      surface = DecoratedBox(
        decoration: ShapeDecoration(shape: shape, shadows: [shadow]),
        child: surface,
      );
    }
    return surface;
  }
}
