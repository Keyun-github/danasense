import 'package:danasense/core/dates.dart';
import 'package:danasense/features/wallets/domain/wallet.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';

void main() {
  test('reads a v_wallet_balances row', () {
    final wallet = Wallet.fromJson({
      'wallet_id': 'w1',
      'name': 'BCA',
      'kind': 'ewallet',
      'is_primary': true,
      'archived': false,
      'opening_balance': 1500000,
      'opening_balance_at': '2026-12-19T07:30:00+00:00',
      'balance': -25000,
    });

    expect(wallet.id, 'w1');
    expect(wallet.kind, WalletKind.ewallet);
    expect(wallet.isPrimary, isTrue);
    expect(wallet.openingBalance, 1500000);
    expect(wallet.openingBalanceAt, DateTime.utc(2026, 12, 19, 7, 30));
    expect(wallet.balance, -25000);
  });

  test('a draft row is trimmed, in minutes, and never sets is_primary', () {
    final row = WalletDraft(
      name: '  BCA  ',
      kind: WalletKind.bank,
      openingBalance: 0,
      openingBalanceAt: DateTime(2026, 12, 19, 14, 30, 59),
    ).toRow();

    expect(row, {
      'name': 'BCA',
      'kind': 'bank',
      'opening_balance': 0,
      'opening_balance_at': toDbTimestamp(DateTime(2026, 12, 19, 14, 30)),
    });
  });

  test('sortedWallets: primary first, then by name ignoring case', () {
    final names = sortedWallets([
      testWallet(id: 'w1', name: 'jago'),
      testWallet(id: 'w2', name: 'GoPay'),
      testWallet(id: 'w3', name: 'Tunai', isPrimary: true),
      testWallet(id: 'w4', name: 'bca'),
    ]).map((w) => w.name);

    expect(names, ['Tunai', 'bca', 'GoPay', 'jago']);
  });

  test('kinds have Indonesian labels', () {
    expect(WalletKind.values.map((k) => k.label), [
      'Bank',
      'E-wallet',
      'Tunai',
      'Lainnya',
    ]);
  });
}
