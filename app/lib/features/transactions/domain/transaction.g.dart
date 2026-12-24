// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transaction.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TransactionLine _$TransactionLineFromJson(Map<String, dynamic> json) =>
    _TransactionLine(
      id: json['id'] as String,
      categoryId: json['category_id'] as String,
      description: json['description'] as String?,
      amount: (json['amount'] as num).toInt(),
      sortOrder: (json['sort_order'] as num).toInt(),
    );

_Transaction _$TransactionFromJson(Map<String, dynamic> json) => _Transaction(
  id: json['id'] as String,
  type: $enumDecode(_$TransactionTypeEnumMap, json['type']),
  walletId: json['wallet_id'] as String,
  toWalletId: json['to_wallet_id'] as String?,
  occurredAt: DateTime.parse(json['occurred_at'] as String),
  totalAmount: (json['total_amount'] as num).toInt(),
  merchantOrParty: json['merchant_or_party'] as String?,
  note: json['note'] as String?,
  lines: (json['transaction_lines'] as List<dynamic>)
      .map((e) => TransactionLine.fromJson(e as Map<String, dynamic>))
      .toList(),
  source: json['source'] as String? ?? 'manual',
  relatedTransactionId: json['related_transaction_id'] as String?,
  referenceNo: json['reference_no'] as String?,
);

const _$TransactionTypeEnumMap = {
  TransactionType.expense: 'expense',
  TransactionType.income: 'income',
  TransactionType.transfer: 'transfer',
};
