import '../../categories/domain/category.dart';
import '../../categories/domain/category_tree.dart';
import '../../wallets/domain/wallet.dart';
import 'transaction.dart';
import 'transaction_draft.dart';

/// Wallets the form offers, the primary one first. Archived wallets cannot be
/// chosen, except [keepId]: the one an existing transaction already uses.
List<Wallet> walletOptions(
  List<Wallet> all, {
  String? keepId,
  String? exceptId,
}) => sortedWallets(
  all.where((w) => (!w.archived || w.id == keepId) && w.id != exceptId),
);

/// The active categories of [type] as a tree, then the archived ones among
/// [keepIds]: those an existing transaction already uses.
List<CategoryRow> categoryOptions(
  List<Category> all,
  CategoryType type, {
  Set<String> keepIds = const {},
}) => [
  ...activeTree(all, type),
  for (final category in archivedOf(all, type))
    if (keepIds.contains(category.id))
      CategoryRow(category, depth: 0, isFirst: true, isLast: true),
];

/// The chosen wallets whose balance ignores [draft], because it is dated before
/// their opening balance. The database applies the same rule.
List<Wallet> walletsNotAffected(TransactionDraft draft, List<Wallet> all) {
  final chosen = [
    draft.walletId,
    if (draft.type == TransactionType.transfer) draft.toWalletId,
  ];
  return [
    for (final id in chosen)
      for (final wallet in all)
        if (wallet.id == id &&
            draft.occurredAt.isBefore(wallet.openingBalanceAt))
          wallet,
  ];
}
