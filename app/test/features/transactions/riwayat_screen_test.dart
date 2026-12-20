import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_transaction_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';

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
    await tester.tap(
      find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)),
    );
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

  Future<void> previousMonth(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Bulan sebelumnya'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows this month by day, and the previous one', (tester) async {
    await start(tester);
    expect(find.text('Desember 2026'), findsOneWidget);
    for (final text in [
      'Hari ini',
      'Tuku',
      'Kopi · BCA',
      '\u2212Rp25.000',
      'Kemarin',
      'Pertamina',
      'Selasa, 1 Des 2026',
      'BCA → GoPay',
      'Rp50.000',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Toko November'), findsNothing);

    await previousMonth(tester);
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Toko November'), findsOneWidget);
    expect(find.text('Tuku'), findsNothing);

    await tester.tap(find.byTooltip('Bulan berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Tuku'), findsOneWidget);
  });

  testWidgets('a loading month never shows the rows of another one', (
    tester,
  ) async {
    await start(tester);
    transactions.holdReads = Completer();
    await tester.tap(find.byTooltip('Bulan sebelumnya'));
    await tester.pump();
    expect(find.text('November 2026'), findsOneWidget);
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
    expect(find.text('Kopi · GoPay'), findsOneWidget);
    expect(find.text('Kopi · BCA'), findsNothing);
  });

  testWidgets('Tambah opens an empty form', (tester) async {
    await start(tester);
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Tambah'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah transaksi'), findsOneWidget);
  });

  testWidgets('an empty month', (tester) async {
    await start(tester);
    await tester.tap(find.byTooltip('Bulan berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada transaksi di Januari 2027.'), findsOneWidget);
    expect(find.text('Hapus filter'), findsNothing);
  });

  testWidgets('a failed load can be retried', (tester) async {
    await start(tester);
    transactions.listError = const AppFailure('Pesan uji');
    await previousMonth(tester);
    expect(find.text('Pesan uji'), findsOneWidget);
    expect(find.text('November 2026'), findsOneWidget);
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
}
