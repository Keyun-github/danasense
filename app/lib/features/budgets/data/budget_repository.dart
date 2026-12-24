import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../domain/budget.dart';

/// Budget storage: at most one per category and month. Every method throws
/// [AppFailure] only, and is safe to repeat.
abstract class BudgetRepository {
  Future<List<Budget>> listFor(List<DateTime> months);

  /// Adds [budget], or replaces the amount of the one that exists.
  Future<void> save(Budget budget);

  /// Adds the ones that do not exist yet and never changes the others.
  Future<void> addMissing(List<Budget> budgets);

  Future<void> delete(String categoryId, DateTime month);
}

final budgetRepositoryProvider = Provider<BudgetRepository>(
  (ref) =>
      throw UnimplementedError('Override budgetRepositoryProvider in main()'),
);
