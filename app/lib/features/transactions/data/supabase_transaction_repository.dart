import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../domain/transaction.dart';
import '../domain/transaction_draft.dart';
import 'transaction_repository.dart';

const _columns =
    'id,type,wallet_id,to_wallet_id,occurred_at,total_amount,'
    'merchant_or_party,note,source,related_transaction_id,'
    'transaction_lines(id,category_id,description,amount,sort_order)';

/// RLS limits every query to the signed-in user.
class SupabaseTransactionRepository implements TransactionRepository {
  /// [pageSize] and [pageTimeout] are for [listAll] and can be replaced in a
  /// test.
  const SupabaseTransactionRepository(
    this._client, {
    this._pageSize = 500,
    this._pageTimeout = const Duration(seconds: 30),
  });

  final SupabaseClient _client;
  final int _pageSize;
  final Duration _pageTimeout;

  @override
  Future<List<Transaction>> listBetween(DateTime from, DateTime to) =>
      guardDb(() async {
        final rows = await _client
            .from('transactions')
            .select(_columns)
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
  Future<List<Transaction>> listAll() => guardDb(() async {
    final first = await _page(null)
        .count(CountOption.exact)
        .timeout(_pageTimeout);
    final all = first.data.map(Transaction.fromJson).toList();
    // The server may send fewer rows than asked, so a short page is not the end.
    while (all.length < first.count) {
      final rows = await _page(all.lastOrNull?.id).timeout(_pageTimeout);
      if (rows.isEmpty) break;
      all.addAll(rows.map(Transaction.fromJson));
    }
    if (all.length != first.count || !all.every(_hasAllLines)) {
      throw changedWhileReading;
    }
    return all..sort((a, b) {
      final byTime = a.occurredAt.compareTo(b.occurredAt);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
  });

  /// The transactions after [lastId], by ID. Pages by row number would shift, and
  /// skip a transaction, when another phone deletes one meanwhile.
  PostgrestTransformBuilder<PostgrestList> _page(String? lastId) {
    final query = _client.from('transactions').select('$_columns,reference_no');
    return (lastId == null ? query : query.gt('id', lastId))
        .order('id', ascending: true)
        .order(
          'sort_order',
          referencedTable: 'transaction_lines',
          ascending: true,
        )
        .limit(_pageSize);
  }

  static bool _hasAllLines(Transaction transaction) =>
      transaction.type == TransactionType.transfer ||
      transaction.lines.fold(0, (sum, line) => sum + line.amount) ==
          transaction.totalAmount;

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
