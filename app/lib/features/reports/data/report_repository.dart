import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../domain/month_report.dart';

/// Sums the database makes. Every method throws [AppFailure] only.
abstract class ReportRepository {
  /// The expenses per category for each of [months], which follow each other,
  /// oldest first. A category without expenses in a month is left out.
  Future<List<CategoryExpense>> expensesByCategory(List<DateTime> months);
}

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) =>
      throw UnimplementedError('Override reportRepositoryProvider in main()'),
);
