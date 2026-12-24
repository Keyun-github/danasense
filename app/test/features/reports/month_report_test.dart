import 'package:danasense/features/budgets/domain/budget.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/reports/domain/month_report.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';

void main() {
  final december = DateTime(2026, 12);
  final november = DateTime(2026, 11);

  // As in Kategori: Makan (Kopi, Dapur), Transport, Tagihan.
  final makan = testCategory(name: 'Makan');
  final kopi = testCategory(id: 'c2', parentId: 'c1', name: 'Kopi');
  final dapur = testCategory(
    id: 'c3',
    parentId: 'c1',
    name: 'Dapur',
    sortOrder: 1,
  );
  final transport = testCategory(id: 'c4', name: 'Transport', sortOrder: 1);
  final tagihan = testCategory(id: 'c5', name: 'Tagihan', sortOrder: 2);
  final lama = testCategory(id: 'c6', name: 'Lama', archived: true);
  final gaji = testCategory(id: 'c7', name: 'Gaji', type: CategoryType.income);
  final all = [gaji, lama, tagihan, transport, dapur, kopi, makan];

  CategoryExpense spent(String id, int amount, [DateTime? month]) =>
      (month: month ?? december, categoryId: id, amount: amount);
  Budget budget(String id, int amount, [DateTime? month]) =>
      Budget(categoryId: id, month: month ?? december, amount: amount);

  MonthReport report({
    List<CategoryExpense> expenses = const [],
    List<Budget> budgets = const [],
    List<Category>? categories,
    DateTime? month,
  }) => MonthReport(
    month: month ?? december,
    expenses: expenses,
    budgets: budgets,
    categories: categories ?? all,
  );

  List<String> names(List<BudgetRow> rows) => [
    for (final row in rows) row.category.name,
  ];

  group('a budget', () {
    test('counts the subs of its category', () {
      final row = report(
        expenses: [spent('c1', 10000), spent('c2', 20000), spent('c3', 5000)],
        budgets: [budget('c1', 100000)],
      ).budgeted.single;
      expect(row.category, makan);
      expect(row.amount, 100000);
      expect(row.spent, 35000);
      expect(row.progress!.remaining, 65000);
      expect(row.progress!.isOver, isFalse);
      expect(row.progress!.fraction, 0.35);
    });

    test('spent to the last rupiah is not over', () {
      final progress = report(
        expenses: [spent('c1', 100000)],
        budgets: [budget('c1', 100000)],
      ).budgeted.single.progress!;
      expect(progress.remaining, 0);
      expect(progress.isOver, isFalse);
      expect(progress.fraction, 1);
    });

    test('over it, the bar stays full', () {
      final progress = report(
        expenses: [spent('c1', 155000)],
        budgets: [budget('c1', 100000)],
      ).budgeted.single.progress!;
      expect(progress.remaining, -55000);
      expect(progress.isOver, isTrue);
      expect(progress.fraction, 1);
    });

    test('the summary leaves out categories without a budget', () {
      final result = report(
        expenses: [spent('c2', 30000), spent('c4', 5000), spent('c5', 70000)],
        budgets: [budget('c4', 40000), budget('c1', 100000)],
      );
      expect(result.progress!.spent, 35000);
      expect(result.progress!.amount, 140000);
      expect(names(result.budgeted), ['Makan', 'Transport']);
      expect(names(result.unbudgeted), ['Tagihan']);
      expect(result.unbudgeted.single.spent, 70000);
      expect(result.unbudgeted.single.amount, isNull);
      expect(result.unbudgeted.single.progress, isNull);
      expect(result.total, 105000);
    });

    test('without any there is no summary, and the order is of Kategori', () {
      final result = report();
      expect(result.progress, isNull);
      expect(result.budgeted, isEmpty);
      expect(names(result.unbudgeted), ['Makan', 'Transport', 'Tagihan']);
      expect(result.unbudgeted.every((row) => row.canEdit), isTrue);
    });

    test('an archived category shows while it matters', () {
      expect(names(report().unbudgeted), isNot(contains('Lama')));

      final spentOnly = report(expenses: [spent('c6', 1000)]);
      expect(names(spentOnly.unbudgeted).last, 'Lama');
      expect(spentOnly.unbudgeted.last.canEdit, isFalse);

      final withBudget = report(budgets: [budget('c6', 9000)]);
      expect(names(withBudget.budgeted), ['Lama']);
      expect(withBudget.budgeted.single.canEdit, isTrue);
      expect(names(withBudget.unbudgeted), isNot(contains('Lama')));
    });

    test('a parent that became a sub counts in its new parent', () {
      final moved = [
        for (final c in all)
          if (c.id == 'c4') c.copyWith(parentId: 'c1') else c,
      ];
      final result = report(
        categories: moved,
        expenses: [spent('c4', 5000), spent('c4', 800, november)],
        budgets: [budget('c1', 100000), budget('c4', 40000)],
      );
      expect(names(result.budgeted), ['Makan']);
      expect(result.budgeted.single.spent, 5000);
      expect(result.budgeted.single.previousSpent, 800);
      expect(names(result.unbudgeted), ['Tagihan']);
      expect(result.progress!.amount, 100000);
    });

    test('the month before is a reference, not a part of this one', () {
      final result = report(
        expenses: [spent('c1', 10000), spent('c2', 80000, november)],
        budgets: [budget('c1', 100000), budget('c4', 70000, november)],
      );
      expect(result.budgeted.single.previousSpent, 80000);
      expect(result.budgeted.single.spent, 10000);
      expect(result.total, 10000);
      expect(names(result.budgeted), ['Makan']);
    });
  });

  group('copying from the month before', () {
    test('offers what this month misses', () {
      final result = report(
        budgets: [
          budget('c1', 100000, november),
          budget('c4', 40000, november),
          budget('c6', 9000, november),
          budget('c1', 120000),
        ],
      );
      expect(result.copyable, [budget('c4', 40000)]);
    });

    test('offers nothing without budgets there', () {
      expect(report(budgets: [budget('c1', 100000)]).copyable, isEmpty);
    });

    test('skips a category that became a sub', () {
      final result = report(budgets: [budget('c2', 5000, november)]);
      expect(result.copyable, isEmpty);
    });

    test('works across the turn of the year', () {
      final january = DateTime(2027);
      final result = report(month: january, budgets: [budget('c4', 40000)]);
      expect(result.copyable, [budget('c4', 40000, january)]);
    });
  });

  group('shares', () {
    test('largest first, with their subs', () {
      final result = report(
        expenses: [
          spent('c4', 30000),
          spent('c1', 10000),
          spent('c2', 20000),
          spent('c3', 35000),
          spent('c1', 999, november),
        ],
      );
      expect(
        [for (final s in result.shares) (s.category?.name, s.amount)],
        [('Makan', 65000), ('Transport', 30000)],
      );
      expect(
        [
          for (final s in result.shares.first.subs)
            (s.category?.name, s.amount, s.isDirect),
        ],
        [
          ('Dapur', 35000, false),
          ('Kopi', 20000, false),
          ('Makan', 10000, true),
        ],
      );
    });

    test('the same amount: by name', () {
      final result = report(
        expenses: [spent('c4', 5000), spent('c5', 5000), spent('c1', 5000)],
      );
      expect(
        [for (final s in result.shares) s.category?.name],
        ['Makan', 'Tagihan', 'Transport'],
      );
    });

    test('nothing to break down without spending in a sub', () {
      final result = report(expenses: [spent('c1', 10000)]);
      expect(result.shares.single.subs, isEmpty);
    });

    test('a sub alone is broken down', () {
      final result = report(expenses: [spent('c2', 10000)]);
      expect(result.shares.single.category, makan);
      expect(result.shares.single.subs.single.category, kopi);
    });

    test('unknown categories count, so the list adds up to the total', () {
      final result = report(
        expenses: [spent('cX', 7000), spent('cY', 1000), spent('c1', 5000)],
      );
      expect(result.shares.first.category, isNull);
      expect(result.shares.first.amount, 8000);
      expect(result.total, 13000);
      expect(
        result.shares.fold<int>(0, (sum, share) => sum + share.amount),
        result.total,
      );
    });
  });

  test('the trend is six months, also across the turn of the year', () {
    final result = report(
      month: DateTime(2027, 2),
      expenses: [
        spent('c1', 100, DateTime(2026, 9)),
        spent('c2', 200, december),
        spent('c4', 50, december),
        spent('cX', 7, DateTime(2027, 2)),
      ],
    );
    expect(result.trend, [
      (month: DateTime(2026, 9), total: 100),
      (month: DateTime(2026, 10), total: 0),
      (month: DateTime(2026, 11), total: 0),
      (month: DateTime(2026, 12), total: 250),
      (month: DateTime(2027), total: 0),
      (month: DateTime(2027, 2), total: 7),
    ]);
    expect(result.total, 7);
  });

  test('percentages', () {
    expect(percentLabel(1, 3), '33%');
    expect(percentLabel(2, 3), '67%');
    expect(percentLabel(1, 200), '<1%');
    expect(percentLabel(1, 100), '1%');
    expect(percentLabel(1, 40), '3%');
    expect(percentLabel(5, 5), '100%');
    expect(percentLabel(0, 5), '0%');
    expect(percentLabel(0, 0), '0%');
    expect(percentLabel(999999999999999, 999999999999999), '100%');
  });
}
