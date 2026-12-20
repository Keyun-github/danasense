import 'category.dart';

/// A suggested category (decision D5). [icon] and [color] are the keys stored
/// in the database; see `category_style.dart`.
class CategoryTemplate {
  const CategoryTemplate(
    this.name,
    this.type,
    this.icon,
    this.color, [
    this.children = const [],
  ]);

  final String name;
  final CategoryType type;
  final String icon;
  final String color;
  final List<CategoryTemplate> children;
}

const _expense = CategoryType.expense;
const _income = CategoryType.income;

const List<CategoryTemplate> kCategoryTemplates = [
  CategoryTemplate('Makan & Minum', _expense, 'restaurant', '#FB8C00', [
    CategoryTemplate('Makan di luar', _expense, 'restaurant', '#FB8C00'),
    CategoryTemplate('Jajan & kopi', _expense, 'local_cafe', '#FB8C00'),
    CategoryTemplate('Belanja dapur', _expense, 'shopping_basket', '#FB8C00'),
  ]),
  CategoryTemplate('Transportasi', _expense, 'directions_car', '#1E88E5', [
    CategoryTemplate('Bensin', _expense, 'local_gas_station', '#1E88E5'),
    CategoryTemplate('Ojol & taksi', _expense, 'two_wheeler', '#1E88E5'),
    CategoryTemplate('Parkir & tol', _expense, 'local_parking', '#1E88E5'),
  ]),
  CategoryTemplate('Belanja', _expense, 'shopping_bag', '#D81B60', [
    CategoryTemplate('Kebutuhan rumah', _expense, 'home', '#D81B60'),
    CategoryTemplate('Pakaian', _expense, 'checkroom', '#D81B60'),
    CategoryTemplate('Perawatan diri', _expense, 'spa', '#D81B60'),
  ]),
  CategoryTemplate('Tagihan', _expense, 'receipt_long', '#5E35B1', [
    CategoryTemplate('Listrik', _expense, 'bolt', '#5E35B1'),
    CategoryTemplate('Air', _expense, 'water_drop', '#5E35B1'),
    CategoryTemplate('Internet & pulsa', _expense, 'wifi', '#5E35B1'),
  ]),
  CategoryTemplate('Kesehatan', _expense, 'local_hospital', '#E53935'),
  CategoryTemplate('Hiburan', _expense, 'movie', '#8E24AA'),
  CategoryTemplate('Pendidikan', _expense, 'school', '#00897B'),
  CategoryTemplate('Lain-lain', _expense, 'more_horiz', '#546E7A'),
  CategoryTemplate('Gaji', _income, 'payments', '#43A047'),
  CategoryTemplate('Bonus', _income, 'card_giftcard', '#7CB342'),
  CategoryTemplate('Pemasukan lain', _income, 'savings', '#6D4C41'),
];
