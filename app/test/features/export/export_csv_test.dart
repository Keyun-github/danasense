import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_file_saver.dart';
import '../../helpers/fake_transaction_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';

/// "Ekspor CSV" in the account menu.
void main() {
  const preparing = 'Menyiapkan CSV…';

  late FakeTransactionRepository transactions;
  late FakeFileSaver files;

  setUp(() {
    transactions = FakeTransactionRepository(
      initial: [
        testTransaction(),
        testTransaction(id: 't2'),
      ],
    );
    files = FakeFileSaver();
  });

  Future<void> start(WidgetTester tester) => pumpApp(
    tester,
    wallets: FakeWalletRepository(initial: [testWallet(isPrimary: true)]),
    categories: FakeCategoryRepository(initial: [testCategory()]),
    transactions: transactions,
    files: files,
  );

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Akun'));
    await tester.pumpAndSettle();
  }

  Future<void> export(WidgetTester tester) async {
    await openMenu(tester);
    await tester.tap(find.text('Ekspor CSV'));
    await tester.pumpAndSettle();
  }

  testWidgets('stands above Keluar', (tester) async {
    await start(tester);
    await openMenu(tester);
    expect(
      tester.getCenter(find.text('Ekspor CSV')).dy,
      lessThan(tester.getCenter(find.text('Keluar')).dy),
    );
  });

  testWidgets('only on Android', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await start(tester);
    await openMenu(tester);
    expect(find.text('Keluar'), findsOneWidget);
    expect(find.text('Ekspor CSV'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('says how many were saved', (tester) async {
    await start(tester);
    await export(tester);
    expect(files.saved, hasLength(1));
    expect(find.text('2 transaksi disimpan.'), findsOneWidget);
    expect(find.text(preparing), findsNothing);
  });

  testWidgets('writes a large number with a dot', (tester) async {
    transactions.stored = [
      for (var i = 0; i < 1302; i++) testTransaction(id: 't$i'),
    ];
    await start(tester);
    await export(tester);
    expect(find.text('1.302 transaksi disimpan.'), findsOneWidget);
  });

  testWidgets('shows that it reads, and runs once', (tester) async {
    await start(tester);
    final reads = transactions.holdReads = Completer();
    await export(tester);
    // It stays for as long as it takes.
    await tester.pump(const Duration(minutes: 1));
    expect(find.text(preparing), findsOneWidget);

    await openMenu(tester);
    await tester.tap(find.text('Ekspor CSV'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Keluar'), findsOneWidget, reason: 'the menu stays open');
    await tester.tapAt(const Offset(5, 700));
    await tester.pumpAndSettle();

    reads.complete();
    transactions.holdReads = null;
    await tester.pumpAndSettle();
    expect(find.text(preparing), findsNothing);
    expect(find.text('2 transaksi disimpan.'), findsOneWidget);
    expect(files.saved, hasLength(1));

    await export(tester);
    expect(files.saved, hasLength(2));
  });

  testWidgets('says nothing when no place was picked', (tester) async {
    files.picksPlace = false;
    await start(tester);
    await export(tester);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('nothing to export', (tester) async {
    transactions.stored = [];
    await start(tester);
    await export(tester);
    expect(find.text('Belum ada transaksi untuk diekspor.'), findsOneWidget);
    expect(files.saved, isEmpty);
  });

  testWidgets('explains a failure and can be repeated', (tester) async {
    files.failNext = const AppFailure('CSV gagal disimpan. Coba tempat lain.');
    await start(tester);
    await export(tester);
    expect(find.text('CSV gagal disimpan. Coba tempat lain.'), findsOneWidget);
    expect(find.text(preparing), findsNothing);
    await export(tester);
    expect(find.text('2 transaksi disimpan.'), findsOneWidget);
  });

  testWidgets('the result is shown on another tab too', (tester) async {
    await start(tester);
    final reads = transactions.holdReads = Completer();
    await export(tester);
    // The message does not cover the tab bar.
    await tester.tap(find.byKey(const ValueKey('tab-Kategori')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Akun'), findsNothing);
    expect(find.text(preparing), findsOneWidget);
    reads.complete();
    transactions.holdReads = null;
    await tester.pumpAndSettle();
    expect(find.text('2 transaksi disimpan.'), findsOneWidget);
  });
}
