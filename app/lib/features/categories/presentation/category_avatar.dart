import 'package:material_ui/material_ui.dart';

import 'category_style.dart';

/// The category's icon on its color.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({super.key, required this.icon, required this.color});

  /// Keys as stored in the database; null or unknown values get defaults.
  final String? icon;
  final String? color;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      backgroundColor: categoryColor(
        color,
        Theme.of(context).colorScheme.primary,
      ),
      foregroundColor: Colors.white,
      child: Icon(categoryIcon(icon)),
    );
  }
}
