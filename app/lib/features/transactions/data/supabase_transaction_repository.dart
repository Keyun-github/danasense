import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../domain/transaction.dart';
import '../domain/transaction_draft.dart';
import 'transaction_repository.dart';

/// RLS limits every query to the signed-in user.
class SupabaseTransactionRepository implements TransactionRepository {
  const SupabaseTransactionRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Transaction>> listBetween(DateTime from, DateTime to) =>
      guardDb(() async {
        final rows = await _client
            .from('transactions')
            .select(
              'id,type,wallet_id,to_wallet_id,occurred_at,total_amount,'
              'merchant_or_party,note,source,related_transaction_id,'
              'transaction_lines(id,category_id,description,amount,sort_order)',
            )
            .gte('occurred_at', toDbTimestamp(from))
            .lt('occurred_at', toDbTimestamp(to))
            .order('occurred_at')
            .order('created_at')
            .order(
              'sort_order',
              referencedTable: 'transaction_lines',
              ascending: true,
            );
        return rows.map(Transaction.fromJson).toList();
      });

  @override
  Future<int> expenseTotalBetween(DateTime from, DateTime to) => guardDb(
    () async => await _client.rpc<int>(
      'expense_total_between',
      params: {'p_from': toDbTimestamp(from), 'p_to': toDbTimestamp(to)},
    ),
  );

  @override
  Future<void> create(String id, TransactionDraft draft) => guardDb(
    () => _client.rpc<void>(
      'create_transaction_with_lines',
      params: draft.toCreateParams(id),
    ),
  );

  @override
  Future<void> update(String id, TransactionDraft draft) => guardDb(
    () => _client.rpc<void>(
      'update_transaction_with_lines',
      params: draft.toUpdateParams(id),
    ),
  );

  @override
  Future<void> delete(String id) =>
      guardDb(() => _client.from('transactions').delete().eq('id', id));
}
