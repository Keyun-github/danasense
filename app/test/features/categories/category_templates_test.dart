import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/categories/domain/category_templates.dart';
import 'package:danasense/features/categories/presentation/category_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Map<String, List<String>> names(CategoryType type) => {
    for (final t in kCategoryTemplates)
      if (t.type == type) t.name: [for (final c in t.children) c.name],
  };

  test('templates are the D5 list, in order', () {
    final expense = names(CategoryType.expense);
    expect(expense, {
      'Makan & Minum': ['Makan di luar', 'Jajan & kopi', 'Belanja dapur'],
      'Transportasi': ['Bensin', 'Ojol & taksi', 'Parkir & tol'],
      'Belanja': ['Kebutuhan rumah', 'Pakaian', 'Perawatan diri'],
      'Tagihan': ['Listrik', 'Air', 'Internet & pulsa'],
      'Kesehatan': <String>[],
      'Hiburan': <String>[],
      'Pendidikan': <String>[],
      'Lain-lain': <String>[],
    });
    expect(expense.keys.toList(), [
      'Makan & Minum',
      'Transportasi',
      'Belanja',
      'Tagihan',
      'Kesehatan',
      'Hiburan',
      'Pendidikan',
      'Lain-lain',
    ]);
    expect(names(CategoryType.income).keys.toList(), [
      'Gaji',
      'Bonus',
      'Pemasukan lain',
    ]);
  });

  test('every template uses a known icon and color', () {
    for (final t in kCategoryTemplates.expand((t) => [t, ...t.children])) {
      expect(kCategoryIcons, contains(t.icon), reason: t.name);
      expect(kCategoryColors, contains(t.color), reason: t.name);
    }
  });

  test('subs share the type and color of their parent', () {
    for (final parent in kCategoryTemplates) {
      for (final child in parent.children) {
        expect(child.type, parent.type, reason: child.name);
        expect(child.color, parent.color, reason: child.name);
      }
    }
  });

  test('unknown icons and colors fall back', () {
    expect(categoryIcon('nope'), Icons.category);
    expect(categoryIcon(null), Icons.category);
    expect(categoryColor('#FB8C00', Colors.black), const Color(0xFFFB8C00));
    expect(categoryColor('bukan warna', Colors.black), Colors.black);
    expect(categoryColor(null, Colors.black), Colors.black);
  });
}
