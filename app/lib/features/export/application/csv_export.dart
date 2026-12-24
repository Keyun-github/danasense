import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/dates.dart';
import '../../../core/errors.dart';
import '../../auth/application/current_user.dart';
import '../../categories/data/category_repository.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../wallets/data/wallet_repository.dart';
import '../data/file_saver.dart';
import '../domain/transactions_csv.dart';

final csvExportProvider = Provider<CsvExport>(CsvExport._);

/// Saves every transaction as one CSV file.
class CsvExport {
  const CsvExport._(this._ref);

  final Ref _ref;

  /// The number of transactions written; 0 when there are none. Null when the
  /// user picked no place, or is no longer the one who started it. Throws
  /// [AppFailure] only.
  Future<int?> run() async {
    final user = _ref.read(currentUserIdProvider);
    bool sameUser() => _ref.read(currentUserIdProvider) == user;

    final int count;
    final String csv;
    try {
      final transactions = await _ref
          .read(transactionRepositoryProvider)
          .listAll();
      // Only now, so that every wallet and category in use has its name.
      final wallets = await _ref.read(walletRepositoryProvider).list();
      final categories = await _ref.read(categoryRepositoryProvider).list();
      count = transactions.length;
      csv = transactionsCsv(
        transactions: transactions,
        wallets: wallets,
        categories: categories,
      );
    } on AppFailure {
      if (!sameUser()) return null;
      rethrow;
    }
    if (!sameUser()) return null;
    if (count == 0) return 0;

    final today = toDbDate(_ref.read(clockProvider)());
    final saved = await _ref
        .read(fileSaverProvider)
        .save('danasense-$today.csv', utf8.encode(csv));
    return saved ? count : null;
  }
}
