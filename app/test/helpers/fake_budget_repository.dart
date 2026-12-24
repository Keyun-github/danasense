import 'dart:async';

import 'package:danasense/core/dates.dart';
import 'package:danasense/core/errors.dart';
import 'package:danasense/features/budgets/data/budget_repository.dart';
import 'package:danasense/features/budgets/domain/budget.dart';

/// In-memory [BudgetRepository] that records every write.
class FakeBudgetRepository implements BudgetRepository {
  FakeBudgetRepository({List<Budget> initial = const []})
    : stored = [...initial];

  List<Budget> stored;

  /// Every write, in order, e.g. `save:c1:2026-12-01:100000`, `copy:2` or
  /// `delete:c1:2026-12-01`.
  final List<String> calls = [];

  /// The next write throws this once.
  AppFailure? failNext;

  /// The next write is saved, but its reply never arrives.
  bool loseNextReply = false;

  /// [listFor] throws this while it is set.
  AppFailure? listError;

  /// Writes wait on this while it is set.
  Completer<void>? hold;

  Future<void> _write(String call, void Function() save) async {
    calls.add(call);
    if (hold != null) await hold!.future;
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
    save();
    if (loseNextReply) {
      loseNextReply = false;
      throw const AppFailure('Tidak ada koneksi internet. Coba lagi.');
    }
  }

  static bool _same(Budget a, String categoryId, DateTime month) =>
      a.categoryId == categoryId && a.month == month;

  @override
  Future<List<Budget>> listFor(List<DateTime> months) async {
    if (listError != null) throw listError!;
    return [
      for (final budget in stored)
        if (months.contains(budget.month)) budget,
    ];
  }

  @override
  Future<void> save(Budget budget) => _write(
    'save:${budget.categoryId}:${toDbDate(budget.month)}:${budget.amount}',
    () => stored = [
      for (final b in stored)
        if (!_same(b, budget.categoryId, budget.month)) b,
      budget,
    ],
  );

  @override
  Future<void> addMissing(List<Budget> budgets) => _write(
    'copy:${budgets.length}',
    () => stored = [
      ...stored,
      for (final budget in budgets)
        if (!stored.any((b) => _same(b, budget.categoryId, budget.month)))
          budget,
    ],
  );

  @override
  Future<void> delete(String categoryId, DateTime month) => _write(
    'delete:$categoryId:${toDbDate(month)}',
    () => stored = [
      for (final b in stored)
        if (!_same(b, categoryId, month)) b,
    ],
  );
}
