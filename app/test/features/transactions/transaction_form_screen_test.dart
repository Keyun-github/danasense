import 'dart:async';

import 'package:danasense/app/app.dart';
import 'package:danasense/app/router.dart';
import 'package:danasense/core/errors.dart';
import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/glass/large_title_scaffold.dart';
import 'package:danasense/features/transactions/domain/transaction.dart';
import 'package:danasense/features/transactions/presentation/transaction_form.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_transaction_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/theme_harness.dart';

void main() {
  final submit = find.widgetWithText(FilledButton, 'Simpan');

  late FakeWalletRepository wallets;
  late FakeCategoryRepository categories;
  late FakeTransactionRepository transactions;

  setUp(() {
    wallets = FakeWalletRepository(
      initial: [
        testWallet(isPrimary: true),
        testWallet(id: 'w2', name: 'GoPay'),
      ],
    );
    categories = FakeCategoryRepository(initial: [testCategory(name: 'Makan')]);
    transactions = FakeTransactionRepository(initial: [testTransaction()]);
  });

  /// Opens the app on Riwayat, where the edit screen gets its transaction
  /// from, and pushes [location] on top.
  Future<void> open(
    WidgetTester tester,
    String location, {
    Size size = const Size(400, 1400),
  }) async {
    await pumpApp(
      tester,
      wallets: wallets,
      categories: categories,
      transactions: transactions,
      size: size,
    );
    final GoRouter router = ProviderScope.containerOf(
      tester.element(find.byType(DanaSenseApp)),
    ).read(routerProvider);
    router.go(Routes.riwayat);
    await tester.pumpAndSettle();
    router.push(location);
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String key, String option) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  Future<void> enterAmount(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('line-amount-0')), text);
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(submit);
    await tester.pumpAndSettle();
  }

  testWidgets('saving a new expense goes back and says so', (tester) async {
    await open(tester, Routes.transaksiBaru);
    expect(find.text('Tambah transaksi'), findsOneWidget);
    expect(find.byTooltip('Hapus'), findsNothing);
    await choose(tester, 'line-category-0', 'Makan');
    await enterAmount(tester, '43000');
    await save(tester);

    expect(transactions.calls.single, startsWith('create:'));
    expect(transactions.lastDraft!.total, 43000);
    expect(find.byType(TransactionForm), findsNothing);
    expect(find.text('Transaksi disimpan'), findsOneWidget);
  });

  testWidgets('a retry after a lost reply reuses the id', (tester) async {
    transactions.stored = [];
    await open(tester, Routes.transaksiBaru);
    await choose(tester, 'line-category-0', 'Makan');
    await enterAmount(tester, '43000');
    transactions.loseNextReply = true;
    await save(tester);
    expect(find.text('Tidak ada koneksi internet. Coba lagi.'), findsOneWidget);

    await enterAmount(tester, '45000');
    await save(tester);
    expect(transactions.calls, hasLength(2));
    expect(transactions.calls.toSet(), hasLength(1));
    expect(transactions.stored.single.totalAmount, 45000);
    expect(find.byType(TransactionForm), findsNothing);
  });

  testWidgets('every new transaction gets its own id', (tester) async {
    transactions.stored = [];
    await open(tester, Routes.transaksiBaru);
    await choose(tester, 'line-category-0', 'Makan');
    await enterAmount(tester, '1000');
    await save(tester);
    final GoRouter router = ProviderScope.containerOf(
      tester.element(find.byType(DanaSenseApp)),
    ).read(routerProvider);
    router.push(Routes.transaksiBaru);
    await tester.pumpAndSettle();
    await choose(tester, 'line-category-0', 'Makan');
    await enterAmount(tester, '1000');
    await save(tester);
    expect(transactions.stored, hasLength(2));
  });

  testWidgets('saved, but the reload fails: still says it was saved', (
    tester,
  ) async {
    await open(tester, Routes.transaksiBaru);
    await choose(tester, 'line-category-0', 'Makan');
    await enterAmount(tester, '1000');
    wallets.listError = const AppFailure('Tidak ada koneksi internet.');
    await save(tester);
    expect(find.text('Gagal memuat data'), findsOneWidget);
    expect(find.text('Transaksi disimpan'), findsOneWidget);
  });

  testWidgets('an income category can be created without losing the input', (
    tester,
  ) async {
    await open(tester, Routes.transaksiBaru);
    await enterAmount(tester, '5000000');
    await tester.tap(find.text('Pemasukan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat kategori'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama kategori'),
      'Gaji',
    );
    await tester.pump();
    await tester.ensureVisible(submit.last);
    await tester.tap(submit.last);
    await tester.pumpAndSettle();

    expect(find.text('Tambah transaksi'), findsOneWidget);
    expect(find.text('5.000.000'), findsOneWidget);
    await choose(tester, 'line-category-0', 'Gaji');
    await save(tester);
    expect(transactions.lastDraft!.type, TransactionType.income);
  });

  testWidgets('editing changes the wallet', (tester) async {
    await open(tester, Routes.transaksiUbah('t1'));
    expect(find.text('Ubah pengeluaran'), findsOneWidget);
    await choose(tester, 'tx-wallet', 'GoPay');
    await save(tester);
    expect(transactions.calls, ['update:t1']);
    expect(transactions.stored.single.walletId, 'w2');
    expect(find.text('Transaksi disimpan'), findsOneWidget);
  });

  testWidgets('moving it out of the shown month never loses the form', (
    tester,
  ) async {
    await open(tester, Routes.transaksiUbah('t1'));
    // As if the date had been changed: the reload will not contain it.
    await choose(tester, 'tx-wallet', 'GoPay');
    await tester.tap(submit);
    transactions.stored = [];
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.text('Transaksi tidak ditemukan.'), findsNothing);
    }
    await tester.pumpAndSettle();
    expect(find.byType(TransactionForm), findsNothing);
  });

  testWidgets('titles name the type', (tester) async {
    transactions.stored = [
      testTransaction(type: TransactionType.income),
      testTransaction(
        id: 't2',
        type: TransactionType.transfer,
        toWalletId: 'w2',
      ),
    ];
    await open(tester, Routes.transaksiUbah('t1'));
    expect(find.text('Ubah pemasukan'), findsOneWidget);
    await open(tester, Routes.transaksiUbah('t2'));
    expect(find.text('Ubah pindah dana'), findsOneWidget);
  });

  testWidgets('deleting asks first', (tester) async {
    await open(tester, Routes.transaksiUbah('t1'));
    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus transaksi?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(transactions.calls, isEmpty);

    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(transactions.calls, ['delete:t1']);
    expect(transactions.stored, isEmpty);
    expect(find.byType(TransactionForm), findsNothing);
    expect(find.text('Transaksi dihapus'), findsOneWidget);
  });

  testWidgets('deleting a transfer says what happens to its fee', (
    tester,
  ) async {
    const fee = 'Biaya adminnya, kalau ada, ikut terhapus.';
    transactions.stored = [
      testTransaction(id: 'manual'),
      testTransaction(id: 'receipt', source: 'receipt'),
      testTransaction(id: 'qris', source: 'qris'),
      testTransaction(id: 'bca', source: 'bca_transfer'),
      testTransaction(
        id: 'fee',
        source: 'bca_transfer',
        relatedTransactionId: 'bca',
      ),
    ];
    for (final (id, said) in [
      ('manual', findsNothing),
      ('receipt', findsNothing),
      ('qris', findsNothing),
      ('bca', findsOneWidget),
      ('fee', findsNothing),
    ]) {
      await open(tester, Routes.transaksiUbah(id));
      await tester.tap(find.byTooltip('Hapus'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Saldo dompet akan'), findsOneWidget);
      expect(find.textContaining(fee), said, reason: id);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a failed delete stays on the form', (tester) async {
    await open(tester, Routes.transaksiUbah('t1'));
    transactions.failNext = const AppFailure('Pesan uji');
    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Pesan uji'), findsOneWidget);
    expect(find.byType(TransactionForm), findsOneWidget);
  });

  testWidgets('a transaction cannot be deleted while it is being saved', (
    tester,
  ) async {
    await open(tester, Routes.transaksiUbah('t1'));
    transactions.hold = Completer();
    await tester.tap(submit);
    await tester.pump();
    await tester.tap(find.byTooltip('Hapus'));
    await tester.pump();
    expect(find.text('Hapus transaksi?'), findsNothing);

    // After a rejected save it can.
    transactions.failNext = const AppFailure('Pesan uji');
    transactions.hold!.complete();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus transaksi?'), findsOneWidget);
  });

  testWidgets('nor saved or deleted again while it is being deleted', (
    tester,
  ) async {
    await open(tester, Routes.transaksiUbah('t1'));
    transactions.hold = Completer();
    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(submit, warnIfMissed: false);
    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus transaksi?'), findsNothing);
    expect(transactions.calls, ['delete:t1']);
    transactions.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(TransactionForm), findsNothing);
  });

  testWidgets('going back while it saves stays on the page gone back to', (
    tester,
  ) async {
    await open(tester, Routes.transaksiUbah('t1'));
    transactions.hold = Completer();
    await tester.tap(submit);
    await tester.pump();
    await tester.tap(find.byTooltip('Batal'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    transactions.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(TransactionForm), findsNothing);
    expect(find.text('Transaksi disimpan'), findsOneWidget);
    expect(find.widgetWithText(LargeTitleScaffold, 'Riwayat'), findsOneWidget);
  });

  testWidgets('an unknown id', (tester) async {
    await open(tester, Routes.transaksiUbah('nope'));
    expect(find.text('Transaksi tidak ditemukan.'), findsOneWidget);
    expect(find.byTooltip('Hapus'), findsNothing);
  });

  testWidgets('the form stays narrow on a wide screen', (tester) async {
    await open(tester, Routes.transaksiBaru, size: const Size(1200, 800));
    expect(find.byType(TransactionForm), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('sheet'))).width,
      lessThanOrEqualTo(720),
    );
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    wallets = FakeWalletRepository(
      initial: [
        testWallet(
          name: 'Rekening tabungan bersama keluarga besar',
          isPrimary: true,
          balance: -999999999999999,
        ),
        testWallet(id: 'w2', name: 'GoPay'),
      ],
    );
    await open(tester, Routes.transaksiBaru, size: const Size(360, 640));
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Pindah dana'));
    await tester.tap(find.text('Pindah dana'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the end of the form scrolls clear of the system navigation '
      'bar; Simpan stays in the header', (tester) async {
    useBottomInset(tester, 48);
    await open(tester, Routes.transaksiBaru, size: const Size(400, 640));
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -2000),
    );
    await tester.pumpAndSettle();
    final note = tester.getRect(
      find.widgetWithText(TextField, 'Catatan (opsional)'),
    );
    expect(note.bottom, lessThanOrEqualTo(640 - 48));
    final save = tester.getRect(submit);
    expect(save.top, greaterThanOrEqualTo(54));
    expect(save.bottom, lessThan(note.top));
  });

  testWidgets('edit mode: the red delete icon sits before Simpan', (
    tester,
  ) async {
    await open(tester, Routes.transaksiUbah('t1'));
    final icon = find.byIcon(Icons.delete_outline_rounded);
    expect(icon, findsOneWidget);
    expect(IconTheme.of(tester.element(icon)).color, AppColors.light.danger);
    final batal = tester.getCenter(find.byTooltip('Batal'));
    final title = tester.getCenter(find.text('Ubah pengeluaran'));
    final hapus = tester.getCenter(find.byTooltip('Hapus'));
    final save = tester.getCenter(submit);
    expect(batal.dx, lessThan(title.dx));
    expect(title.dx, lessThan(hapus.dx));
    expect(hapus.dx, lessThan(save.dx));
    expect((hapus.dy - save.dy).abs(), lessThan(1));
  });

  testWidgets('closes for good when all reloads end within one frame', (
    tester,
  ) async {
    await open(tester, Routes.transaksiUbah('t1'));
    wallets.listHold = Completer();
    transactions.holdReads = Completer();
    await tester.tap(submit);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(TransactionForm), findsOneWidget);
    wallets.listHold!.complete();
    await tester.idle();
    transactions.holdReads!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(TransactionForm), findsNothing);
  });

  testWidgets('not found: the sheet with a disabled Simpan; Batal closes it', (
    tester,
  ) async {
    await open(tester, Routes.transaksiUbah('nope'));
    expect(find.byKey(const Key('sheet')), findsOneWidget);
    expect(find.text('Ubah transaksi'), findsOneWidget);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.tap(find.byTooltip('Batal'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(LargeTitleScaffold, 'Riwayat'), findsOneWidget);
  });

  testWidgets('both form routes open as sheets; reduce motion: in place at '
      'once', (tester) async {
    useReduceMotion(tester);
    await pumpApp(
      tester,
      wallets: wallets,
      categories: categories,
      transactions: transactions,
    );
    final GoRouter router = ProviderScope.containerOf(
      tester.element(find.byType(DanaSenseApp)),
    ).read(routerProvider);
    router.go(Routes.riwayat);
    await tester.pumpAndSettle();
    router.push(Routes.transaksiBaru);
    await tester.pump();
    expect(tester.getRect(find.byKey(const Key('sheet'))).top, 54);
    await tester.tap(find.byTooltip('Batal'));
    await tester.pump();
    expect(find.byKey(const Key('sheet')), findsNothing);

    router.push(Routes.transaksiUbah('t1'));
    await tester.pump();
    expect(tester.getRect(find.byKey(const Key('sheet'))).top, 54);
    expect(find.text('Ubah pengeluaran'), findsOneWidget);
  });

  testWidgets('200% text on 360 dp in edit mode: the header fits', (
    tester,
  ) async {
    useTextScale(tester, 2);
    await open(tester, Routes.transaksiUbah('t1'), size: const Size(360, 640));
    expect(tester.takeException(), isNull);
    final sheet = tester.getRect(find.byKey(const Key('sheet')));
    final batal = tester.getRect(find.byTooltip('Batal'));
    final title = tester.getRect(find.text('Ubah pengeluaran'));
    final hapus = tester.getRect(find.byTooltip('Hapus'));
    final save = tester.getRect(submit);
    expect(batal.left, greaterThanOrEqualTo(sheet.left));
    expect(title.left, greaterThanOrEqualTo(batal.right));
    expect(title.right, lessThanOrEqualTo(hapus.left));
    expect(hapus.right, lessThanOrEqualTo(save.left));
    expect(save.right, lessThanOrEqualTo(sheet.right));
  });
}
