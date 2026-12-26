import 'package:danasense/demo/demo_budgets.dart';
import 'package:danasense/demo/demo_store.dart';
import 'package:danasense/features/budgets/domain/budget.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';
import 'fails.dart';

void main() {
  final (november, december) = (DateTime(2026, 11), DateTime(2026, 12));

  Budget budget(String categoryId, DateTime month, int amount) =>
      Budget(categoryId: categoryId, month: month, amount: amount);

  late DemoBudgetRepository budgets;

  setUp(() {
    budgets = DemoBudgetRepository(
      DemoStore(
        categories: [
          testCategory(),
          testCategory(id: 'c2'),
          testCategory(id: 'sub', parentId: 'c1'),
          testCategory(id: 'pay', type: CategoryType.income),
          testCategory(id: 'old', archived: true),
        ],
        budgets: [
          budget('c1', november, 100000),
          budget('c1', december, 200000),
          budget('old', november, 50000),
        ],
      ),
    );
  });

  test('listFor returns the asked months only', () async {
    expect(await budgets.listFor([december]), [budget('c1', december, 200000)]);
    expect(await budgets.listFor([november, december]), hasLength(3));
    expect(await budgets.listFor([DateTime(2026, 10)]), isEmpty);
  });

  test('save adds, and changes the one that is there', () async {
    await budgets.save(budget('c2', december, 300000));
    await budgets.save(budget('c1', december, 250000));
    expect(
      await budgets.listFor([december]),
      unorderedEquals([
        budget('c1', december, 250000),
        budget('c2', december, 300000),
      ]),
    );
    expect(await budgets.listFor([november]), hasLength(2));
  });

  test('only expense parents: a sub or an income category DS501', () async {
    for (final id in ['sub', 'pay']) {
      await expectLater(
        budgets.save(budget(id, december, 1000)),
        fails('DS501'),
      );
    }
    expect(await budgets.listFor([december]), hasLength(1));
  });

  test(
    'an archived category: no new budget DS502, but its own may change',
    () async {
      await expectLater(
        budgets.save(budget('old', december, 1000)),
        fails('DS502'),
      );
      await budgets.save(budget('old', november, 60000));
      expect(
        await budgets.listFor([november]),
        contains(budget('old', november, 60000)),
      );
    },
  );

  test('addMissing adds what is missing and never changes a budget', () async {
    await budgets.addMissing([
      budget('c1', december, 999000),
      budget('c2', december, 300000),
    ]);
    expect(
      await budgets.listFor([december]),
      unorderedEquals([
        budget('c1', december, 200000),
        budget('c2', december, 300000),
      ]),
    );
  });

  test('addMissing adds nothing when one of them is refused', () async {
    await expectLater(
      budgets.addMissing([
        budget('c2', december, 300000),
        budget('old', december, 50000),
      ]),
      fails('DS502'),
    );
    expect(await budgets.listFor([december]), hasLength(1));
  });

  test('delete removes one month only', () async {
    await budgets.delete('c1', december);
    expect(await budgets.listFor([december]), isEmpty);
    expect(await budgets.listFor([november]), hasLength(2));
  });
}
