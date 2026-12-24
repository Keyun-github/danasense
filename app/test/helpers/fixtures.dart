import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/wallets/domain/wallet.dart';

Wallet testWallet({
  String id = 'w1',
  String name = 'BCA',
  WalletKind kind = WalletKind.bank,
  bool isPrimary = false,
  bool archived = false,
  int openingBalance = 0,
  DateTime? openingBalanceAt,
  int? balance,
}) => Wallet(
  id: id,
  name: name,
  kind: kind,
  isPrimary: isPrimary,
  archived: archived,
  openingBalance: openingBalance,
  openingBalanceAt: openingBalanceAt ?? DateTime.utc(2026, 12, 1),
  balance: balance ?? openingBalance,
);

Category testCategory({
  String id = 'c1',
  String? parentId,
  String name = 'Makan & Minum',
  CategoryType type = CategoryType.expense,
  String? icon,
  String? color,
  int sortOrder = 0,
  bool archived = false,
}) => Category(
  id: id,
  parentId: parentId,
  name: name,
  type: type,
  icon: icon,
  color: color,
  sortOrder: sortOrder,
  archived: archived,
);

CategoryDraft testCategoryDraft({
  String? id,
  String name = 'Makan & Minum',
  CategoryType type = CategoryType.expense,
  String? parentId,
  int sortOrder = 0,
}) => CategoryDraft(
  id: id,
  name: name,
  type: type,
  parentId: parentId,
  icon: 'category',
  color: '#0B7A75',
  sortOrder: sortOrder,
);

TransactionLine testLine({
  String id = 'l1',
  String categoryId = 'c1',
  String? description,
  int amount = 25000,
  int sortOrder = 0,
}) => TransactionLine(
  id: id,
  categoryId: categoryId,
  description: description,
  amount: amount,
  sortOrder: sortOrder,
);

/// An expense of Rp25.000 at noon on 19 Dec 2026 unless told otherwise. The
/// total follows the lines.
Transaction testTransaction({
  String id = 't1',
  TransactionType type = TransactionType.expense,
  String walletId = 'w1',
  String? toWalletId,
  DateTime? occurredAt,
  int transferAmount = 25000,
  String? merchantOrParty,
  String? note,
  List<TransactionLine>? lines,
  String source = 'manual',
  String? relatedTransactionId,
  String? referenceNo,
}) {
  final isTransfer = type == TransactionType.transfer;
  final all = lines ?? [if (!isTransfer) testLine()];
  return Transaction(
    id: id,
    type: type,
    walletId: walletId,
    toWalletId: toWalletId,
    occurredAt: occurredAt ?? DateTime(2026, 12, 19, 12),
    totalAmount: isTransfer
        ? transferAmount
        : all.fold(0, (sum, line) => sum + line.amount),
    merchantOrParty: merchantOrParty,
    note: note,
    lines: all,
    source: source,
    relatedTransactionId: relatedTransactionId,
    referenceNo: referenceNo,
  );
}
