import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/categories/domain/category_selection.dart';
import 'package:danasense/features/categories/domain/category_templates.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';

void main() {
  const makan = 'tpl:expense:Makan & Minum';
  const jajan = 'tpl:expense:Makan & Minum/Jajan & kopi';
  const gaji = 'tpl:income:Gaji';

  final fresh = CategorySelection.fromTemplates(kCategoryTemplates);

  Iterable<String> checked(CategorySelection s) =>
      s.nodes.where((n) => n.checked).map((n) => n.name);

  List<CategoryDraft> draftsOf(
    CategorySelection s, {
    List<Category> existing = const [],
  }) {
    var next = 0;
    return s.toDrafts(existing: existing, newId: () => 'id${next++}');
  }

  test('templates start unchecked', () {
    expect(fresh.nodes, hasLength(23));
    expect(fresh.hasChecked, isFalse);
    expect(fresh.hasCheckedExpense, isFalse);
  });

  test('checking a sub checks its parent', () {
    expect(checked(fresh.toggle(jajan)), ['Makan & Minum', 'Jajan & kopi']);
  });

  test('unchecking a parent unchecks its subs, custom ones too', () {
    final selection = fresh
        .toggle(jajan)
        .addCustom(
          name: 'Kopi',
          type: CategoryType.expense,
          parentKey: makan,
          icon: 'local_cafe',
          color: '#FB8C00',
        );
    expect(selection.toggle(makan).hasChecked, isFalse);
  });

  test('income alone is not enough for an expense category', () {
    final selection = fresh.toggle(gaji);
    expect(selection.hasChecked, isTrue);
    expect(selection.hasCheckedExpense, isFalse);
  });

  test('a custom category is added checked, with its parent', () {
    final selection = fresh.addCustom(
      name: '  Kopi ',
      type: CategoryType.expense,
      parentKey: makan,
      icon: 'local_cafe',
      color: '#FB8C00',
    );
    expect(checked(selection), ['Makan & Minum', 'Kopi']);
    final node = selection.nodes.last;
    expect((node.key, node.custom, node.parentKey), ('custom:1', true, makan));
  });

  test('drafts: parents first, linked by new ids, in template order', () {
    final selection = fresh
        .toggle('tpl:expense:Transportasi/Parkir & tol')
        .toggle('tpl:expense:Transportasi/Bensin')
        .toggle(jajan)
        .toggle(gaji);
    final drafts = draftsOf(selection);

    expect(drafts.map((d) => (d.name, d.sortOrder)), [
      ('Makan & Minum', 0),
      ('Transportasi', 1),
      ('Gaji', 0),
      ('Jajan & kopi', 0),
      ('Bensin', 0),
      ('Parkir & tol', 1),
    ]);
    expect(drafts.map((d) => d.id).toSet(), hasLength(6));
    final ids = {for (final d in drafts) d.name: d.id};
    expect(drafts[3].parentId, ids['Makan & Minum']);
    expect(drafts[4].parentId, ids['Transportasi']);
    expect(drafts[5].parentId, ids['Transportasi']);
    expect(drafts.take(3).map((d) => d.parentId), everyElement(isNull));
  });

  group('missingFrom', () {
    CategorySelection missing(List<Category> existing) =>
        CategorySelection.missingFrom(kCategoryTemplates, existing);
    Set<String> names(CategorySelection s) =>
        s.nodes.map((n) => n.name).toSet();

    test('offers the missing subs of an existing parent', () {
      final existing = [
        testCategory(id: 'mm', name: 'makan & minum'),
        testCategory(
          id: 'jk',
          name: 'Jajan & Kopi',
          parentId: 'mm',
          sortOrder: 4,
        ),
      ];
      final selection = missing(existing);
      expect(names(selection), isNot(contains('Makan & Minum')));
      expect(names(selection), isNot(contains('Jajan & kopi')));

      final node = selection.nodes.firstWhere((n) => n.name == 'Makan di luar');
      expect(node.existingParentId, 'mm');
      expect(node.existingParentName, 'makan & minum');

      final draft = draftsOf(selection.toggle(node.key), existing: existing);
      expect(draft.single.parentId, 'mm');
      expect(draft.single.sortOrder, 5);
    });

    test('offers nothing below an archived parent', () {
      final offered = names(
        missing([testCategory(name: 'Transportasi', archived: true)]),
      );
      expect(offered, isNot(contains('Transportasi')));
      expect(offered, isNot(contains('Bensin')));
      expect(offered, contains('Belanja'));
    });

    test('a new parent continues after the existing ones', () {
      final existing = [testCategory(name: 'Hobi', sortOrder: 7)];
      final selection = missing(existing).toggle('tpl:expense:Kesehatan');
      expect(draftsOf(selection, existing: existing).single.sortOrder, 8);
    });

    test('the same name in the other type does not count', () {
      expect(names(missing([testCategory(name: 'Gaji')])), contains('Gaji'));
    });

    test('is empty when everything exists', () {
      var next = 0;
      final everything = [
        for (final parent in kCategoryTemplates) ...[
          testCategory(id: parent.name, name: parent.name, type: parent.type),
          for (final child in parent.children)
            testCategory(
              id: 'sub${next++}',
              name: child.name,
              type: child.type,
              parentId: parent.name,
            ),
        ],
      ];
      expect(missing(everything).nodes, isEmpty);
    });
  });
}
