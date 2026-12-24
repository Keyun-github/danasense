import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../domain/month_report.dart';
import 'report_repository.dart';

/// RLS limits every query to the signed-in user.
class SupabaseReportRepository implements ReportRepository {
  const SupabaseReportRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<CategoryExpense>> expensesByCategory(List<DateTime> months) =>
      guardDb(() async {
        final rows = await _client.rpc<List<dynamic>>(
          'expense_by_category',
          params: {
            'p_bounds': [
              for (final month in [...months, addMonths(months.last, 1)])
                toDbTimestamp(month),
            ],
          },
        );
        return [
          for (final row in rows.cast<Map<String, dynamic>>())
            (
              // Periods count from 1.
              month: months[(row['period'] as int) - 1],
              categoryId: row['category_id'] as String,
              amount: row['amount'] as int,
            ),
        ];
      });
}
