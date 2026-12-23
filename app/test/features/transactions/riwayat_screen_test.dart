import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/glass/large_title_scaffold.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/transactions/application/transactions.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/transactions/presentation/month_strip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_transaction_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/theme_harness.dart';

void main() {
  late FakeWalletRepository wallets;
  late FakeCategoryRepository categories;
  late FakeTransactionRepository transactions;

  setUp(() {
    wallets = FakeWalletRepository(
      initial: [
        testWallet(isPrimary: true),
        testWallet(id: 'w2', name: 'GoPay'),
        testWallet(id: 'w3', name: 'Jago'),
      ],
    );
    categories = FakeCategoryRepository(
      initial: [
        testCategory(name: 'Makan'),
        testCategory(id: 'c2', parentId: 'c1', name: 'Kopi'),
        testCategory(id: 'c3', name: 'Bensin', sortOrder: 1),
        testCategory(id: 'c4', name: 'Hobi', sortOrder: 2),
      ],
    );
    transactions = FakeTransactionRepository(
      initial: [
        testTransaction(
          merchantOrParty: 'Tuku',
          lines: [testLine(categoryId: 'c2')],
        ),
        testTransaction(
          id: 't2',
          walletId: 'w2',
          merchantOrParty: 'Pertamina',
          occurredAt: DateTime(2026, 12, 18, 23, 59),
          lines: [testLine(categoryId: 'c3', amount: 100000)],
        ),
        testTransaction(
          id: 't3',
          type: TransactionType.transfer,
          toWalletId: 'w2',
          transferAmount: 50000,
          occurredAt: DateTime(2026, 12, 1),
        ),
        testTransaction(
          id: 't4',
          merchantOrParty: 'Toko November',
          occurredAt: DateTime(2026, 11, 30, 23, 59),
        ),
      ],
    );
  });

  Future<void> goTo(WidgetTester tester, String tab) async {
    await tester.tap(find.byKey(ValueKey('tab-$tab')));
    await tester.pumpAndSettle();
  }

  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(400, 900),
  }) async {
    await pumpApp(
      tester,
      wallets: wallets,
      categories: categories,
      transactions: transactions,
      size: size,
    );
    await goTo(tester, 'Riwayat');
  }

  Future<void> choose(WidgetTester tester, String key, String option) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  Finder inside(String key, String text) =>
      find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

  Finder inRow(String id, String text) => find.descendant(
    of: find.byKey(ValueKey('transaction-$id')),
    matching: find.text(text),
  );

  double scrollPixels(WidgetTester tester) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position
      .pixels;

  Future<void> pickMonth(WidgetTester tester, String key) async {
    final chip = find.byKey(ValueKey(key));
    // Only a chip beyond the strip's edge needs scrolling to.
    if (tester.getCenter(chip).dx > tester.view.physicalSize.width) {
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
    }
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  void expectMonth(WidgetTester tester, String key, String label) => expect(
    tester.getSemantics(find.byKey(ValueKey(key))),
    isSemantics(label: label, isSelected: true),
  );

  Future<void> previousMonth(WidgetTester tester) =>
      pickMonth(tester, 'month-2026-11');

  testWidgets('shows this month by day, and the previous one', (tester) async {
    await start(tester);
    expectMonth(tester, 'month-2026-12', 'Desember 2026');
    for (final text in [
      'Hari ini',
      'Tuku',
      'Kopi',
      '\u2212Rp25.000',
      'Kemarin',
      'Pertamina',
      'Selasa, 1 Des 2026',
      'BCA → GoPay',
      'Rp50.000',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(inRow('t1', 'BCA'), findsOneWidget);
    expect(find.text('Toko November'), findsNothing);

    await previousMonth(tester);
    expectMonth(tester, 'month-2026-11', 'November 2026');
    expect(find.text('Toko November'), findsOneWidget);
    expect(find.text('Tuku'), findsNothing);

    await pickMonth(tester, 'month-2026-12');
    expect(find.text('Tuku'), findsOneWidget);
  });

  testWidgets('a loading month never shows the rows of another one', (
    tester,
  ) async {
    await start(tester);
    transactions.holdReads = Completer();
    await tester.tap(find.byKey(const ValueKey('month-2026-11')));
    await tester.pump();
    expectMonth(tester, 'month-2026-11', 'November 2026');
    expect(find.text('Tuku'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    transactions.holdReads!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Toko November'), findsOneWidget);
  });

  testWidgets('filters by wallet and parent category', (tester) async {
    await start(tester);
    await choose(tester, 'filter-wallet', 'GoPay');
    expect(find.text('Tuku'), findsNothing);
    expect(find.text('Pertamina'), findsOneWidget);
    expect(find.text('BCA → GoPay'), findsOneWidget);

    await choose(tester, 'filter-category', 'Makan');
    expect(
      find.text('Tidak ada transaksi yang cocok dengan filter.'),
      findsOneWidget,
    );
    await choose(tester, 'filter-wallet', 'Semua dompet');
    expect(find.text('Tuku'), findsOneWidget);
    expect(find.text('Pertamina'), findsNothing);

    // The filter stays on another month.
    await choose(tester, 'filter-category', 'Bensin');
    await previousMonth(tester);
    expect(find.text('Toko November'), findsNothing);
    await tester.tap(find.text('Hapus filter'));
    await tester.pumpAndSettle();
    expect(find.text('Toko November'), findsOneWidget);
    expect(inside('filter-wallet', 'Semua dompet'), findsOneWidget);
    expect(inside('filter-category', 'Semua kategori'), findsOneWidget);
  });

  testWidgets('archived wallets and categories can be filtered on', (
    tester,
  ) async {
    wallets = FakeWalletRepository(
      initial: [
        testWallet(isPrimary: true),
        testWallet(id: 'w2', name: 'GoPay', archived: true),
      ],
    );
    categories = FakeCategoryRepository(
      initial: [
        testCategory(name: 'Makan'),
        testCategory(id: 'c2', parentId: 'c1', name: 'Kopi', archived: true),
        testCategory(id: 'c3', name: 'Bensin', sortOrder: 1),
      ],
    );
    await start(tester);
    await choose(tester, 'filter-category', 'Kopi (diarsipkan)');
    expect(find.text('Tuku'), findsOneWidget);
    expect(find.text('Pertamina'), findsNothing);
    await choose(tester, 'filter-category', 'Semua kategori');
    await choose(tester, 'filter-wallet', 'GoPay (diarsipkan)');
    expect(find.text('Pertamina'), findsOneWidget);
    expect(find.text('Tuku'), findsNothing);
  });

  testWidgets('a deleted filter choice falls back to all', (tester) async {
    await start(tester);
    await choose(tester, 'filter-wallet', 'Jago');
    await choose(tester, 'filter-category', 'Hobi');
    expect(find.text('Tuku'), findsNothing);

    await goTo(tester, 'Dompet');
    await choose(tester, 'wallet-menu-w3', 'Hapus');
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(wallets.calls, ['delete:w3']);
    await goTo(tester, 'Riwayat');
    expect(tester.takeException(), isNull);
    expect(inside('filter-wallet', 'Semua dompet'), findsOneWidget);
    expect(inside('filter-category', 'Hobi'), findsOneWidget);

    await goTo(tester, 'Kategori');
    await choose(tester, 'category-menu-c4', 'Hapus');
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(categories.calls, ['delete:c4']);
    await goTo(tester, 'Riwayat');
    expect(tester.takeException(), isNull);
    expect(inside('filter-category', 'Semua kategori'), findsOneWidget);
    expect(find.text('Tuku'), findsOneWidget);
  });

  testWidgets('a row opens the form; the change shows up in the list', (
    tester,
  ) async {
    await start(tester, size: const Size(400, 1400));
    await tester.tap(find.text('Tuku'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah pengeluaran'), findsOneWidget);
    await choose(tester, 'tx-wallet', 'GoPay');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(inRow('t1', 'GoPay'), findsOneWidget);
    expect(inRow('t1', 'BCA'), findsNothing);
  });

  testWidgets('Tambah opens an empty form', (tester) async {
    await start(tester);
    await tester.tap(find.byTooltip('Tambah transaksi'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah transaksi'), findsOneWidget);
  });

  testWidgets('an empty month', (tester) async {
    await start(tester);
    await pickMonth(tester, 'month-2027-01');
    expect(find.text('Belum ada transaksi di Januari 2027.'), findsOneWidget);
    expect(find.text('Hapus filter'), findsNothing);
  });

  testWidgets('a failed load can be retried', (tester) async {
    await start(tester);
    transactions.listError = const AppFailure('Pesan uji');
    await previousMonth(tester);
    expect(find.text('Pesan uji'), findsOneWidget);
    expectMonth(tester, 'month-2026-11', 'November 2026');
    expect(find.byKey(const Key('filter-wallet')), findsOneWidget);

    transactions.listError = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Toko November'), findsOneWidget);
  });

  testWidgets('long names and a 15-digit amount fit a small phone', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const long = 'Rekening tabungan bersama keluarga besar';
    wallets = FakeWalletRepository(
      initial: [testWallet(name: long, isPrimary: true)],
    );
    categories = FakeCategoryRepository(
      initial: [testCategory(name: 'Kebutuhan rumah tangga dan lain-lain')],
    );
    transactions = FakeTransactionRepository(
      initial: [
        testTransaction(
          merchantOrParty: long,
          lines: [testLine(amount: 999999999999999)],
        ),
      ],
    );
    await start(tester, size: const Size(360, 640));
    expect(tester.takeException(), isNull);
    expect(find.text('\u2212Rp999.999.999.999.999'), findsOneWidget);
  });

  testWidgets(
    'amount colors: expense red, income green, transfer ink2; all tabular',
    (tester) async {
      categories = FakeCategoryRepository(
        initial: [
          testCategory(id: 'c2', name: 'Kopi'),
          testCategory(id: 'c3', name: 'Bensin', sortOrder: 1),
          testCategory(id: 'g1', name: 'Gaji', type: CategoryType.income),
        ],
      );
      transactions = FakeTransactionRepository(
        initial: [
          testTransaction(
            merchantOrParty: 'Tuku',
            lines: [testLine(categoryId: 'c2')],
          ),
          testTransaction(
            id: 't5',
            type: TransactionType.income,
            merchantOrParty: 'PT Maju',
            lines: [testLine(categoryId: 'g1', amount: 5000000)],
          ),
          testTransaction(
            id: 't3',
            type: TransactionType.transfer,
            toWalletId: 'w2',
            transferAmount: 50000,
            occurredAt: DateTime(2026, 12, 1),
          ),
        ],
      );
      await start(tester);
      TextStyle style(String text) =>
          tester.widget<Text>(find.text(text)).style!;
      expect(style('\u2212Rp25.000').color, AppColors.light.expense);
      expect(style('+Rp5.000.000').color, AppColors.light.income);
      expect(style('Rp50.000').color, AppColors.light.ink2);
      for (final t in ['\u2212Rp25.000', '+Rp5.000.000', 'Rp50.000']) {
        expect(
          style(t).fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
      }
    },
  );

  testWidgets('dark mode: the expense amount uses the dark red', (
    tester,
  ) async {
    useDarkMode(tester);
    await start(tester);
    expect(
      tester.widget<Text>(find.text('\u2212Rp25.000')).style!.color,
      AppColors.dark.expense,
    );
  });

  testWidgets('dark mode: income and transfer amounts use the dark colors', (
    tester,
  ) async {
    useDarkMode(tester);
    categories = FakeCategoryRepository(
      initial: [
        testCategory(id: 'c2', name: 'Kopi'),
        testCategory(id: 'g1', name: 'Gaji', type: CategoryType.income),
      ],
    );
    transactions = FakeTransactionRepository(
      initial: [
        testTransaction(
          id: 't5',
          type: TransactionType.income,
          merchantOrParty: 'PT Maju',
          lines: [testLine(categoryId: 'g1', amount: 5000000)],
        ),
        testTransaction(
          id: 't3',
          type: TransactionType.transfer,
          toWalletId: 'w2',
          transferAmount: 50000,
          occurredAt: DateTime(2026, 12, 1),
        ),
      ],
    );
    await start(tester);
    Color? color(String text) =>
        tester.widget<Text>(find.text(text)).style!.color;
    expect(color('+Rp5.000.000'), AppColors.dark.income);
    expect(color('+Rp5.000.000'), const Color(0xFF5AD67D));
    expect(color('Rp50.000'), AppColors.dark.ink2);
    expect(color('Rp50.000'), const Color(0xFFA1A1A6));
  });

  group('rows at large text on a 360-dp phone', () {
    Future<void> ordinary(WidgetTester tester, double scale) async {
      useTextScale(tester, scale);
      await start(tester, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
    }

    void expectInside(WidgetTester tester, String text) {
      final row = tester.getRect(find.byKey(const ValueKey('transaction-t1')));
      final rect = tester.getRect(inRow('t1', text));
      expect(rect.left, greaterThanOrEqualTo(row.left), reason: text);
      expect(rect.right, lessThanOrEqualTo(row.right), reason: text);
      expect(rect.top, greaterThanOrEqualTo(row.top), reason: text);
      expect(rect.bottom, lessThanOrEqualTo(row.bottom), reason: text);
    }

    for (final scale in [1.5, 2.0]) {
      testWidgets('amount and wallet stay inside the row at $scale', (
        tester,
      ) async {
        await ordinary(tester, scale);
        expectInside(tester, '\u2212Rp25.000');
        expectInside(tester, 'BCA');
      });
    }

    testWidgets('a two-line row is 68 dp tall at normal text', (tester) async {
      await ordinary(tester, 1.0);
      expect(
        tester.getSize(find.byKey(const ValueKey('transaction-t1'))).height,
        68,
      );
    });
  });

  testWidgets('picking a month keeps the filter and starts at the top', (
    tester,
  ) async {
    transactions = FakeTransactionRepository(
      initial: [
        for (var i = 1; i <= 30; i++)
          testTransaction(
            id: 'm$i',
            walletId: 'w2',
            merchantOrParty: 'Toko $i',
            occurredAt: DateTime(2026, 12, 1 + i % 18, 10),
          ),
        for (var i = 1; i <= 30; i++)
          testTransaction(
            id: 'n$i',
            walletId: 'w2',
            merchantOrParty: 'Warung $i',
            occurredAt: DateTime(2026, 11, 1 + i % 25, 10),
          ),
        testTransaction(id: 'x1', merchantOrParty: 'Bukan GoPay'),
      ],
    );
    await start(tester);
    await choose(tester, 'filter-wallet', 'GoPay');
    expect(find.text('Bukan GoPay'), findsNothing);
    // Not far: the chips must stay clear of the compact bar.
    tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(CustomScrollView),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .jumpTo(12);
    await tester.pumpAndSettle();
    expect(scrollPixels(tester), 12);
    await pickMonth(tester, 'month-2026-11');
    expectMonth(tester, 'month-2026-11', 'November 2026');
    expect(inside('filter-wallet', 'GoPay'), findsOneWidget);
    expect(scrollPixels(tester), 0);
  });

  group('the month strip position', () {
    Finder strip() => find.descendant(
      of: find.byType(MonthStrip),
      matching: find.byType(Scrollable),
    );

    double stripPixels(WidgetTester tester) =>
        tester.state<ScrollableState>(strip()).position.pixels;

    testWidgets('tapping a visible month chip keeps the strip where it is', (
      tester,
    ) async {
      await start(tester);
      final before = stripPixels(tester);
      final chip = find.byKey(const ValueKey('month-2026-10'));
      final viewport = tester.getRect(strip());
      expect(tester.getRect(chip).left, greaterThanOrEqualTo(viewport.left));
      expect(tester.getRect(chip).right, lessThanOrEqualTo(viewport.right));
      await pickMonth(tester, 'month-2026-10');
      expectMonth(tester, 'month-2026-10', 'Oktober 2026');
      expect(stripPixels(tester), before);
    });

    testWidgets(
      'tapping a chip cut at the left edge brings it in at the padding',
      (tester) async {
        await start(tester);
        final viewport = tester.getRect(strip());
        // On open December 2026 sits at the right edge. Scrolling 130 dp
        // towards earlier months leaves April 2026 cut 18 dp at the left
        // (the first 20 dp of the drag are touch slop).
        await tester.drag(strip(), const Offset(150, 0));
        await tester.pumpAndSettle();
        final april = find.byKey(const ValueKey('month-2026-04'));
        expect(tester.getRect(april).left, viewport.left - 18);
        // October 2026 is the last chip fully in view at the right.
        final october = find.byKey(const ValueKey('month-2026-10'));
        expect(
          tester.getRect(october).right,
          lessThanOrEqualTo(viewport.right),
        );

        await tester.tap(april);
        await tester.pumpAndSettle();
        expectMonth(tester, 'month-2026-04', 'April 2026');
        // Only the cut part is revealed: the chip lands at the 16-dp
        // padding instead of the strip jumping a whole width.
        expect(
          tester.getRect(april).left,
          moreOrLessEquals(viewport.left + 16, epsilon: 0.5),
        );
        expect(tester.getRect(october).left, lessThan(viewport.right));
      },
    );

    testWidgets('a month chosen elsewhere is scrolled into view', (
      tester,
    ) async {
      await start(tester);
      ProviderScope.containerOf(tester.element(find.byType(LargeTitleScaffold)))
          .read(historyMonthProvider.notifier)
          .select(DateTime(2000, 1));
      await tester.pumpAndSettle();
      expectMonth(tester, 'month-2000-01', 'Januari 2000');
      final viewport = tester.getRect(strip());
      final rect = tester.getRect(find.byKey(const ValueKey('month-2000-01')));
      expect(rect.left, greaterThanOrEqualTo(viewport.left));
      expect(rect.right, lessThanOrEqualTo(viewport.right));
    });
  });

  testWidgets('a transfer shows no wallet under its amount', (tester) async {
    await start(tester);
    expect(inRow('t3', 'BCA → GoPay'), findsOneWidget);
    expect(inRow('t3', 'Pindah dana'), findsOneWidget);
    expect(inRow('t3', 'BCA'), findsNothing);
    expect(inRow('t3', 'GoPay'), findsNothing);
  });

  testWidgets('without a shop or description the category is named once', (
    tester,
  ) async {
    transactions.stored = [testTransaction()];
    await pumpApp(
      tester,
      wallets: wallets,
      categories: categories,
      transactions: transactions,
    );
    await goTo(tester, 'Riwayat');
    final row = find.byKey(const ValueKey('transaction-t1'));
    expect(
      find.descendant(of: row, matching: find.text('Makan')),
      findsOneWidget,
    );
    expect(tester.getSize(row).height, 68);
  });

  testWidgets('no FAB; the + button and the glass tab bar are there', (
    tester,
  ) async {
    await start(tester);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byTooltip('Tambah transaksi'), findsOneWidget);
  });

  testWidgets('with a 48-dp inset the last row scrolls clear of the tab bar', (
    tester,
  ) async {
    useBottomInset(tester, 48);
    transactions = FakeTransactionRepository(
      initial: [
        for (var i = 1; i <= 30; i++)
          testTransaction(
            id: 'm$i',
            merchantOrParty: 'Toko $i',
            occurredAt: DateTime(2026, 12, 1 + i % 18, 10),
          ),
      ],
    );
    await start(tester);
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, -6000),
      3000,
    );
    await tester.pumpAndSettle();
    final top = tester.getRect(find.byKey(const ValueKey('glass-tab-bar'))).top;
    // Day is 1 + i % 18, so only 'Toko 18' falls on 1 Dec: the oldest day, the last row.
    expect(tester.getRect(find.text('Toko 18')).bottom, lessThanOrEqualTo(top));
  });

  testWidgets('200% text on a 360-dp phone with a 15-digit amount', (
    tester,
  ) async {
    useTextScale(tester, 2.0);
    transactions = FakeTransactionRepository(
      initial: [
        testTransaction(
          merchantOrParty: 'Rekening tabungan bersama keluarga besar',
          lines: [testLine(categoryId: 'c2', amount: 999999999999999)],
        ),
      ],
    );
    await start(tester, size: const Size(360, 640));
    expect(tester.takeException(), isNull);
    expect(find.text('\u2212Rp999.999.999.999.999'), findsOneWidget);
    await choose(tester, 'filter-wallet', 'GoPay');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'high contrast: no blur with a menu open, nor with the compact bar',
    (tester) async {
      useHighContrast(tester);
      await start(tester, size: const Size(400, 400));
      await tester.tap(find.byKey(const Key('filter-wallet')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('glass-menu')), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
      await tester.tapAt(const Offset(395, 10));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('compact-title-bar')), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
    },
  );

  group('starts at the top again', () {
    // Long lists in December and November, all in GoPay, so the new view is
    // as long as the old one and a clamp cannot hide a missing reset.
    Future<void> startScrolled(WidgetTester tester) async {
      transactions = FakeTransactionRepository(
        initial: [
          for (var i = 1; i <= 30; i++)
            testTransaction(
              id: 'm$i',
              walletId: 'w2',
              merchantOrParty: 'Toko $i',
              occurredAt: DateTime(2026, 12, 1 + i % 18, 10),
            ),
          for (var i = 1; i <= 30; i++)
            testTransaction(
              id: 'n$i',
              walletId: 'w2',
              merchantOrParty: 'Warung $i',
              occurredAt: DateTime(2026, 11, 1 + i % 25, 10),
            ),
        ],
      );
      await start(tester);
      // Just past the title, so the compact bar shows and the controls are
      // still within reach.
      tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(CustomScrollView),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position
          .jumpTo(60);
      await tester.pumpAndSettle();
      expect(scrollPixels(tester), greaterThan(44));
      expect(find.byKey(const ValueKey('compact-title-bar')), findsOneWidget);
    }

    void expectAtTop(WidgetTester tester) {
      expect(scrollPixels(tester), 0);
      expect(find.byKey(const ValueKey('compact-title-bar')), findsNothing);
    }

    testWidgets('after another month', (tester) async {
      await startScrolled(tester);
      // The compact bar covers the month buttons at this offset, so change
      // the month the way they do.
      ProviderScope.containerOf(tester.element(find.byType(LargeTitleScaffold)))
          .read(historyMonthProvider.notifier)
          .move(-1);
      await tester.pumpAndSettle();
      expectMonth(tester, 'month-2026-11', 'November 2026');
      expectAtTop(tester);
    });

    testWidgets('after a filter', (tester) async {
      await startScrolled(tester);
      await choose(tester, 'filter-wallet', 'GoPay');
      expectAtTop(tester);
    });
  });
}
