import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/dates.dart';

part 'wallet.freezed.dart';
part 'wallet.g.dart';

enum WalletKind {
  bank('Bank'),
  ewallet('E-wallet'),
  cash('Tunai'),
  other('Lainnya');

  const WalletKind(this.label);
  final String label;
}

/// A row of the `v_wallet_balances` view.
@Freezed(toJson: false)
abstract class Wallet with _$Wallet {
  const factory Wallet({
    @JsonKey(name: 'wallet_id') required String id,
    required String name,
    required WalletKind kind,
    required bool isPrimary,
    required bool archived,
    required int openingBalance,
    required DateTime openingBalanceAt,
    required int balance,
  }) = _Wallet;

  factory Wallet.fromJson(Map<String, Object?> json) => _$WalletFromJson(json);
}

/// What the user fills in. The primary wallet is never written here; it only
/// changes through the `set_primary_wallet` RPC.
@Freezed(toJson: false, fromJson: false)
abstract class WalletDraft with _$WalletDraft {
  const factory WalletDraft({
    required String name,
    required WalletKind kind,
    required int openingBalance,
    required DateTime openingBalanceAt,
  }) = _WalletDraft;

  const WalletDraft._();

  Map<String, Object?> toRow() => {
    'name': name.trim(),
    'kind': kind.name,
    'opening_balance': openingBalance,
    'opening_balance_at': toDbTimestamp(truncateToMinute(openingBalanceAt)),
  };
}

/// The primary wallet first, then by name ignoring case.
List<Wallet> sortedWallets(Iterable<Wallet> wallets) => [...wallets]
  ..sort(
    (a, b) => a.isPrimary != b.isPrimary
        ? (a.isPrimary ? -1 : 1)
        : a.name.toLowerCase().compareTo(b.name.toLowerCase()),
  );
