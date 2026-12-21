import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

/// The one widget every card, chip, and round button draws with: a solid fill,
/// a 1-dp hairline, no shadow and no blur (spec §6.3).
class SolidSurface extends StatelessWidget {
  const SolidSurface({
    super.key,
    required this.child,
    this.color,
    this.bordered = true,
    this.borderColor,
    this.shape = const RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(24)),
    ),
  });

  final Widget child;

  /// Defaults to the card colour.
  final Color? color;

  /// Under high contrast the border is drawn anyway, in the firm colour.
  final bool bordered;

  /// Defaults to the card border colour (chips use their own).
  final Color? borderColor;
  final OutlinedBorder shape;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final side = highContrast
        ? BorderSide(
            color: colors.firmBorder,
            strokeAlign: BorderSide.strokeAlignInside,
          )
        : bordered
        ? BorderSide(
            color: borderColor ?? colors.cardBorder,
            strokeAlign: BorderSide.strokeAlignInside,
          )
        : BorderSide.none;
    return ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: DecoratedBox(
        key: const ValueKey('solid-fill'),
        decoration: ShapeDecoration(
          color: color ?? colors.card,
          shape: shape.copyWith(side: side),
        ),
        child: child,
      ),
    );
  }
}
