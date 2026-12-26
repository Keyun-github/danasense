import 'package:danasense/demo/demo_categories.dart';
import 'package:danasense/demo/demo_store.dart';
import 'package:danasense/features/budgets/domain/budget.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';
import 'fails.dart';

void main() {
  late DemoStore store;
  late DemoCategoryRepository categories;

  void use(
    List<Category> all, {
    List<Transaction> transactions = const [],
    List<Budget> budgets = const [],
    String? adminFeeCategoryId,
  }) {
    store = DemoStore(
      categories: all,
      transactions: transactions,
      budgets: budgets,
      adminFeeCategoryId: adminFeeCategoryId,
    );
    categories = DemoCategoryRepository(store);
  }

  Category read(String id) => store.categories[id]!;

  Future<List<String>> active() async => [
    for (final category in await categories.list())
      if (!category.archived) category.id,
  ];

  test('createMany keeps given ids, so a sub finds its parent', () async {
    use([]);
    await categories.createMany([
      testCategoryDraft(id: 'food', name: ' Makan '),
      testCategoryDraft(name: 'Jajan', parentId: 'food', sortOrder: 1),
      testCategoryDraft(name: 'Gaji', type: CategoryType.income),
    ]);
    final [food, snacks, pay] = await categories.list();
    expect((food.id, food.name, food.parentId), ('food', 'Makan', null));
    expect((snacks.parentId, snacks.sortOrder), ('food', 1));
    expect(pay.type, CategoryType.income);
    expect({food.id, snacks.id, pay.id}, hasLength(3));
    expect([food, snacks, pay].any((category) => category.archived), isFalse);
  });

  test(
    'update keeps type and archived; reorder changes sortOrder only',
    () async {
      use([
        testCategory(),
        testCategory(id: 'c2', name: 'Lama', archived: true),
      ]);
      await categories.update(
        'c2',
        testCategoryDraft(
          name: ' Baru ',
          type: CategoryType.income,
          sortOrder: 4,
        ),
      );
      final updated = read('c2');
      expect((updated.name, updated.sortOrder), ('Baru', 4));
      expect((updated.type, updated.archived), (CategoryType.expense, true));

      await categories.reorder({'c1': 7, 'c2': 3});
      expect(read('c1'), testCategory(sortOrder: 7));
      expect(read('c2'), updated.copyWith(sortOrder: 3));
    },
  );

  test(
    'the last active expense category is not archived or deleted: DS201',
    () async {
      use([
        testCategory(),
        testCategory(id: 'old', archived: true),
        testCategory(id: 'pay', type: CategoryType.income),
      ]);
      await expectLater(categories.setArchived('c1', true), fails('DS201'));
      await expectLater(categories.delete('c1'), fails('DS201'));
      expect(await active(), ['c1', 'pay']);
      // Neither rule holds for income.
      await categories.setArchived('pay', true);
      await categories.delete('pay');
      expect(await active(), ['c1']);
    },
  );

  test('archiving a parent archives its subs', () async {
    use([
      testCategory(),
      testCategory(id: 'sub', parentId: 'c1'),
      testCategory(id: 'c2'),
    ]);
    await categories.setArchived('c1', true);
    expect(await active(), ['c2']);
  });

  test(
    'and changes nothing when that would archive the last one: DS201',
    () async {
      use([testCategory(), testCategory(id: 'sub', parentId: 'c1')]);
      await expectLater(categories.setArchived('c1', true), fails('DS201'));
      expect(await active(), ['c1', 'sub']);
    },
  );

  test('restoring a parent leaves its subs archived', () async {
    use([
      testCategory(archived: true),
      testCategory(id: 'sub', parentId: 'c1', archived: true),
    ]);
    await categories.setArchived('c1', false);
    expect(await active(), ['c1']);
    await categories.setArchived('sub', false);
    expect(await active(), ['c1', 'sub']);
  });

  test('an active sub cannot be under an archived parent: DS204', () async {
    use([
      testCategory(archived: true),
      testCategory(id: 'sub', parentId: 'c1', archived: true),
      testCategory(id: 'c2'),
    ]);
    await expectLater(categories.setArchived('sub', false), fails('DS204'));
    await expectLater(
      categories.createMany([
        testCategoryDraft(id: 'fine'),
        testCategoryDraft(parentId: 'c1'),
      ]),
      fails('DS204'),
    );
    await expectLater(
      categories.update('c2', testCategoryDraft(parentId: 'c1')),
      fails('DS204'),
    );
    expect(await active(), ['c2']);
    expect(read('c2').parentId, isNull);
  });

  test(
    'a category with lines, a budget or subs is not deleted: 23503',
    () async {
      use(
        [
          for (final id in ['lines', 'budget', 'parent', 'free'])
            testCategory(id: id),
          testCategory(id: 'sub', parentId: 'parent'),
        ],
        transactions: [
          testTransaction(lines: [testLine(categoryId: 'lines')]),
        ],
        budgets: [
          Budget(
            categoryId: 'budget',
            month: DateTime(2026, 12),
            amount: 100000,
          ),
        ],
      );
      for (final id in ['lines', 'budget', 'parent']) {
        await expectLater(categories.delete(id), fails('23503'));
      }
      await categories.delete('free');
      expect(await active(), ['lines', 'budget', 'parent', 'sub']);
    },
  );

  test('deleting the category of the last admin fee forgets it', () async {
    use([testCategory(), testCategory(id: 'fee')], adminFeeCategoryId: 'fee');
    await categories.delete('fee');
    expect(store.adminFeeCategoryId, isNull);
  });
}
