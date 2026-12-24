import 'package:danasense/core/errors.dart';
import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/features/budgets/domain/budget.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/wallets/domain/wallet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_budget_repository.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_transaction_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';

void main() {
  const offline = AppFailure('Tidak ada koneksi internet. Coba lagi.');

  late FakeWalletRepository wallets;
  late FakeCategoryRepository categories;
  late FakeTransactionRepository transactions;
  late FakeBudgetRepository budgets;
  late DateTime now;

  setUp(() {
    now = DateTime(2026, 12, 19, 14, 5);
    wallets = FakeWalletRepository(
      initial: [
        testWallet(
          id: 'w2',
          name: 'GoPay',
          kind: WalletKind.ewallet,
          balance: -50000,
        ),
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
    budgets = FakeBudgetRepository();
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
    budgets: budgets,
    now: () => now,
    size: size,
  );

  String shown(WidgetTester tester, String key) {
    final w = tester.widget<Text>(find.byKey(Key(key)));
    return w.data ?? w.textSpan!.toPlainText();
  }

  Future<void> pullToRefresh(WidgetTester tester) async {
    await tester.fling(
      find.text('Pengeluaran bulan ini'),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the date, title, and the account menu signs out', (
    tester,
  ) async {
    await start(tester);
    expect(find.text('Sabtu, 19 Desember'), findsOneWidget);
    expect(find.text('Beranda'), findsWidgets);
    await tester.tap(find.byTooltip('Akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk dengan Google'), findsOneWidget);
  });

  testWidgets('the hero card: black, total, count, green Tambah', (
    tester,
  ) async {
    await start(tester);
    expect(shown(tester, 'total-balance'), 'Rp950.000');
    expect(find.text('Dari 2 dompet aktif'), findsOneWidget);
    final hero = find.ancestor(
      of: find.byKey(const Key('total-balance')),
      matching: find.byKey(const ValueKey('solid-fill')),
    );
    final decoration =
        tester.widget<DecoratedBox>(hero.first).decoration as ShapeDecoration;
    expect(decoration.color, AppColors.light.hero);
    final tambah = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Tambah'),
    );
    expect(
      tambah.style!.backgroundColor!.resolve({}),
      AppColors.light.heroAction,
    );
  });

  testWidgets('the wallet list: primary first with its star and its kind', (
    tester,
  ) async {
    await start(tester);
    expect(find.text('Rp1.000.000'), findsOneWidget);
    expect(find.text('-Rp50.000'), findsOneWidget);
    expect(find.text('Lama'), findsNothing);
    expect(find.text('Dompet utama'), findsOneWidget);
    expect(find.text('E-wallet'), findsOneWidget);
    expect(find.byKey(const Key('primary-star-w1')), findsOneWidget);
    expect(find.byKey(const Key('primary-star-w2')), findsNothing);
    expect(
      tester.getTopLeft(find.text('BCA')).dy,
      lessThan(tester.getTopLeft(find.text('GoPay')).dy),
    );
  });

  testWidgets('tapping the month card opens Laporan, and back returns', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.text('Pengeluaran bulan ini'));
    await tester.pumpAndSettle();
    expect(find.text('Laporan'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('month-2026-12'))),
      isSemantics(isSelected: true, isButton: true),
    );
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Laporan'), findsNothing);
    expect(find.text('Pengeluaran bulan ini'), findsOneWidget);
  });

  testWidgets('Kelola opens the Dompet tab', (tester) async {
    await start(tester);
    await tester.tap(find.text('Kelola'));
    await tester.pumpAndSettle();
    expect(find.text('Dompet'), findsWidgets);
    expect(find.byTooltip('Dompet baru'), findsOneWidget);
  });

  testWidgets('the last wallet stays above the tab bar with a 48-dp inset', (
    tester,
  ) async {
    await start(tester, size: const Size(400, 500));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    final tabBar = tester.getTopLeft(find.byKey(const ValueKey('tab-Beranda')));
    expect(
      tester.getBottomLeft(find.text('Masuk sebagai pemilik@contoh.id')).dy,
      lessThanOrEqualTo(tabBar.dy),
    );
  });

  testWidgets('only expenses of this month count as spending', (tester) async {
    await start(tester);
    expect(shown(tester, 'month-expense'), 'Rp35.000');
    expect(find.text('Desember 2026'), findsOneWidget);
  });

  void setBudget(int amount) => budgets.stored = [
    Budget(categoryId: 'c1', month: DateTime(2026, 12), amount: amount),
  ];

  testWidgets('without a budget the month card has no bar', (tester) async {
    await start(tester);
    expect(find.byKey(const Key('budget-bar')), findsNothing);
    expect(find.textContaining('budget'), findsNothing);
  });

  testWidgets('the month card shows what is left of the budget', (
    tester,
  ) async {
    setBudget(100000);
    await start(tester);
    expect(shown(tester, 'month-expense'), 'Rp35.000');
    expect(find.text('Sisa budget Rp65.000'), findsOneWidget);
    expect(find.byKey(const Key('budget-bar')), findsOneWidget);
    expect(find.byIcon(Icons.error_outline_rounded), findsNothing);
  });

  testWidgets('over the budget: an icon and words, not only red', (
    tester,
  ) async {
    setBudget(30000);
    await start(tester);
    expect(find.text('Lewat budget Rp5.000'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
  });

  testWidgets('a month without spending still shows its budget', (
    tester,
  ) async {
    setBudget(100000);
    transactions.stored = [];
    await start(tester);
    expect(shown(tester, 'month-expense'), 'Rp0');
    expect(find.text('Sisa budget Rp100.000'), findsOneWidget);
  });

  testWidgets('a new expense lowers what is left of the budget', (
    tester,
  ) async {
    setBudget(100000);
    await start(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Tambah'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('line-category-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Makan').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('line-amount-0')), '15000');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(shown(tester, 'month-expense'), 'Rp50.000');
    expect(find.text('Sisa budget Rp50.000'), findsOneWidget);
  });

  testWidgets('a new expense shows up here and in Dompet', (tester) async {
    await start(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Tambah'));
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
    expect(tester.getSize(find.byType(CustomScrollView)).width, 720);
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
