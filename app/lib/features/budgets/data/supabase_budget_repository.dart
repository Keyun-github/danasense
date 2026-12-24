import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../domain/budget.dart';
import 'budget_repository.dart';

/// RLS limits every query to the signed-in user, whose id the database fills
/// in.
class SupabaseBudgetRepository implements BudgetRepository {
  const SupabaseBudgetRepository(this._client);

  final SupabaseClient _client;

  static const _key = 'user_id,category_id,month';

  static Map<String, Object> _row(Budget budget) => {
    'category_id': budget.categoryId,
    'month': toDbDate(budget.month),
    'amount': budget.amount,
  };

  @override
  Future<List<Budget>> listFor(List<DateTime> months) => guardDb(() async {
    final rows = await _client
        .from('budgets')
        .select('category_id,month,amount')
        .inFilter('month', [for (final month in months) toDbDate(month)]);
    return rows.map(Budget.fromRow).toList();
  });

  @override
  Future<void> save(Budget budget) => guardDb(
    () => _client.from('budgets').upsert(_row(budget), onConflict: _key),
  );

  @override
  Future<void> addMissing(List<Budget> budgets) async {
    if (budgets.isEmpty) return;
    await guardDb(
      () => _client
          .from('budgets')
          .upsert(
            [for (final budget in budgets) _row(budget)],
            onConflict: _key,
            ignoreDuplicates: true,
          ),
    );
  }

  @override
  Future<void> delete(String categoryId, DateTime month) => guardDb(
    () => _client
        .from('budgets')
        .delete()
        .eq('category_id', categoryId)
        .eq('month', toDbDate(month)),
  );
}
