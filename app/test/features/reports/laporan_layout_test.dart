import 'package:danasense/core/widgets/solid/solid_surface.dart';
import 'package:danasense/features/budgets/domain/budget.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_budget_repository.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_transaction_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/real_font.dart';
import '../../helpers/theme_harness.dart';

/// Beranda, Laporan and the budget sheet on a narrow phone with the app font.
void main() {
  const huge = 999999999999;
  const longName = 'Perlengkapan rumah tangga dan kebersihan'; // 40 characters
  final december = DateTime(2026, 12);
  final november = DateTime(2026, 11);

  setUpAll(loadAppFont);

  /// Amounts are whole and on the screen, and nothing overflows. With [unbroken]
  /// each amount is also on one line.
  void expectAmountsShown(
    WidgetTester tester,
    String where, {
    required bool unbroken,
    Finder? within,
  }) {
    expect(tester.takeException(), isNull, reason: where);
    final width = tester.view.physicalSize.width;
    final amounts = within == null
        ? find.textContaining('Rp')
        : find.descendant(of: within, matching: find.textContaining('Rp'));
    expect(amounts, findsWidgets, reason: where);
    for (final element in amounts.evaluate()) {
      final finder = find.byElementPredicate((e) => e == element);
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(of: finder, matching: find.byType(RichText)),
      );
      final label = '$where: ${text.text.toPlainText()}';
      final rect = tester.getRect(finder);
      expect(rect.left, greaterThanOrEqualTo(0), reason: label);
      expect(rect.right, lessThanOrEqualTo(width), reason: label);
      expect(text.didExceedMaxLines, isFalse, reason: label);
      if (!unbroken) continue;
      final plain = text.text.toPlainText();
      for (final match in RegExp(r'Rp[\d.]*\d').allMatches(plain)) {
        double top(int offset) => text
            .getBoxesForSelection(
              TextSelection(baseOffset: offset, extentOffset: offset + 1),
            )
            .first
            .top;
        expect(top(match.start), top(match.end - 1), reason: '$label is split');
      }
    }
  }

  for (final (scale, dark, amount) in [
    (1.0, false, huge),
    (2.0, false, 12500000),
    // Wider than the screen, so these may take two lines.
    (2.0, true, huge),
  ]) {
    testWidgets('320 dp, text $scale, ${dark ? 'dark' : 'light'}, $amount', (
      tester,
    ) async {
      final unbroken = scale == 1 || amount != huge;
      useTextScale(tester, scale);
      if (dark) useDarkMode(tester);
      await pumpApp(
        tester,
        wallets: FakeWalletRepository(
          initial: [testWallet(isPrimary: true, balance: amount)],
        ),
        categories: FakeCategoryRepository(
          initial: [
            testCategory(name: longName),
            testCategory(id: 'c2', parentId: 'c1', name: longName),
            testCategory(id: 'c4', name: 'Transport', sortOrder: 1),
            testCategory(id: 'c5', name: longName, sortOrder: 2),
          ],
        ),
        transactions: FakeTransactionRepository(
          initial: [
            testTransaction(
              lines: [
                testLine(amount: amount),
                testLine(categoryId: 'c2', amount: amount),
                testLine(categoryId: 'c5', amount: amount),
              ],
            ),
            testTransaction(
              id: 't2',
              occurredAt: DateTime(2026, 11, 5),
              lines: [testLine(amount: amount)],
            ),
          ],
        ),
        budgets: FakeBudgetRepository(
          initial: [
            Budget(categoryId: 'c1', month: december, amount: amount),
            Budget(categoryId: 'c4', month: december, amount: amount),
            Budget(categoryId: 'c5', month: november, amount: amount),
          ],
        ),
        size: const Size(320, 4000),
      );
      expectAmountsShown(
        tester,
        'the month card',
        unbroken: unbroken,
        within: find.ancestor(
          of: find.byKey(const Key('month-expense')),
          matching: find.byType(SolidSurface),
        ),
      );

      await tester.tap(find.byKey(const Key('month-expense')));
      await tester.pumpAndSettle();
      expect(find.text('Salin dari bulan lalu'), findsOneWidget);
      expectAmountsShown(tester, 'Budget', unbroken: unbroken);

      await tester.tap(find.byKey(const ValueKey('budget-row-c1')));
      await tester.pumpAndSettle();
      expect(find.text('Hapus budget'), findsOneWidget);
      expectAmountsShown(tester, 'the sheet', unbroken: unbroken);
      await tester.tap(find.byTooltip('Batal'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Grafik'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('share-c1')));
      await tester.pumpAndSettle();
      expect(find.text('Tanpa sub-kategori'), findsOneWidget);
      expectAmountsShown(tester, 'Grafik', unbroken: unbroken);
    });
  }
}
