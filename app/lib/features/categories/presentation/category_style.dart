import 'package:material_ui/material_ui.dart';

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
