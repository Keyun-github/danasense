import '../../../core/dates.dart';
import '../../budgets/domain/budget.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_tree.dart';

/// What was spent directly in one category in one month. Sub-categories are not
/// added to their parent yet.
typedef CategoryExpense = ({DateTime month, String categoryId, int amount});

typedef MonthTotal = ({DateTime month, int total});

/// How many months the trend shows, the chosen one included.
const int kTrendMonths = 6;

/// Every number in Laporan, and the month card on Beranda, for one month.
///
/// Expenses are placed in the category tree as it is now, also those of earlier
/// months: when a parent becomes a sub, its spending moves along.
class MonthReport {
  const MonthReport._({
    required this.month,
    required this.total,
    required this.budgeted,
    required this.unbudgeted,
    required this.progress,
    required this.copyable,
    required this.shares,
    required this.trend,
  });

  /// [expenses] are those of the [kTrendMonths] months that end with [month],
  /// [budgets] those of [month] and the month before it.
  factory MonthReport({
    required DateTime month,
    required List<CategoryExpense> expenses,
    required List<Budget> budgets,
    required List<Category> categories,
  }) {
    final previous = addMonths(month, -1);
    final byId = {for (final c in categories) c.id: c};
    String? rootOf(String id) {
      final category = byId[id];
      return category == null ? null : category.parentId ?? category.id;
    }

    // Spending per category itself, and per parent with its subs. Unknown
    // categories come together under null.
    final direct = <String?, int>{};
    final spent = <String?, int>{};
    final previousSpent = <String?, int>{};
    final totals = <DateTime, int>{};
    for (final (month: at, :categoryId, :amount) in expenses) {
      final root = rootOf(categoryId);
      totals.update(at, (sum) => sum + amount, ifAbsent: () => amount);
      if (at == month) {
        final id = root == null ? null : categoryId;
        direct.update(id, (sum) => sum + amount, ifAbsent: () => amount);
        spent.update(root, (sum) => sum + amount, ifAbsent: () => amount);
      } else if (at == previous) {
        previousSpent.update(
          root,
          (sum) => sum + amount,
          ifAbsent: () => amount,
        );
      }
    }

    final budgetOf = {
      for (final budget in budgets)
        if (budget.month == month) budget.categoryId: budget.amount,
    };
    final active = [
      for (final row in activeTree(categories, CategoryType.expense))
        if (row.depth == 0) row.category,
    ];
    final rows = [
      for (final category in [
        ...active,
        for (final c in archivedOf(categories, CategoryType.expense))
          if (c.parentId == null) c,
      ])
        BudgetRow(
          category: category,
          amount: budgetOf[category.id],
          spent: spent[category.id] ?? 0,
          previousSpent: previousSpent[category.id] ?? 0,
        ),
    ];
    final budgeted = [
      for (final row in rows)
        if (row.amount != null) row,
    ];

    return MonthReport._(
      month: month,
      total: totals[month] ?? 0,
      budgeted: budgeted,
      unbudgeted: [
        for (final row in rows)
          if (row.amount == null && (!row.category.archived || row.spent != 0))
            row,
      ],
      progress: budgeted.isEmpty
          ? null
          : BudgetProgress(
              spent: budgeted.fold(0, (sum, row) => sum + row.spent),
              amount: budgeted.fold(0, (sum, row) => sum + row.amount!),
            ),
      copyable: [
        for (final category in active)
          for (final budget in budgets)
            if (budget.month == previous &&
                budget.categoryId == category.id &&
                !budgetOf.containsKey(category.id))
              Budget(
                categoryId: category.id,
                month: month,
                amount: budget.amount,
              ),
      ],
      shares: _sorted([
        for (final MapEntry(key: root, value: amount) in spent.entries)
          if (amount != 0)
            CategoryShare(
              category: byId[root],
              amount: amount,
              subs: root == null ? const [] : _subsOf(root, direct, byId),
            ),
      ]),
      trend: [
        for (var back = kTrendMonths - 1; back >= 0; back--)
          (
            month: addMonths(month, -back),
            total: totals[addMonths(month, -back)] ?? 0,
          ),
      ],
    );
  }

  final DateTime month;

  /// All spending of the month, with or without a budget.
  final int total;

  /// The parent categories with a budget, in the order of Kategori, archived
  /// ones last.
  final List<BudgetRow> budgeted;

  /// The other parent categories; an archived one only when it has spending.
  final List<BudgetRow> unbudgeted;

  /// All budgets of the month together; null without any.
  final BudgetProgress? progress;

  /// The budgets of the month before that this month does not have, ready to be
  /// saved for this month.
  final List<Budget> copyable;

  /// Spending per parent category, largest first.
  final List<CategoryShare> shares;

  /// The totals of [kTrendMonths] months, oldest first, ending with [month].
  final List<MonthTotal> trend;
}

class BudgetProgress {
  const BudgetProgress({required this.spent, required this.amount});

  final int spent;
  final int amount;

  /// Below 0 when more was spent than planned.
  int get remaining => amount - spent;

  bool get isOver => remaining < 0;

  /// How full a bar is, from 0 to 1.
  double get fraction => (spent / amount).clamp(0, 1);
}

/// One parent category in the Budget view.
class BudgetRow {
  const BudgetRow({
    required this.category,
    required this.amount,
    required this.spent,
    required this.previousSpent,
  });

  final Category category;

  /// Null without a budget.
  final int? amount;

  /// Spending of the month and of the month before, subs included.
  final int spent;
  final int previousSpent;

  BudgetProgress? get progress => switch (amount) {
    final amount? => BudgetProgress(spent: spent, amount: amount),
    null => null,
  };

  /// An archived category gets no new budget.
  bool get canEdit => amount != null || !category.archived;
}

/// The part of one category in the spending of a month.
class CategoryShare {
  const CategoryShare({
    required this.category,
    required this.amount,
    this.subs = const [],
    this.isDirect = false,
  });

  /// Null for categories the app does not know (yet).
  final Category? category;
  final int amount;

  /// Largest first. Empty when no sub-category has spending.
  final List<CategoryShare> subs;

  /// Among [subs]: what was spent on the parent category itself.
  final bool isDirect;
}

List<CategoryShare> _subsOf(
  String root,
  Map<String?, int> direct,
  Map<String, Category> byId,
) {
  final subs = [
    for (final MapEntry(key: id, value: amount) in direct.entries)
      if (amount != 0 && byId[id]?.parentId == root)
        CategoryShare(category: byId[id], amount: amount),
  ];
  final own = direct[root] ?? 0;
  if (subs.isEmpty) return const [];
  return _sorted([
    ...subs,
    if (own != 0)
      CategoryShare(category: byId[root], amount: own, isDirect: true),
  ]);
}

List<CategoryShare> _sorted(List<CategoryShare> shares) => shares
  ..sort((a, b) {
    final bySize = b.amount.compareTo(a.amount);
    return bySize != 0
        ? bySize
        : normalizeName(a.category?.name ?? '')
              .compareTo(normalizeName(b.category?.name ?? ''));
  });

/// `42%`, or `<1%` for a little more than nothing. Half a percent rounds up.
String percentLabel(int part, int total) {
  if (part <= 0 || total <= 0) return '0%';
  if (part * 100 < total) return '<1%';
  return '${(part * 200 + total) ~/ (total * 2)}%';
}
