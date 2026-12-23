import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import 'category_style.dart';

/// The category's icon in its color, on a circle tinted with that color.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({
    super.key,
    required this.icon,
    required this.color,
    this.size = 40,
  });

  /// Keys as stored in the database; null or unknown values get defaults.
  final String? icon;
  final String? color;

  /// The circle's diameter; the icon is half of it.
  final double size;

  @override
  Widget build(BuildContext context) {
    final (:glyph, :fill) = categoryTint(
      color,
      AppColors.of(context),
      Theme.of(context).brightness,
    );
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
        child: Icon(categoryIcon(icon), size: size / 2, color: glyph),
      ),
    );
  }
}
