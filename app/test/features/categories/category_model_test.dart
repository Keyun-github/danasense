import 'package:danasense/features/categories/domain/category.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';

void main() {
  test('reads a categories row', () {
    final category = Category.fromJson({
      'id': 'c1',
      'parent_id': null,
      'name': 'Gaji',
      'type': 'income',
      'icon': null,
      'color': '#43A047',
      'sort_order': 3,
      'archived': false,
    });

    expect(category.parentId, isNull);
    expect(category.type, CategoryType.income);
    expect(category.icon, isNull);
    expect(category.color, '#43A047');
    expect(category.sortOrder, 3);
  });

  test('an insert row has an id only when set and an explicit parent_id', () {
    final row = testCategoryDraft(name: '  Kopi ').toInsertRow();
    expect(row.containsKey('id'), isFalse);
    expect(row.containsKey('parent_id'), isTrue);
    expect(row['parent_id'], isNull);
    expect(row['name'], 'Kopi');
    expect(row['type'], 'expense');

    expect(testCategoryDraft(id: 'c9').toInsertRow()['id'], 'c9');
  });

  test('an update row never changes the type', () {
    expect(testCategoryDraft(id: 'c9').toUpdateRow().keys.toSet(), {
      'name',
      'parent_id',
      'icon',
      'color',
      'sort_order',
    });
  });

  test('types have Indonesian labels', () {
    expect(CategoryType.values.map((t) => t.label), [
      'Pengeluaran',
      'Pemasukan',
    ]);
  });
}
