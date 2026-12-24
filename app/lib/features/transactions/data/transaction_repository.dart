import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../domain/transaction.dart';
import '../domain/transaction_draft.dart';

/// Transaction storage. Every method throws [AppFailure] only. Ranges include
/// `from` and exclude `to`.
abstract class TransactionRepository {
  /// Newest first, each with its lines.
  Future<List<Transaction>> listBetween(DateTime from, DateTime to);

  /// Every transaction with its lines, oldest first. Never a part of them: it
  /// fails when they are not complete.
  Future<List<Transaction>> listAll();

  /// Safe to repeat with the same [id]: the transaction saved earlier gets the
  /// values of [draft], and no second one is added.
  Future<void> create(String id, TransactionDraft draft);

  Future<void> update(String id, TransactionDraft draft);
  Future<void> delete(String id);
}

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => throw UnimplementedError(
    'Override transactionRepositoryProvider in main()',
  ),
);
