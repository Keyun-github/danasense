import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settled.dart';
import '../../reports/application/report_data.dart';
import '../data/budget_repository.dart';
import '../domain/budget.dart';

final budgetActionsProvider = Provider<BudgetActions>(BudgetActions._);

/// Every write to a budget. The report of its month is up to date when a write
/// completes. A rejected write throws `AppFailure` and reloads nothing.
class BudgetActions {
  const BudgetActions._(this._ref);

  final Ref _ref;

  Future<void> save(Budget budget) =>
      _write(budget.month, (repository) => repository.save(budget));

  Future<void> delete(Budget budget) => _write(
    budget.month,
    (repository) => repository.delete(budget.categoryId, budget.month),
  );

  /// Adds the budgets that do not exist yet; all are of one month.
  Future<void> copy(List<Budget> budgets) => _write(
    budgets.first.month,
    (repository) => repository.addMissing(budgets),
  );

  Future<void> _write(
    DateTime month,
    Future<void> Function(BudgetRepository) write,
  ) async {
    await write(_ref.read(budgetRepositoryProvider));
    _ref.invalidate(reportDataProvider);
    await settled(_ref.read(reportDataProvider(month).future));
  }
}
