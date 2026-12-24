import 'package:danasense/core/dates.dart';
import 'package:danasense/features/reports/data/report_repository.dart';
import 'package:danasense/features/reports/domain/month_report.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';

import 'fake_transaction_repository.dart';

/// Adds up the lines of the expenses in [transactions], like the database. It
/// waits on `transactions.holdReads` and throws `transactions.expenseError`.
class FakeReportRepository implements ReportRepository {
  FakeReportRepository(this.transactions);

  final FakeTransactionRepository transactions;

  @override
  Future<List<CategoryExpense>> expensesByCategory(
    List<DateTime> months,
  ) async {
    if (transactions.holdReads case final hold?) await hold.future;
    if (transactions.expenseError case final error?) throw error;
    final sums = <(DateTime, String), int>{};
    for (final t in transactions.stored) {
      final month = monthOf(t.occurredAt);
      if (t.type != TransactionType.expense || !months.contains(month)) {
        continue;
      }
      for (final line in t.lines) {
        sums.update(
          (month, line.categoryId),
          (sum) => sum + line.amount,
          ifAbsent: () => line.amount,
        );
      }
    }
    return [
      for (final MapEntry(key: (month, categoryId), value: amount)
          in sums.entries)
        (month: month, categoryId: categoryId, amount: amount),
    ];
  }
}
