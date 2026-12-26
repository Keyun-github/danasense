import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../core/errors.dart';
import '../features/budgets/domain/budget.dart';
import '../features/categories/domain/category.dart';
import '../features/transactions/domain/transaction.dart';
import '../features/wallets/domain/wallet.dart';

/// Everything the web demo knows, in memory only: it is gone when the page is
/// loaded again. Its repositories share one and keep the rules that the
/// database keeps for the real app.
class DemoStore {
  DemoStore({
    Iterable<Wallet> wallets = const [],
    Iterable<Category> categories = const [],
    Iterable<Transaction> transactions = const [],
    Iterable<Budget> budgets = const [],
    this.adminFeeCategoryId,
  }) : wallets = {for (final wallet in wallets) wallet.id: wallet},
       categories = {for (final category in categories) category.id: category},
       transactions = {for (final item in transactions) item.id: item},
       budgets = {
         for (final budget in budgets)
           (budget.categoryId, budget.month): budget,
       };

  /// By id. The `balance` in here is not used: see [walletsWithBalance].
  final Map<String, Wallet> wallets;

  /// By id.
  final Map<String, Category> categories;

  /// By id, in the order they were recorded.
  final Map<String, Transaction> transactions;
  final Map<(String categoryId, DateTime month), Budget> budgets;

  /// The category of the last admin fee (decision D2).
  String? adminFeeCategoryId;

  List<Wallet> walletsWithBalance() => [
    for (final wallet in wallets.values)
      wallet.copyWith(
        balance: transactions.values.fold(
          wallet.openingBalance,
          (balance, transaction) => balance + _effect(transaction, wallet),
        ),
      ),
  ];

  /// What [transaction] does to the balance of [wallet]. Nothing when it is
  /// older than the opening balance, which already includes it.
  static int _effect(Transaction transaction, Wallet wallet) {
    if (transaction.occurredAt.isBefore(wallet.openingBalanceAt)) return 0;
    final amount = transaction.totalAmount;
    return switch (transaction.type) {
      TransactionType.income => transaction.walletId == wallet.id ? amount : 0,
      TransactionType.expense =>
        transaction.walletId == wallet.id ? -amount : 0,
      TransactionType.transfer =>
        (transaction.toWalletId == wallet.id ? amount : 0) -
            (transaction.walletId == wallet.id ? amount : 0),
    };
  }
}

/// Refuses like the database does, with the text the app has for [code].
Never breakRule(String code) =>
    throw AppFailure.from(PostgrestException(message: '', code: code));
