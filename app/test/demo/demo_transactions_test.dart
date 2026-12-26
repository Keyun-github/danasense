import 'package:danasense/demo/demo_reports.dart';
import 'package:danasense/demo/demo_store.dart';
import 'package:danasense/demo/demo_transactions.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/transactions/domain/transaction_draft.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';
import 'fails.dart';

void main() {
  late DemoStore store;
  late DemoTransactionRepository transactions;

  void use(List<Transaction> all) {
    store = DemoStore(
      wallets: [
        testWallet(isPrimary: true),
        testWallet(id: 'w2', name: 'GoPay'),
        testWallet(id: 'old', name: 'Lama', archived: true),
      ],
      categories: [
        testCategory(),
        testCategory(id: 'c2', name: 'Belanja'),
        testCategory(id: 'pay', name: 'Gaji', type: CategoryType.income),
        testCategory(id: 'gone', name: 'Lama', archived: true),
      ],
      transactions: all,
    );
    transactions = DemoTransactionRepository(store);
  }

  setUp(() => use([]));

  TransactionDraft expense({
    String walletId = 'w1',
    List<LineDraft> lines = const [LineDraft(categoryId: 'c1', amount: 25000)],
    DateTime? at,
    String merchant = '',
    String note = '',
  }) => TransactionDraft(
    type: TransactionType.expense,
    walletId: walletId,
    occurredAt: at ?? DateTime(2026, 12, 19, 12),
    lines: lines,
    merchant: merchant,
    note: note,
  );

  TransactionDraft transfer({
    String from = 'w1',
    String to = 'w2',
    int? amount = 50000,
    List<LineDraft> lines = const [],
  }) => TransactionDraft(
    type: TransactionType.transfer,
    walletId: from,
    toWalletId: to,
    occurredAt: DateTime(2026, 12, 19, 12),
    transferAmount: amount,
    lines: lines,
    merchant: 'dari tab lain',
  );

  Future<List<String>> ids() async => [
    for (final transaction in await transactions.listAll()) transaction.id,
  ];

  group('reading', () {
    test('listBetween: from is in, to is out; newest first, then last recorded '
        'first', () async {
      use([
        testTransaction(id: 'nov', occurredAt: DateTime(2026, 11, 30, 23, 59)),
        testTransaction(id: 'first', occurredAt: DateTime(2026, 12)),
        testTransaction(id: 'a'),
        testTransaction(id: 'b'),
        testTransaction(id: 'late', occurredAt: DateTime(2026, 12, 31, 23)),
        testTransaction(id: 'jan', occurredAt: DateTime(2027)),
      ]);
      final december = await transactions.listBetween(
        DateTime(2026, 12),
        DateTime(2027),
      );
      expect(december.map((t) => t.id), ['late', 'b', 'a', 'first']);
    });

    test('listAll: oldest first, then by id', () async {
      use([
        testTransaction(id: 'b'),
        testTransaction(id: 'c', occurredAt: DateTime(2026, 12, 1)),
        testTransaction(id: 'a'),
      ]);
      expect(await ids(), ['c', 'a', 'b']);
    });
  });

  group('create', () {
    test('stores lines, trimmed text and source manual', () async {
      await transactions.create(
        't1',
        expense(
          merchant: ' Warung ',
          note: '   ',
          lines: const [
            LineDraft(categoryId: 'c1', amount: 20000, description: ' Nasi '),
            LineDraft(categoryId: 'c2', amount: 5000, description: ' '),
          ],
        ),
      );
      final saved = store.transactions['t1']!;
      expect(saved.totalAmount, 25000);
      expect((saved.merchantOrParty, saved.note), ('Warung', null));
      expect(saved.source, 'manual');
      expect(
        [
          for (final line in saved.lines)
            (line.categoryId, line.amount, line.description, line.sortOrder),
        ],
        [('c1', 20000, 'Nasi', 0), ('c2', 5000, null, 1)],
      );
      expect(saved.lines.first.id, isNot(saved.lines.last.id));
    });

    test('again with the same id changes it and adds none', () async {
      await transactions.create('t1', expense());
      await transactions.create('t2', expense());
      await transactions.create(
        't1',
        expense(lines: const [LineDraft(categoryId: 'c1', amount: 30000)]),
      );
      expect(store.transactions.keys, ['t1', 't2']);
      expect(store.transactions['t1']!.totalAmount, 30000);
    });

    test('again with another type: DS304', () async {
      await transactions.create('t1', expense());
      await expectLater(transactions.create('t1', transfer()), fails('DS304'));
      expect(store.transactions['t1']!.type, TransactionType.expense);
    });

    test('a transfer has both wallets, no lines and no merchant', () async {
      await transactions.create(
        't1',
        transfer(lines: const [LineDraft(categoryId: 'c1', amount: 1)]),
      );
      final saved = store.transactions['t1']!;
      expect((saved.walletId, saved.toWalletId), ('w1', 'w2'));
      expect(saved.totalAmount, 50000);
      expect(saved.lines, isEmpty);
      expect(saved.merchantOrParty, isNull);
    });

    test('no lines DS301, an amount of 0 DS303', () async {
      await expectLater(
        transactions.create('t1', expense(lines: const [])),
        fails('DS301'),
      );
      await expectLater(
        transactions.create(
          't1',
          expense(lines: const [LineDraft(categoryId: 'c1', amount: 0)]),
        ),
        fails('DS303'),
      );
      await expectLater(
        transactions.create('t1', transfer(amount: 0)),
        fails('DS303'),
      );
      expect(store.transactions, isEmpty);
    });

    test('a category of the other type: DS203', () async {
      await expectLater(
        transactions.create(
          't1',
          expense(lines: const [LineDraft(categoryId: 'pay', amount: 1)]),
        ),
        fails('DS203'),
      );
      expect(store.transactions, isEmpty);
    });
  });

  group('what is archived', () {
    const goneLine = [LineDraft(categoryId: 'gone', amount: 25000)];

    test('cannot be newly chosen: DS101, DS202', () async {
      await expectLater(
        transactions.create('t1', expense(walletId: 'old')),
        fails('DS101'),
      );
      await expectLater(
        transactions.create('t1', transfer(to: 'old')),
        fails('DS101'),
      );
      await expectLater(
        transactions.create('t1', expense(lines: goneLine)),
        fails('DS202'),
      );
      expect(store.transactions, isEmpty);

      await transactions.create('t1', expense());
      await expectLater(
        transactions.update('t1', expense(walletId: 'old')),
        fails('DS101'),
      );
      await expectLater(
        transactions.update('t1', expense(lines: goneLine)),
        fails('DS202'),
      );
      expect(store.transactions['t1']!.walletId, 'w1');
      expect(store.transactions['t1']!.lines.single.categoryId, 'c1');
    });

    test('may stay on a transaction that has it', () async {
      use([
        testTransaction(
          walletId: 'old',
          lines: [testLine(categoryId: 'gone')],
        ),
      ]);
      await transactions.update(
        't1',
        expense(walletId: 'old', lines: goneLine, note: 'Baru'),
      );
      expect(store.transactions['t1']!.note, 'Baru');
    });
  });

  group('update and delete', () {
    test('update keeps source, reference and the transfer it is for', () async {
      use([
        testTransaction(
          source: 'qris',
          referenceNo: 'R1',
          relatedTransactionId: 'x',
        ),
      ]);
      await transactions.update(
        't1',
        expense(lines: const [LineDraft(categoryId: 'c2', amount: 9000)]),
      );
      final saved = store.transactions['t1']!;
      expect(saved.totalAmount, 9000);
      expect(
        (saved.source, saved.referenceNo, saved.relatedTransactionId),
        ('qris', 'R1', 'x'),
      );
    });

    test('update of an unknown id: P0002', () async {
      await expectLater(transactions.update('none', expense()), fails('P0002'));
      expect(store.transactions, isEmpty);
    });

    test('deleting a transfer deletes its admin fee', () async {
      use([
        testTransaction(type: TransactionType.transfer, toWalletId: 'w2'),
        testTransaction(id: 'fee', relatedTransactionId: 't1'),
        testTransaction(id: 'other'),
      ]);
      await transactions.delete('t1');
      expect(await ids(), ['other']);
    });

    test('deleting the fee keeps the transfer', () async {
      use([
        testTransaction(type: TransactionType.transfer, toWalletId: 'w2'),
        testTransaction(id: 'fee', relatedTransactionId: 't1'),
      ]);
      await transactions.delete('fee');
      expect(await ids(), ['t1']);
    });
  });

  test(
    'expensesByCategory adds up lines per month and category, expenses only',
    () async {
      use([
        testTransaction(
          id: 'nov',
          occurredAt: DateTime(2026, 11, 30, 23, 59),
          lines: [testLine(amount: 1000)],
        ),
        testTransaction(
          id: 'dec',
          occurredAt: DateTime(2026, 12),
          lines: [
            testLine(amount: 2000),
            testLine(id: 'l2', categoryId: 'c2', amount: 3000),
          ],
        ),
        testTransaction(id: 'dec2', lines: [testLine(amount: 4000)]),
        testTransaction(
          id: 'pay',
          type: TransactionType.income,
          lines: [testLine(categoryId: 'pay', amount: 9000)],
        ),
        testTransaction(
          id: 'move',
          type: TransactionType.transfer,
          toWalletId: 'w2',
        ),
        testTransaction(id: 'sep', occurredAt: DateTime(2026, 9, 5)),
      ]);
      final (october, november, december) = (
        DateTime(2026, 10),
        DateTime(2026, 11),
        DateTime(2026, 12),
      );
      expect(
        await DemoReportRepository(store)
            .expensesByCategory([october, november, december]),
        unorderedEquals([
          (month: november, categoryId: 'c1', amount: 1000),
          (month: december, categoryId: 'c1', amount: 6000),
          (month: december, categoryId: 'c2', amount: 3000),
        ]),
      );
    },
  );
}
