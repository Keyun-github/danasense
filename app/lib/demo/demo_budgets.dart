import '../features/budgets/data/budget_repository.dart';
import '../features/budgets/domain/budget.dart';
import '../features/categories/domain/category.dart';
import 'demo_store.dart';

class DemoBudgetRepository implements BudgetRepository {
  const DemoBudgetRepository(this._store);

  final DemoStore _store;

  @override
  Future<List<Budget>> listFor(List<DateTime> months) async => [
    for (final budget in _store.budgets.values)
      if (months.contains(budget.month)) budget,
  ];

  @override
  Future<void> save(Budget budget) async {
    _check(budget);
    _store.budgets[(budget.categoryId, budget.month)] = budget;
  }

  @override
  Future<void> addMissing(List<Budget> budgets) async {
    budgets.forEach(_check);
    for (final budget in budgets) {
      _store.budgets.putIfAbsent((
        budget.categoryId,
        budget.month,
      ), () => budget);
    }
  }

  @override
  Future<void> delete(String categoryId, DateTime month) async =>
      _store.budgets.remove((categoryId, month));

  void _check(Budget budget) {
    final category = _store.categories[budget.categoryId] ?? breakRule('P0002');
    if (category.type != CategoryType.expense || category.parentId != null) {
      breakRule('DS501');
    }
    if (category.archived &&
        !_store.budgets.containsKey((budget.categoryId, budget.month))) {
      breakRule('DS502');
    }
  }
}
