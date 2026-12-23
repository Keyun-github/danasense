import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

const String kDefaultCategoryIcon = 'category';

/// Icons the user can choose from, by the key stored in the database.
const Map<String, IconData> kCategoryIcons = {
  'category': Icons.category,
  'restaurant': Icons.restaurant,
  'local_cafe': Icons.local_cafe,
  'shopping_basket': Icons.shopping_basket,
  'directions_car': Icons.directions_car,
  'local_gas_station': Icons.local_gas_station,
  'two_wheeler': Icons.two_wheeler,
  'local_parking': Icons.local_parking,
  'shopping_bag': Icons.shopping_bag,
  'home': Icons.home,
  'checkroom': Icons.checkroom,
  'spa': Icons.spa,
  'receipt_long': Icons.receipt_long,
  'bolt': Icons.bolt,
  'water_drop': Icons.water_drop,
  'wifi': Icons.wifi,
  'local_hospital': Icons.local_hospital,
  'movie': Icons.movie,
  'school': Icons.school,
  'more_horiz': Icons.more_horiz,
  'payments': Icons.payments,
  'card_giftcard': Icons.card_giftcard,
  'savings': Icons.savings,
  'pets': Icons.pets,
  'sports_esports': Icons.sports_esports,
  'flight': Icons.flight,
  'fitness_center': Icons.fitness_center,
  'child_care': Icons.child_care,
  'phone_android': Icons.phone_android,
  'volunteer_activism': Icons.volunteer_activism,
};

/// Colors the user can choose from; the first is the default.
const List<String> kCategoryColors = [
  '#0B7A75',
  '#E53935',
  '#D81B60',
  '#8E24AA',
  '#5E35B1',
  '#1E88E5',
  '#00897B',
  '#43A047',
  '#7CB342',
  '#FB8C00',
  '#6D4C41',
  '#546E7A',
];

IconData categoryIcon(String? key) => kCategoryIcons[key] ?? Icons.category;

/// Reads `#RRGGBB`; anything else gives [fallback].
Color categoryColor(String? hex, Color fallback) {
  final value = hex != null && hex.length == 7 && hex.startsWith('#')
      ? int.tryParse(hex.substring(1), radix: 16)
      : null;
  return value == null ? fallback : Color(0xFF000000 | value);
}

/// How a category's icon is drawn: the [glyph] on a circle of [fill], which is
/// the stored color made translucent. In the dark a deep color such as purple
/// or brown would sink into its circle, so its glyph is lightened until it
/// reads at 3:1; the stored color does not change.
({Color glyph, Color fill}) categoryTint(
  String? hex,
  AppColors colors,
  Brightness brightness,
) {
  final stored = categoryColor(hex, colors.ink2);
  if (brightness == Brightness.light) {
    return (glyph: stored, fill: stored.withValues(alpha: 0.14));
  }
  final fill = stored.withValues(alpha: 0.22);
  // The lightest surface a category sits on, so it also reads on the others.
  final behind = Color.alphaBlend(fill, colors.sheetCell).computeLuminance();
  final hsl = HSLColor.fromColor(stored);
  var glyph = stored;
  for (
    var lightness = hsl.lightness;
    (glyph.computeLuminance() + 0.05) / (behind + 0.05) < 3 && lightness < 1;
  ) {
    lightness = (lightness + 0.02).clamp(0.0, 1.0);
    glyph = hsl.withLightness(lightness).toColor();
  }
  return (glyph: glyph, fill: fill);
}
