import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/transactions/domain/history.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';

void main() {
  final wallets = [testWallet(id: 'bca'), testWallet(id: 'go', name: 'GoPay')];
  final categories = [
    testCategory(id: 'makan', name: 'Makan'),
    testCategory(id: 'kopi', parentId: 'makan', name: 'Jajan & kopi'),
    testCategory(id: 'dapur', parentId: 'makan', name: 'Belanja dapur'),
    testCategory(id: 'bensin', name: 'Bensin'),
    testCategory(id: 'gaji', name: 'Gaji', type: CategoryType.income),
  ];

  Transaction spend(
    String id,
    List<String> categoryIds, {
    String wallet = 'bca',
  }) => testTransaction(
    id: id,
    walletId: wallet,
    lines: [for (final c in categoryIds) testLine(id: c, categoryId: c)],
  );
  final transfer = testTransaction(
    id: 'pindah',
    type: TransactionType.transfer,
    walletId: 'bca',
    toWalletId: 'go',
    transferAmount: 50000,
  );

  group('filterTransactions', () {
    final all = [
      spend('makan', ['makan']),
      spend('kopi', ['kopi'], wallet: 'go'),
      spend('campur', ['bensin', 'dapur']),
      spend('bensin', ['bensin']),
      transfer,
    ];
    List<String> ids({String? walletId, String? categoryId}) => [
      for (final t in filterTransactions(
        all,
        HistoryFilter(walletId: walletId, categoryId: categoryId),
        categories,
      ))
        t.id,
    ];

    test('no filter keeps everything in order', () {
      expect(const HistoryFilter().isEmpty, isTrue);
      expect(ids(), ['makan', 'kopi', 'campur', 'bensin', 'pindah']);
    });

    test('a wallet matches as source and as destination', () {
      expect(const HistoryFilter(walletId: 'go').isEmpty, isFalse);
      expect(ids(walletId: 'go'), ['kopi', 'pindah']);
      expect(ids(walletId: 'bca'), ['makan', 'campur', 'bensin', 'pindah']);
    });

    test('a parent includes its subs; transfers drop out', () {
      expect(const HistoryFilter(categoryId: 'makan').isEmpty, isFalse);
      expect(ids(categoryId: 'makan'), ['makan', 'kopi', 'campur']);
    });

    test('a sub leaves out its parent and siblings', () {
      expect(ids(categoryId: 'kopi'), ['kopi']);
    });

    test('both filters must match', () {
      expect(ids(walletId: 'bca', categoryId: 'makan'), ['makan', 'campur']);
    });
  });

  test('groupByDay splits at local midnight and keeps the order', () {
    Transaction at(String id, DateTime time) =>
        testTransaction(id: id, occurredAt: time);
    final days = groupByDay([
      at('a', DateTime(2026, 12, 19, 20)),
      // The same local day, stored as UTC.
      at('b', DateTime(2026, 12, 19).toUtc()),
      at('c', DateTime(2026, 12, 18, 23, 59)),
    ]);
    expect(
      [
        for (final (:day, :items) in days)
          (day, items.map((t) => t.id).join(',')),
      ],
      [(DateTime(2026, 12, 19), 'a,b'), (DateTime(2026, 12, 18), 'c')],
    );
    expect(groupByDay(const []), isEmpty);
  });

  group('describeTransaction', () {
    (String, String?, String, String?) describe(Transaction t) {
      final (:title, :subtitle, :amount, :wallet) = describeTransaction(
        t,
        wallets: wallets,
        categories: categories,
      );
      return (title, subtitle, amount, wallet);
    }

    Transaction expense({String? merchant, String? description}) =>
        testTransaction(
          walletId: 'bca',
          merchantOrParty: merchant,
          lines: [testLine(categoryId: 'kopi', description: description)],
        );

    test('expense: merchant, else description, else category', () {
      const subtitle = 'Jajan & kopi';
      // U+2212, not a hyphen.
      const amount = '\u2212Rp25.000';
      expect(describe(expense(merchant: 'Kopi Tuku', description: 'Es')), (
        'Kopi Tuku',
        subtitle,
        amount,
        'BCA',
      ));
      expect(describe(expense(description: 'Es kopi')), (
        'Es kopi',
        subtitle,
        amount,
        'BCA',
      ));
      // The category is the title then, so it is not said twice.
      expect(describe(expense()), (subtitle, null, amount, 'BCA'));
    });

    test('income', () {
      expect(
        describe(
          testTransaction(
            type: TransactionType.income,
            walletId: 'bca',
            merchantOrParty: 'PT Maju',
            lines: [testLine(categoryId: 'gaji', amount: 5000000)],
          ),
        ),
        ('PT Maju', 'Gaji', '+Rp5.000.000', 'BCA'),
      );
    });

    test('transfer', () {
      expect(describe(transfer), (
        'BCA → GoPay',
        'Pindah dana',
        'Rp50.000',
        null,
      ));
    });

    test('lines in several categories', () {
      expect(describe(spend('t', ['kopi', 'bensin'])), (
        'Beberapa kategori',
        null,
        '\u2212Rp50.000',
        'BCA',
      ));
    });

    test('several lines in one category', () {
      expect(describe(spend('t', ['kopi', 'kopi'])), (
        'Jajan & kopi',
        null,
        '\u2212Rp50.000',
        'BCA',
      ));
    });
  });
}
