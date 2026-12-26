import '../core/dates.dart';
import '../features/reports/data/report_repository.dart';
import '../features/reports/domain/month_report.dart';
import '../features/transactions/domain/transaction.dart';
import 'demo_store.dart';

class DemoReportRepository implements ReportRepository {
  const DemoReportRepository(this._store);

  final DemoStore _store;

  @override
  Future<List<CategoryExpense>> expensesByCategory(
    List<DateTime> months,
  ) async {
    final sums = <(DateTime, String), int>{};
    for (final transaction in _store.transactions.values) {
      final month = monthOf(transaction.occurredAt);
      if (transaction.type != TransactionType.expense) continue;
      if (!months.contains(month)) continue;
      for (final line in transaction.lines) {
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
