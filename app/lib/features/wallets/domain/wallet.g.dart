// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Wallet _$WalletFromJson(Map<String, dynamic> json) => _Wallet(
  id: json['wallet_id'] as String,
  name: json['name'] as String,
  kind: $enumDecode(_$WalletKindEnumMap, json['kind']),
  isPrimary: json['is_primary'] as bool,
  archived: json['archived'] as bool,
  openingBalance: (json['opening_balance'] as num).toInt(),
  openingBalanceAt: DateTime.parse(json['opening_balance_at'] as String),
  balance: (json['balance'] as num).toInt(),
);

const _$WalletKindEnumMap = {
  WalletKind.bank: 'bank',
  WalletKind.ewallet: 'ewallet',
  WalletKind.cash: 'cash',
  WalletKind.other: 'other',
};
