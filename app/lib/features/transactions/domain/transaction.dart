import 'package:freezed_annotation/freezed_annotation.dart';

import '../../categories/domain/category.dart';

part 'transaction.freezed.dart';
part 'transaction.g.dart';

enum TransactionType {
  expense('Pengeluaran', CategoryType.expense),
  income('Pemasukan', CategoryType.income),
  transfer('Pindah dana', null);

  const TransactionType(this.label, this.categoryType);
  final String label;

  /// The categories its lines may use. Null for a transfer, which has no lines.
  final CategoryType? categoryType;
}

@Freezed(toJson: false)
abstract class TransactionLine with _$TransactionLine {
  const factory TransactionLine({
    required String id,
    required String categoryId,
    required String? description,
    required int amount,
    required int sortOrder,
  }) = _TransactionLine;

  factory TransactionLine.fromJson(Map<String, Object?> json) =>
      _$TransactionLineFromJson(json);
}

/// A row of the `transactions` table with its lines, in order.
@Freezed(toJson: false)
abstract class Transaction with _$Transaction {
  const factory Transaction({
    required String id,
    required TransactionType type,
    required String walletId,
    required String? toWalletId,
    required DateTime occurredAt,
    required int totalAmount,
    required String? merchantOrParty,
    required String? note,
    @JsonKey(name: 'transaction_lines') required List<TransactionLine> lines,

    /// The database's `transaction_source`.
    @Default('manual') String source,

    /// For an admin fee: the transfer it belongs to, which takes it along when
    /// it is deleted.
    String? relatedTransactionId,

    /// Printed on a proof. Only read by `listAll`.
    String? referenceNo,
  }) = _Transaction;

  const Transaction._();

  factory Transaction.fromJson(Map<String, Object?> json) =>
      _$TransactionFromJson(json);

  /// A BCA transfer that is not itself a fee.
  bool get mayHaveFee =>
      source == 'bca_transfer' && relatedTransactionId == null;
}
