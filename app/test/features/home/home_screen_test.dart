import 'package:danasense/core/errors.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_transaction_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';

void main() {
  const offline = AppFailure('Tidak ada koneksi internet. Coba lagi.');

  late FakeWalletRepository wallets;
  late FakeCategoryRepository categories;
  late FakeTransactionRepository transactions;
  late DateTime now;

  setUp(() {
    now = DateTime(2026, 12, 19, 14, 5);
    wallets = FakeWalletRepository(
      initial: [
        testWallet(id: 'w2', name: 'GoPay', balance: -50000),
        testWallet(id: 'w3', name: 'Lama', archived: true, balance: 999000),
        testWallet(isPrimary: true, balance: 1000000),
      ],
    );
    categories = FakeCategoryRepository(
      initial: [
        testCategory(name: 'Makan'),
        testCategory(id: 'c2', name: 'Gaji', type: CategoryType.income),
      ],
    );
    transactions = FakeTransactionRepository(
      initial: [
        testTransaction(),
        testTransaction(
          id: 't2',
          lines: [testLine(amount: 10000)],
          occurredAt: DateTime(2026, 12),
        ),
        testTransaction(
          id: 't3',
          type: TransactionType.income,
          lines: [testLine(categoryId: 'c2', amount: 5000000)],
        ),
        testTransaction(
          id: 't4',
          type: TransactionType.transfer,
          toWalletId: 'w2',
          transferAmount: 70000,
        ),
        testTransaction(
          id: 't5',
          lines: [testLine(amount: 800000)],
          occurredAt: DateTime(2026, 11, 30, 23, 59),
        ),
      ],
    );
  });

  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(400, 1400),
  }) => pumpApp(
    tester,
    wallets: wallets,
    categories: categories,
    transactions: transactions,
    now: () => now,
    size: size,
  );

  String shown(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  Future<void> pullToRefresh(WidgetTester tester) async {
    await tester.fling(
      find.text('Pengeluaran bulan ini'),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('total and balances of the active wallets, primary first', (
    tester,
  ) async {
    await start(tester);
    expect(shown(tester, 'total-balance'), 'Rp950.000');
    expect(find.text('Rp1.000.000'), findsOneWidget);
    expect(find.text('-Rp50.000'), findsOneWidget);
    expect(find.text('Lama'), findsNothing);
    expect(find.byKey(const Key('primary-star-w1')), findsOneWidget);
    expect(find.byKey(const Key('primary-star-w2')), findsNothing);
    expect(
      tester.getTopLeft(find.text('BCA')).dy,
      lessThan(tester.getTopLeft(find.text('GoPay')).dy),
    );
  });

  testWidgets('only expenses of this month count as spending', (tester) async {
    await start(tester);
    expect(shown(tester, 'month-expense'), 'Rp35.000');
    expect(find.text('Desember 2026'), findsOneWidget);
  });

  testWidgets('a new expense shows up here and in Dompet', (tester) async {
    await start(tester);
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Tambah'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('line-category-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Makan').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('line-amount-0')), '15000');
    await tester.pump();
    wallets.setBalance('w1', 985000);
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    expect(shown(tester, 'total-balance'), 'Rp935.000');
    expect(shown(tester, 'month-expense'), 'Rp50.000');
    expect(find.text('Rp985.000'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tab-Dompet')));
    await tester.pumpAndSettle();
    expect(find.text('Rp985.000'), findsOneWidget);
  });

  testWidgets('pull to refresh gets what changed elsewhere', (tester) async {
    await start(tester);
    wallets.setBalance('w1', 1);
    transactions.stored = [];
    await pullToRefresh(tester);
    expect(shown(tester, 'total-balance'), '-Rp49.999');
    expect(shown(tester, 'month-expense'), 'Rp0');
  });

  testWidgets('pull to refresh without internet keeps the data', (
    tester,
  ) async {
    await start(tester);
    wallets.listError = offline;
    transactions.expenseError = offline;
    await pullToRefresh(tester);
    expect(find.text(offline.message), findsOneWidget);
    expect(find.text('Gagal memuat data'), findsNothing);
    expect(shown(tester, 'total-balance'), 'Rp950.000');
    expect(shown(tester, 'month-expense'), 'Rp35.000');
  });

  testWidgets('a failed month total stays in its own card', (tester) async {
    transactions.expenseError = offline;
    await start(tester);
    expect(find.text('Gagal memuat'), findsOneWidget);
    expect(shown(tester, 'total-balance'), 'Rp950.000');

    transactions.expenseError = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Gagal memuat'), findsNothing);
    expect(shown(tester, 'month-expense'), 'Rp35.000');
  });

  testWidgets('a refresh in a new month shows that month', (tester) async {
    await start(tester);
    now = DateTime(2027, 1, 1, 0, 5);
    await pullToRefresh(tester);
    expect(find.text('Januari 2027'), findsOneWidget);
    expect(shown(tester, 'month-expense'), 'Rp0');
  });

  testWidgets('the content stays narrow on a wide screen', (tester) async {
    await start(tester, size: const Size(1200, 800));
    expect(tester.getSize(find.byType(ListView)).width, 720);
  });

  testWidgets('15-digit balances fit a small phone with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    wallets = FakeWalletRepository(
      initial: [
        testWallet(
          name: 'Rekening tabungan bersama keluarga besar',
          isPrimary: true,
          balance: -999999999999999,
        ),
      ],
    );
    transactions = FakeTransactionRepository(
      initial: [
        testTransaction(lines: [testLine(amount: 999999999999999)]),
      ],
    );
    await start(tester, size: const Size(360, 640));
    expect(tester.takeException(), isNull);
    expect(shown(tester, 'total-balance'), '-Rp999.999.999.999.999');
  });
}
