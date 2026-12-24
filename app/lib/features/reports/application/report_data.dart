import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/dates.dart';
import '../../auth/application/current_user.dart';
import '../../budgets/data/budget_repository.dart';
import '../../budgets/domain/budget.dart';
import '../data/report_repository.dart';
import '../domain/month_report.dart';

/// The month of today. It is reloaded with the reports, so that a refresh after
/// midnight moves on to the new month.
final currentMonthProvider = Provider.autoDispose<DateTime>(
  (ref) => monthOf(ref.watch(clockProvider)()),
);

/// What a [MonthReport] is made of, except the categories.
typedef ReportData = ({
  DateTime month,
  List<CategoryExpense> expenses,
  List<Budget> budgets,
});

/// The expenses and budgets of a month and what it is compared with. Beranda
/// and Laporan both read this, so they never show different numbers. Each month
/// has its own state, so one that is still loading never shows another one.
final reportDataProvider = FutureProvider.autoDispose
    .family<ReportData, DateTime>((ref, month) async {
      final reports = ref.watch(reportRepositoryProvider);
      final stored = ref.watch(budgetRepositoryProvider);
      if (ref.watch(currentUserIdProvider) == null) {
        return (
          month: month,
          expenses: const <CategoryExpense>[],
          budgets: const <Budget>[],
        );
      }
      final expenses = reports.expensesByCategory([
        for (var back = kTrendMonths - 1; back >= 0; back--)
          addMonths(month, -back),
      ]);
      final budgets = stored.listFor([addMonths(month, -1), month]);
      await Future.wait([expenses, budgets]);
      return (month: month, expenses: await expenses, budgets: await budgets);
    });
