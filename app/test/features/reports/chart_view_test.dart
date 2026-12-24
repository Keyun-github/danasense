import 'package:danasense/core/dates.dart';
import 'package:danasense/core/theme/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_transaction_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/theme_harness.dart';

void main() {
  late FakeTransactionRepository transactions;

  void spend(String categoryId, int amount, {DateTime? month}) {
    final at = month ?? DateTime(2026, 12);
    transactions.stored = [
      ...transactions.stored,
      testTransaction(
        id: 't${transactions.stored.length}',
        occurredAt: DateTime(at.year, at.month, 10, 12),
        lines: [testLine(categoryId: categoryId, amount: amount)],
      ),
    ];
  }

  setUp(() => transactions = FakeTransactionRepository());

  Future<void> open(WidgetTester tester) async {
    await pumpApp(
      tester,
      wallets: FakeWalletRepository(initial: [testWallet(isPrimary: true)]),
      categories: FakeCategoryRepository(
        initial: [
          testCategory(name: 'Makan'),
          testCategory(id: 'c2', parentId: 'c1', name: 'Kopi'),
          testCategory(id: 'c3', parentId: 'c1', name: 'Dapur', sortOrder: 1),
          testCategory(id: 'c4', name: 'Transport', sortOrder: 1),
          testCategory(id: 'c5', name: 'Tagihan', sortOrder: 2),
          testCategory(id: 'c6', name: 'Lama', archived: true),
        ],
      ),
      transactions: transactions,
      size: const Size(400, 1600),
    );
    await tester.tap(find.text('Pengeluaran bulan ini'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grafik'));
    await tester.pumpAndSettle();
  }

  Finder share(String id) => find.byKey(ValueKey('share-$id'));
  Finder inShare(String id, String text) =>
      find.descendant(of: share(id), matching: find.text(text));
  double shareWidth(WidgetTester tester, String id) =>
      tester.getSize(find.byKey(ValueKey('share-bar-$id'))).width;
  String keyOf(DateTime month) => toDbDate(month).substring(0, 7);
  Finder trend(DateTime month) => find.byKey(ValueKey('trend-${keyOf(month)}'));
  Finder trendBar(DateTime month) =>
      find.byKey(ValueKey('trend-bar-${keyOf(month)}'));
  double trendHeight(WidgetTester tester, DateTime month) =>
      tester.getSize(trendBar(month)).height;
  Color trendColor(WidgetTester tester, DateTime month) =>
      (tester.widget<DecoratedBox>(trendBar(month)).decoration as BoxDecoration)
          .color!;
  String trendValue(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('trend-value'))).data!;

  testWidgets('Laporan starts with Budget; Grafik replaces it', (tester) async {
    spend('c1', 1000);
    await open(tester);
    expect(find.byKey(const ValueKey('budget-row-c1')), findsNothing);
    expect(share('c1'), findsOneWidget);
    await tester.tap(find.text('Budget'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('budget-row-c1')), findsOneWidget);
    expect(share('c1'), findsNothing);
  });

  testWidgets('largest first, with the part of the month', (tester) async {
    spend('c5', 200);
    spend('c4', 30000);
    spend('c1', 60000);
    await open(tester);
    expect(find.text('Pengeluaran per kategori'), findsOneWidget);
    expect(find.text('Rp90.200'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Rp90.200')).dx,
      tester.getTopLeft(share('c1')).dx + 16,
      reason: 'the total starts at the left, like the other cards',
    );
    for (final (id, name, amount, percent) in [
      ('c1', 'Makan', 'Rp60.000', '67%'),
      ('c4', 'Transport', 'Rp30.000', '33%'),
      ('c5', 'Tagihan', 'Rp200', '<1%'),
    ]) {
      expect(inShare(id, name), findsOneWidget);
      expect(inShare(id, amount), findsOneWidget);
      expect(inShare(id, percent), findsOneWidget);
    }
    final tops = [
      for (final id in ['c1', 'c4', 'c5']) tester.getTopLeft(share(id)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(
      shareWidth(tester, 'c4') / shareWidth(tester, 'c1'),
      closeTo(0.5, 0.001),
    );
    expect(shareWidth(tester, 'c5'), greaterThanOrEqualTo(2));
  });

  testWidgets('a category opens to show its subs', (tester) async {
    spend('c1', 10000);
    spend('c2', 20000);
    spend('c3', 30000);
    spend('c4', 40000);
    await open(tester);
    expect(find.text('Kopi'), findsNothing);
    await tester.tap(share('c1'));
    await tester.pumpAndSettle();
    expect(inShare('c3', 'Dapur'), findsOneWidget);
    expect(inShare('c3', '30%'), findsOneWidget);
    expect(inShare('c2', 'Rp20.000'), findsOneWidget);
    expect(inShare('c1-direct', 'Tanpa sub-kategori'), findsOneWidget);
    expect(inShare('c1-direct', '10%'), findsOneWidget);
    expect(
      tester.getTopLeft(share('c1-direct')).dy,
      lessThan(tester.getTopLeft(share('c4')).dy),
    );
    await tester.tap(share('c1'));
    await tester.pumpAndSettle();
    expect(find.text('Kopi'), findsNothing);
  });

  testWidgets('only a category with something inside is a button', (
    tester,
  ) async {
    spend('c2', 20000);
    spend('c4', 40000);
    await open(tester);
    expect(
      tester.getSemantics(share('c1')),
      isSemantics(
        label: 'Makan, Rp20.000, 33%',
        isButton: true,
        hasTapAction: true,
        hasExpandedState: true,
        isExpanded: false,
      ),
    );
    expect(
      tester.getSemantics(share('c4')),
      isSemantics(
        label: 'Transport, Rp40.000, 67%',
        isButton: false,
        hasTapAction: false,
      ),
    );
  });

  testWidgets('archived and unknown categories have a name', (tester) async {
    spend('c6', 5000);
    spend('cX', 3000);
    await open(tester);
    expect(inShare('c6', 'Lama (diarsipkan)'), findsOneWidget);
    expect(inShare('other', 'Kategori lain'), findsOneWidget);
  });

  testWidgets('the trend has six months, this one dark', (tester) async {
    spend('c1', 90000);
    spend('c1', 45000, month: DateTime(2026, 11));
    spend('c1', 30000, month: DateTime(2026, 7));
    await open(tester);
    expect(find.text('Tren 6 bulan'), findsOneWidget);
    for (final (month, name) in [
      (7, 'Jul'),
      (8, 'Agu'),
      (9, 'Sep'),
      (10, 'Okt'),
      (11, 'Nov'),
      (12, 'Des'),
    ]) {
      expect(
        find.descendant(
          of: trend(DateTime(2026, month)),
          matching: find.text(name),
        ),
        findsOneWidget,
      );
    }
    expect(trend(DateTime(2026, 6)), findsNothing);
    final tallest = trendHeight(tester, DateTime(2026, 12));
    expect(
      trendHeight(tester, DateTime(2026, 11)) / tallest,
      closeTo(0.5, 0.01),
    );
    expect(
      trendHeight(tester, DateTime(2026, 7)) / tallest,
      closeTo(1 / 3, 0.01),
    );
    expect(trendHeight(tester, DateTime(2026, 10)), 0);
    expect(
      tester.getBottomLeft(trendBar(DateTime(2026, 7))).dy,
      tester.getBottomLeft(trendBar(DateTime(2026, 12))).dy,
    );
    expect(trendColor(tester, DateTime(2026, 12)), AppColors.light.selected);
    expect(trendColor(tester, DateTime(2026, 11)), AppColors.light.ink3);
  });

  testWidgets('tapping a bar shows its amount, again goes back', (
    tester,
  ) async {
    spend('c1', 90200);
    await open(tester);
    expect(trendValue(tester), 'Desember 2026 · Rp90.200');
    await tester.tap(trend(DateTime(2026, 10)));
    await tester.pumpAndSettle();
    expect(trendValue(tester), 'Oktober 2026 · Rp0');
    await tester.tap(trend(DateTime(2026, 10)));
    await tester.pumpAndSettle();
    expect(trendValue(tester), 'Desember 2026 · Rp90.200');
  });

  testWidgets('another month forgets the tapped bar, and stays on Grafik', (
    tester,
  ) async {
    spend('c1', 90200);
    spend('c1', 700, month: DateTime(2026, 11));
    await open(tester);
    await tester.tap(trend(DateTime(2026, 10)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('month-2026-11')));
    await tester.pumpAndSettle();
    expect(trendValue(tester), 'November 2026 · Rp700');
  });

  testWidgets('a month without spending', (tester) async {
    spend('c1', 700, month: DateTime(2026, 11));
    await open(tester);
    expect(
      find.text('Belum ada pengeluaran di Desember 2026.'),
      findsOneWidget,
    );
    expect(find.text('Pengeluaran per kategori'), findsNothing);
    expect(find.text('Tren 6 bulan'), findsOneWidget);
  });

  testWidgets('six months without spending have no trend', (tester) async {
    await open(tester);
    expect(
      find.text('Belum ada pengeluaran di Desember 2026.'),
      findsOneWidget,
    );
    expect(find.text('Tren 6 bulan'), findsNothing);
  });

  testWidgets('a bar of the trend is a large button with words', (
    tester,
  ) async {
    spend('c1', 700);
    await open(tester);
    final october = trend(DateTime(2026, 10));
    expect(
      tester.getSemantics(october),
      isSemantics(
        label: 'Oktober 2026, Rp0',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(tester.getSize(october).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(october).width, greaterThanOrEqualTo(48));
  });

  testWidgets('high contrast darkens the other bars', (tester) async {
    useHighContrast(tester);
    spend('c1', 700);
    spend('c1', 700, month: DateTime(2026, 11));
    await open(tester);
    expect(trendColor(tester, DateTime(2026, 11)), AppColors.light.ink2);
  });
}
