import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/categories/domain/category_tree.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';

void main() {
  test('normalizeName ignores case and extra spaces', () {
    expect(normalizeName('  Makan   &  Minum '), 'makan & minum');
  });

  group('activeTree', () {
    final all = [
      testCategory(id: 'm', name: 'Makan', sortOrder: 1),
      testCategory(id: 't', name: 'Transportasi'),
      testCategory(id: 'b', name: 'belanja'),
      testCategory(id: 'm2', name: 'Kopi', parentId: 'm', sortOrder: 1),
      testCategory(id: 'm1', name: 'Jajan', parentId: 'm'),
      testCategory(id: 'm3', name: 'Lama', parentId: 'm', archived: true),
      testCategory(id: 'x', name: 'Arsip', archived: true),
      testCategory(id: 'g', name: 'Gaji', type: CategoryType.income),
    ];

    test('orders parents and puts their active subs right below', () {
      final rows = activeTree(all, CategoryType.expense);
      expect(rows.map((r) => (r.category.name, r.depth)), [
        ('belanja', 0),
        ('Transportasi', 0),
        ('Makan', 0),
        ('Jajan', 1),
        ('Kopi', 1),
      ]);
    });

    test('marks the first and last of each sibling group', () {
      final rows = activeTree(all, CategoryType.expense);
      expect(rows.where((r) => r.isFirst).map((r) => r.category.name), [
        'belanja',
        'Jajan',
      ]);
      expect(rows.where((r) => r.isLast).map((r) => r.category.name), [
        'Makan',
        'Kopi',
      ]);
    });
  });

  test('archivedOf: that type only, by name', () {
    final rows = archivedOf([
      testCategory(id: '1', name: 'zebra', archived: true),
      testCategory(id: '2', name: 'Air', archived: true),
      testCategory(id: '3', name: 'Aktif'),
      testCategory(
        id: '4',
        name: 'Bonus',
        type: CategoryType.income,
        archived: true,
      ),
    ], CategoryType.expense);
    expect(rows.map((c) => c.name), ['Air', 'zebra']);
  });

  test('nextSortOrder follows the last sibling, archived included', () {
    final all = [
      testCategory(id: 'a', sortOrder: 2),
      testCategory(id: 'b', sortOrder: 5, archived: true),
      testCategory(id: 's', parentId: 'a', sortOrder: 9),
    ];
    int next({CategoryType type = CategoryType.expense, String? parentId}) =>
        nextSortOrder(all, type: type, parentId: parentId);

    expect(next(), 6);
    expect(next(parentId: 'a'), 10);
    expect(next(parentId: 'b'), 0);
    expect(next(type: CategoryType.income), 0);
  });

  group('reorderSiblings', () {
    final all = [
      testCategory(id: 'A', name: 'A'),
      testCategory(id: 'B', name: 'B'),
      testCategory(id: 'C', name: 'C'),
      testCategory(id: 'S', name: 'S', parentId: 'A'),
      testCategory(id: 'Z', name: 'Z', archived: true),
      testCategory(id: 'G', name: 'G', type: CategoryType.income),
    ];

    test('returns only the entries that change', () {
      expect(reorderSiblings(all, 'C', -1), {'C': 1, 'B': 2});
      expect(reorderSiblings(all, 'A', 1), {'A': 1, 'C': 2});
    });

    test('moving past either end changes nothing', () {
      expect(reorderSiblings(all, 'A', -1), isEmpty);
      expect(reorderSiblings(all, 'C', 1), isEmpty);
      expect(reorderSiblings(all, 'S', 1), isEmpty);
      expect(reorderSiblings(all, 'G', -1), isEmpty);
    });
  });
}
