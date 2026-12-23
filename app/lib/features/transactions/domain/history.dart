import '../../../core/dates.dart';
import '../../../core/money.dart';
import '../../categories/domain/category.dart';
import '../../wallets/domain/wallet.dart';
import 'transaction.dart';

/// What Riwayat is narrowed down to. Null means everything.
class HistoryFilter {
  const HistoryFilter({this.walletId, this.categoryId});

  final String? walletId;
  final String? categoryId;

  bool get isEmpty => walletId == null && categoryId == null;
}

/// A wallet matches as source or destination. A parent category includes its
/// subs, and one matching line is enough. Transfers have no category.
List<Transaction> filterTransactions(
  List<Transaction> all,
  HistoryFilter filter,
  List<Category> categories,
) {
  final HistoryFilter(:walletId, :categoryId) = filter;
  final categoryIds = {
    categoryId,
    for (final c in categories)
      if (categoryId != null && c.parentId == categoryId) c.id,
  };
  return [
    for (final t in all)
      if ((walletId == null ||
              t.walletId == walletId ||
              t.toWalletId == walletId) &&
          (categoryId == null ||
              t.lines.any((line) => categoryIds.contains(line.categoryId))))
        t,
  ];
}

/// Splits a list that is sorted newest first by device-local day.
List<({DateTime day, List<Transaction> items})> groupByDay(
  List<Transaction> newestFirst,
) {
  final days = <({DateTime day, List<Transaction> items})>[];
  for (final t in newestFirst) {
    final day = dayOf(t.occurredAt);
    if (days.isEmpty || days.last.day != day) days.add((day: day, items: []));
    days.last.items.add(t);
  }
  return days;
}

/// The texts of one row in Riwayat. [subtitle] is the category, or null when
/// the title already says it. [wallet] goes under the amount; a transfer has
/// none because its title already names both wallets.
({String title, String? subtitle, String amount, String? wallet})
describeTransaction(
  Transaction t, {
  required List<Wallet> wallets,
  required List<Category> categories,
}) {
  String walletName(String? id) =>
      wallets.where((w) => w.id == id).firstOrNull?.name ?? '-';
  final amount = formatRupiah(t.totalAmount);

  if (t.type == TransactionType.transfer) {
    return (
      title: '${walletName(t.walletId)} → ${walletName(t.toWalletId)}',
      subtitle: t.type.label,
      amount: amount,
      wallet: null,
    );
  }

  final ids = {for (final line in t.lines) line.categoryId};
  final category = ids.length > 1
      ? 'Beberapa kategori'
      : categories.where((c) => ids.contains(c.id)).firstOrNull?.name ?? '-';
  final title =
      t.merchantOrParty ?? t.lines.firstOrNull?.description ?? category;
  return (
    title: title,
    subtitle: title == category ? null : category,
    // U+2212, as wide as the plus.
    amount: '${t.type == TransactionType.expense ? '\u2212' : '+'}$amount',
    wallet: walletName(t.walletId),
  );
}
