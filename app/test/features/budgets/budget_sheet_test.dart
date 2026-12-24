import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:danasense/features/budgets/domain/budget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_budget_repository.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_transaction_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/real_font.dart';
import '../../helpers/sheet_error.dart';

void main() {
  const offline = AppFailure('Tidak ada koneksi internet. Coba lagi.');
  final december = DateTime(2026, 12);
  final november = DateTime(2026, 11);

  late FakeTransactionRepository transactions;
  late FakeBudgetRepository budgets;

  Budget budget(String id, int amount, [DateTime? month]) =>
      Budget(categoryId: id, month: month ?? december, amount: amount);

  setUp(() {
    transactions = FakeTransactionRepository(
      initial: [
        testTransaction(
          occurredAt: DateTime(2026, 12, 10, 12),
          lines: [testLine(amount: 35000)],
        ),
        testTransaction(
          id: 't2',
          occurredAt: DateTime(2026, 11, 10, 12),
          lines: [testLine(amount: 80000)],
        ),
      ],
    );
    budgets = FakeBudgetRepository();
  });

  Future<void> openLaporan(WidgetTester tester) async {
    await pumpApp(
      tester,
      wallets: FakeWalletRepository(initial: [testWallet(isPrimary: true)]),
      categories: FakeCategoryRepository(
        initial: [
          testCategory(name: 'Makan'),
          testCategory(id: 'c4', name: 'Transport', sortOrder: 1),
          testCategory(id: 'c5', name: 'Tagihan', sortOrder: 2),
        ],
      ),
      transactions: transactions,
      budgets: budgets,
      size: const Size(400, 1600),
    );
    await tester.tap(find.text('Pengeluaran bulan ini'));
    await tester.pumpAndSettle();
  }

  Finder row(String id) => find.byKey(ValueKey('budget-row-$id'));
  Finder inRow(String id, String text) =>
      find.descendant(of: row(id), matching: find.text(text));
  final field = find.byKey(const Key('budget-field'));
  final save = find.widgetWithText(FilledButton, 'Simpan');
  final copy = find.byKey(const Key('copy-budgets'));

  Future<void> openSheet(WidgetTester tester, String id) async {
    await openLaporan(tester);
    await tester.tap(row(id));
    await tester.pumpAndSettle();
  }

  bool canSave(WidgetTester tester) =>
      tester.widget<FilledButton>(save).onPressed != null;

  testWidgets('a new budget', (tester) async {
    await openSheet(tester, 'c1');
    expect(find.text('Budget Makan'), findsOneWidget);
    expect(find.text('Hapus budget'), findsNothing);

    await tester.enterText(field, '1500000');
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(budgets.stored, [budget('c1', 1500000)]);
    expect(field, findsNothing);
    expect(find.text('Budget disimpan'), findsOneWidget);
    expect(inRow('c1', 'Sisa Rp1.465.000'), findsOneWidget);
  });

  testWidgets('changing one starts from its amount', (tester) async {
    budgets.stored = [budget('c1', 100000)];
    await openSheet(tester, 'c1');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '100.000',
    );
    await tester.enterText(field, '50000');
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(budgets.stored, [budget('c1', 50000)]);
    expect(inRow('c1', 'Sisa Rp15.000'), findsOneWidget);
  });

  testWidgets('an empty or zero amount cannot be saved', (tester) async {
    await openSheet(tester, 'c1');
    expect(canSave(tester), isFalse);
    await tester.enterText(field, '0');
    await tester.pump();
    expect(canSave(tester), isFalse);
    await tester.enterText(field, '1');
    await tester.pump();
    expect(canSave(tester), isTrue);
  });

  testWidgets('deleting asks first', (tester) async {
    budgets.stored = [budget('c1', 100000)];
    await openSheet(tester, 'c1');
    await tester.tap(find.text('Hapus budget'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus budget?'), findsOneWidget);
    expect(
      find.text('Pengeluaran di kategori ini tidak ikut terhapus.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(TextButton, 'Batal'));
    await tester.pumpAndSettle();
    expect(budgets.calls, isEmpty);

    await tester.tap(find.text('Hapus budget'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(budgets.stored, isEmpty);
    expect(field, findsNothing);
    expect(find.text('Budget dihapus'), findsOneWidget);
    expect(inRow('c1', 'Terpakai Rp35.000'), findsOneWidget);
  });

  testWidgets('a failed save keeps what was typed', (tester) async {
    await openSheet(tester, 'c1');
    await tester.enterText(field, '90000');
    await tester.pump();
    budgets.failNext = offline;
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text(offline.message), findsOneWidget);
    expectErrorShown(tester, 'budget-error');
    expect(find.text('90.000'), findsOneWidget);

    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(budgets.stored, [budget('c1', 90000)]);
    expect(field, findsNothing);
  });

  testWidgets('a failed delete says so in the sheet', (tester) async {
    budgets.stored = [budget('c1', 100000)];
    await openSheet(tester, 'c1');
    budgets.failNext = offline;
    await tester.tap(find.text('Hapus budget'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expectErrorShown(tester, 'budget-error');
    expect(budgets.stored, hasLength(1));
    expect(canSave(tester), isTrue);
  });

  testWidgets('a lost reply can be repeated', (tester) async {
    await openSheet(tester, 'c1');
    await tester.enterText(field, '90000');
    await tester.pump();
    budgets.loseNextReply = true;
    await tester.tap(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(budgets.stored, [budget('c1', 90000)]);
    expect(find.text('Budget disimpan'), findsOneWidget);
  });

  testWidgets('two taps save once', (tester) async {
    await openSheet(tester, 'c1');
    await tester.enterText(field, '90000');
    await tester.pump();
    budgets.hold = Completer();
    await tester.tap(save);
    await tester.tap(save);
    await tester.pump();
    expect(canSave(tester), isFalse);
    budgets.hold!.complete();
    await tester.pumpAndSettle();
    expect(budgets.calls, ['save:c1:2026-12-01:90000']);
  });

  testWidgets('going back during a save closes only the sheet', (tester) async {
    await openSheet(tester, 'c1');
    await tester.enterText(field, '90000');
    await tester.pump();
    budgets.hold = Completer();
    await tester.tap(save);
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(field, findsNothing);

    budgets.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Laporan'), findsOneWidget);
    expect(find.text('Budget disimpan'), findsOneWidget);
    expect(inRow('c1', 'Sisa Rp55.000'), findsOneWidget);
  });

  group('Salin dari bulan lalu', () {
    testWidgets('is absent without anything to copy', (tester) async {
      budgets.stored = [budget('c1', 1), budget('c1', 2, november)];
      await openLaporan(tester);
      expect(copy, findsNothing);
    });

    testWidgets('adds the missing ones and leaves the others', (tester) async {
      budgets.stored = [
        budget('c1', 100000),
        budget('c1', 70000, november),
        budget('c4', 40000, november),
        budget('c5', 60000, november),
      ];
      await openLaporan(tester);
      expect(find.text('Salin dari bulan lalu'), findsOneWidget);
      await tester.tap(copy);
      await tester.pumpAndSettle();
      expect(
        budgets.stored.where((b) => b.month == december),
        unorderedEquals([
          budget('c1', 100000),
          budget('c4', 40000),
          budget('c5', 60000),
        ]),
      );
      expect(find.text('2 budget disalin dari November 2026.'), findsOneWidget);
      expect(copy, findsNothing);
      expect(inRow('c4', 'Sisa Rp40.000'), findsOneWidget);
    });

    testWidgets('two taps copy once', (tester) async {
      budgets.stored = [budget('c4', 40000, november)];
      await openLaporan(tester);
      budgets.hold = Completer();
      await tester.tap(copy);
      await tester.tap(copy);
      await tester.pump();
      expect(tester.widget<OutlinedButton>(copy).onPressed, isNull);
      budgets.hold!.complete();
      await tester.pumpAndSettle();
      expect(budgets.calls, ['copy:1']);
    });

    testWidgets('a failure is said and can be tried again', (tester) async {
      budgets.stored = [budget('c4', 40000, november)];
      await openLaporan(tester);
      budgets.failNext = offline;
      await tester.tap(copy);
      await tester.pumpAndSettle();
      expect(find.text(offline.message), findsOneWidget);
      expect(tester.widget<OutlinedButton>(copy).onPressed, isNotNull);
    });
  });

  // Last: the font stays loaded.
  group('with the app font', () {
    setUpAll(loadAppFont);

    testWidgets('it shows this month and the month before', (tester) async {
      await openSheet(tester, 'c1');
      final sheet = tester.getRect(find.byKey(const Key('sheet')));
      for (final (label, amount) in [
        ('Terpakai di Desember 2026', 'Rp35.000'),
        ('Terpakai di November 2026', 'Rp80.000'),
      ]) {
        final left = tester.getRect(find.text(label));
        final right = tester.getRect(find.text(amount));
        expect(left.center.dy, right.center.dy, reason: 'one line');
        expect(
          right.right,
          closeTo(sheet.right - 32, 0.01),
          reason: 'its column',
        );
      }
    });
  });
}
