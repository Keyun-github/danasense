import 'package:danasense/demo/demo_store.dart';
import 'package:danasense/demo/demo_wallets.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/wallets/domain/wallet.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';
import 'fails.dart';

void main() {
  late DemoStore store;
  late DemoWalletRepository wallets;

  void use({
    required List<Wallet> all,
    List<Transaction> transactions = const [],
  }) {
    store = DemoStore(wallets: all, transactions: transactions);
    wallets = DemoWalletRepository(store);
  }

  Future<Wallet> read(String id) async =>
      (await wallets.list()).singleWhere((wallet) => wallet.id == id);

  Future<List<String>> primaries() async => [
    for (final wallet in await wallets.list())
      if (wallet.isPrimary) wallet.id,
  ];

  WalletDraft draft({
    String name = 'BCA',
    WalletKind kind = WalletKind.bank,
    int openingBalance = 0,
    DateTime? at,
  }) => WalletDraft(
    name: name,
    kind: kind,
    openingBalance: openingBalance,
    openingBalanceAt: at ?? DateTime(2026, 12),
  );

  test(
    'the balance is the opening balance and everything since its date',
    () async {
      final opened = DateTime(2026, 12, 1, 8);
      use(
        all: [testWallet(openingBalance: 100000, openingBalanceAt: opened)],
        transactions: [
          testTransaction(
            id: 'before',
            occurredAt: DateTime(2026, 12, 1, 7, 59),
            lines: [testLine(amount: 30000)],
          ),
          testTransaction(id: 'at', occurredAt: opened),
          testTransaction(
            id: 'income',
            type: TransactionType.income,
            lines: [testLine(amount: 50000)],
          ),
        ],
      );
      expect((await read('w1')).balance, 125000);
    },
  );

  test(
    'a transfer counts per wallet, each from its own opening date',
    () async {
      use(
        all: [
          testWallet(openingBalanceAt: DateTime(2026, 12)),
          testWallet(id: 'w2', openingBalanceAt: DateTime(2026, 12, 10)),
          testWallet(id: 'w3', openingBalanceAt: DateTime(2026, 12)),
        ],
        transactions: [
          for (final to in ['w2', 'w3'])
            testTransaction(
              id: to,
              type: TransactionType.transfer,
              toWalletId: to,
              transferAmount: 40000,
              occurredAt: DateTime(2026, 12, 5),
            ),
        ],
      );
      expect((await read('w1')).balance, -80000);
      expect((await read('w2')).balance, 0);
      expect((await read('w3')).balance, 40000);
    },
  );

  test('the first wallet becomes primary, the next one does not', () async {
    use(all: []);
    await wallets.create(draft(name: '  BCA '));
    await wallets.create(draft(name: 'GoPay', kind: WalletKind.ewallet));
    final [first, second] = await wallets.list();
    expect((first.name, first.isPrimary), ('BCA', true));
    expect((second.name, second.isPrimary), ('GoPay', false));
    expect(first.id, isNot(second.id));
  });

  test('setPrimary moves the star; exactly one primary is left', () async {
    use(
      all: [
        testWallet(isPrimary: true),
        testWallet(id: 'w2'),
      ],
    );
    await wallets.setPrimary('w2');
    expect(await primaries(), ['w2']);
    await wallets.setPrimary('w2');
    expect(await primaries(), ['w2']);
  });

  test('setPrimary: archived DS102, unknown P0002', () async {
    use(
      all: [
        testWallet(isPrimary: true),
        testWallet(id: 'w2', archived: true),
      ],
    );
    await expectLater(wallets.setPrimary('w2'), fails('DS102'));
    await expectLater(wallets.setPrimary('none'), fails('P0002'));
    expect(await primaries(), ['w1']);
  });

  test('the primary wallet is not archived or deleted: DS102', () async {
    use(
      all: [
        testWallet(isPrimary: true),
        testWallet(id: 'w2'),
      ],
    );
    await expectLater(wallets.setArchived('w1', true), fails('DS102'));
    await expectLater(wallets.delete('w1'), fails('DS102'));
    expect((await read('w1')).archived, isFalse);
  });

  test('a wallet in use is not deleted: 23503', () async {
    use(
      all: [
        for (final id in ['w1', 'w2', 'w3', 'w4'])
          testWallet(id: id, isPrimary: id == 'w4'),
      ],
      transactions: [
        testTransaction(type: TransactionType.transfer, toWalletId: 'w2'),
      ],
    );
    await expectLater(wallets.delete('w1'), fails('23503'));
    await expectLater(wallets.delete('w2'), fails('23503'));
    await wallets.delete('w3');
    expect((await wallets.list()).map((w) => w.id), ['w1', 'w2', 'w4']);
  });

  test('an archived wallet stays in the list, and comes back', () async {
    use(
      all: [
        testWallet(isPrimary: true),
        testWallet(id: 'w2'),
      ],
    );
    await wallets.setArchived('w2', true);
    expect((await read('w2')).archived, isTrue);
    await wallets.setArchived('w2', false);
    expect((await read('w2')).archived, isFalse);
  });

  test('update changes name, kind and opening balance', () async {
    use(all: [testWallet(isPrimary: true)], transactions: [testTransaction()]);
    await wallets.update(
      'w1',
      draft(
        name: ' Tabungan ',
        kind: WalletKind.other,
        openingBalance: 75000,
        at: DateTime(2026, 12, 2, 9, 30, 45),
      ),
    );
    final wallet = await read('w1');
    expect((wallet.name, wallet.kind), ('Tabungan', WalletKind.other));
    expect(wallet.openingBalanceAt, DateTime(2026, 12, 2, 9, 30));
    expect(wallet.openingBalance, 75000);
    expect(wallet.balance, 50000);
    expect(wallet.isPrimary, isTrue);
  });
}
