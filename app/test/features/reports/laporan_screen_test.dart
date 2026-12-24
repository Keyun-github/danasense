import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/features/budgets/domain/budget.dart';
import 'package:danasense/features/categories/domain/category.dart';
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
  final december = DateTime(2026, 12);

  late FakeWalletRepository wallets;
  late FakeCategoryRepository categories;
  late FakeTransactionRepository transactions;
  late FakeBudgetRepository budgets;

  void spend(String categoryId, int amount, {DateTime? at}) {
    transactions.stored = [
      ...transactions.stored,
      testTransaction(
        id: 't${transactions.stored.length}',
        occurredAt: at ?? DateTime(2026, 12, 10, 12),
        lines: [testLine(categoryId: categoryId, amount: amount)],
      ),
    ];
  }

  void budget(String categoryId, int amount, {DateTime? month}) {
    budgets.stored = [
      ...budgets.stored,
      Budget(categoryId: categoryId, month: month ?? december, amount: amount),
    ];
  }

  setUp(() {
    wallets = FakeWalletRepository(initial: [testWallet(isPrimary: true)]);
    categories = FakeCategoryRepository(
      initial: [
        testCategory(name: 'Makan'),
        testCategory(id: 'c2', parentId: 'c1', name: 'Kopi'),
        testCategory(id: 'c4', name: 'Transport', sortOrder: 1),
        testCategory(id: 'c5', name: 'Tagihan', sortOrder: 2),
        testCategory(id: 'c6', name: 'Lama', archived: true),
        testCategory(id: 'c7', name: 'Gaji', type: CategoryType.income),
      ],
    );
    transactions = FakeTransactionRepository();
    budgets = FakeBudgetRepository();
  });

  Future<void> open(WidgetTester tester) async {
    await pumpApp(
      tester,
      wallets: wallets,
      categories: categories,
      transactions: transactions,
      budgets: budgets,
      size: const Size(400, 1600),
    );
    await tester.tap(find.text('Pengeluaran bulan ini'));
    await tester.pumpAndSettle();
  }

  Finder row(String id) => find.byKey(ValueKey('budget-row-$id'));
  Finder inRow(String id, Finder matching) =>
      find.descendant(of: row(id), matching: matching);
  Finder inSummary(Finder matching) => find.descendant(
    of: find.byKey(const Key('budget-summary')),
    matching: matching,
  );
  Finder fill() => find.byKey(const ValueKey('budget-bar-fill'));
  Color fillColor(WidgetTester tester, Finder bar) =>
      (tester.widget<DecoratedBox>(bar).decoration as ShapeDecoration).color!;

  testWidgets('the summary and a row say what is left', (tester) async {
    spend('c1', 15000);
    spend('c2', 20000);
    budget('c1', 100000);
    await open(tester);

    expect(inSummary(find.text('Sisa Rp65.000')), findsOneWidget);
    expect(
      inSummary(find.text('Terpakai Rp35.000 dari Rp100.000')),
      findsOneWidget,
    );
    expect(inRow('c1', find.text('Makan')), findsOneWidget);
    expect(inRow('c1', find.text('Sisa Rp65.000')), findsOneWidget);
    expect(inRow('c1', find.text('Rp35.000 dari Rp100.000')), findsOneWidget);

    final track = tester.getSize(
      inRow('c1', find.byType(FractionallySizedBox)),
    );
    final bar = tester.getSize(inRow('c1', fill()));
    expect(bar.width / track.width, closeTo(0.35, 0.001));
    expect(fillColor(tester, inRow('c1', fill())), AppColors.light.selected);
  });

  testWidgets('over the budget: an icon, words and a full red bar', (
    tester,
  ) async {
    spend('c1', 155000);
    budget('c1', 100000);
    await open(tester);
    expect(inSummary(find.text('Lewat Rp55.000')), findsOneWidget);
    expect(inRow('c1', find.text('Lewat Rp55.000')), findsOneWidget);
    expect(
      inRow('c1', find.byIcon(Icons.error_outline_rounded)),
      findsOneWidget,
    );
    expect(fillColor(tester, inRow('c1', fill())), AppColors.light.danger);
    final track = tester.getSize(
      inRow('c1', find.byType(FractionallySizedBox)),
    );
    expect(tester.getSize(inRow('c1', fill())).width, track.width);
  });

  testWidgets('a month without budgets', (tester) async {
    spend('c4', 20000);
    await open(tester);
    expect(find.text('Belum ada budget untuk Desember 2026.'), findsOneWidget);
    expect(find.byKey(const Key('budget-summary')), findsNothing);
    expect(inRow('c4', find.text('Terpakai Rp20.000')), findsOneWidget);
    expect(inRow('c1', find.textContaining('Rp')), findsNothing);
    expect(row('c7'), findsNothing, reason: 'income has no budget');
    expect(row('c2'), findsNothing, reason: 'a sub is in its parent');
    expect(row('c6'), findsNothing, reason: 'archived and unused');
  });

  testWidgets('categories without a budget are listed apart', (tester) async {
    budget('c4', 50000);
    await open(tester);
    final title = tester.getTopLeft(find.text('Belum ada budget')).dy;
    expect(tester.getTopLeft(row('c4')).dy, lessThan(title));
    expect(tester.getTopLeft(row('c1')).dy, greaterThan(title));
    expect(
      tester.getTopLeft(row('c1')).dy,
      lessThan(tester.getTopLeft(row('c5')).dy),
    );
  });

  testWidgets('an archived category: a button only with a budget', (
    tester,
  ) async {
    spend('c6', 5000);
    await open(tester);
    expect(inRow('c6', find.text('Lama (diarsipkan)')), findsOneWidget);
    expect(tester.getSemantics(row('c6')), isSemantics(isButton: false));

    budget('c6', 9000);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await open(tester);
    expect(inRow('c6', find.text('Sisa Rp4.000')), findsOneWidget);
    expect(tester.getSemantics(row('c6')), isSemantics(isButton: true));
  });

  testWidgets('a row is one button for screen readers', (tester) async {
    spend('c1', 35000);
    budget('c1', 100000);
    await open(tester);
    expect(
      tester.getSemantics(row('c1')),
      isSemantics(
        label: 'Makan\nSisa Rp65.000\nRp35.000 dari Rp100.000',
        isButton: true,
        hasTapAction: true,
      ),
    );
  });

  testWidgets('another month has its own numbers, never those of this one', (
    tester,
  ) async {
    spend('c1', 35000);
    spend('c1', 80000, at: DateTime(2026, 11, 10));
    budget('c1', 100000);
    budget('c1', 90000, month: DateTime(2026, 11));
    await open(tester);

    transactions.holdReads = Completer();
    await tester.tap(find.byKey(const ValueKey('month-2026-11')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.textContaining('Rp'), findsNothing);

    transactions.holdReads!.complete();
    transactions.holdReads = null;
    await tester.pumpAndSettle();
    expect(inRow('c1', find.text('Sisa Rp10.000')), findsOneWidget);
  });

  testWidgets('a failed load can be tried again', (tester) async {
    await open(tester);
    transactions.expenseError = offline;
    await tester.tap(find.byKey(const ValueKey('month-2026-11')));
    await tester.pumpAndSettle();
    expect(find.text(offline.message), findsOneWidget);

    transactions.expenseError = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text(offline.message), findsNothing);
    expect(find.text('Belum ada budget untuk November 2026.'), findsOneWidget);
  });

  testWidgets('pull to refresh, with and without internet', (tester) async {
    budget('c1', 100000);
    await open(tester);
    Future<void> pull() async {
      await tester.fling(find.text('Laporan'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
    }

    spend('c1', 35000);
    await pull();
    expect(inRow('c1', find.text('Sisa Rp65.000')), findsOneWidget);

    wallets.listError = offline;
    transactions.expenseError = offline;
    await pull();
    expect(find.text(offline.message), findsOneWidget);
    expect(inRow('c1', find.text('Sisa Rp65.000')), findsOneWidget);
  });

  testWidgets('it opens on this month again', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('month-2026-11')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengeluaran bulan ini'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada budget untuk Desember 2026.'), findsOneWidget);
  });
}
