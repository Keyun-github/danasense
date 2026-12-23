import 'package:danasense/features/wallets/domain/wallet.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/real_font.dart';
import '../../helpers/theme_harness.dart';

/// The wallet row on 360 dp, measured with the app font: a file of its own
/// because a loaded font stays loaded.
void main() {
  setUpAll(loadAppFont);

  // Wallet name, its caption, its balance.
  const rows = [
    ('BCA', 'Dompet utama', 'Rp8.250.000'),
    ('GoPay', 'E-wallet', 'Rp50.000'),
    ('Dompet tunai', 'Tunai', 'Rp200.000'),
    ('Mandiri', 'Bank', 'Rp12.500.000'),
  ];

  Future<void> open(WidgetTester tester, String tab, double scale) async {
    useTextScale(tester, scale);
    await pumpApp(
      tester,
      // Tall, so every row is built at large text sizes.
      size: const Size(360, 2400),
      wallets: FakeWalletRepository(
        initial: [
          testWallet(id: 'bca', isPrimary: true, balance: 8250000),
          testWallet(
            id: 'gopay',
            name: 'GoPay',
            kind: WalletKind.ewallet,
            balance: 50000,
          ),
          testWallet(
            id: 'tunai',
            name: 'Dompet tunai',
            kind: WalletKind.cash,
            balance: 200000,
          ),
          testWallet(id: 'mandiri', name: 'Mandiri', balance: 12500000),
        ],
      ),
      categories: FakeCategoryRepository(initial: [testCategory()]),
    );
    if (tab != 'Beranda') {
      await tester.tap(find.byKey(ValueKey('tab-$tab')));
      await tester.pumpAndSettle();
    }
  }

  for (final tab in ['Dompet', 'Beranda']) {
    testWidgets('$tab at 100%: the amount sits on the name\'s row', (
      tester,
    ) async {
      await open(tester, tab, 1);
      for (final (name, caption, balance) in rows) {
        final amount = tester.getRect(find.text(balance));
        final title = tester.getRect(find.text(name));
        final sub = tester.getRect(find.text(caption));
        expect(amount.left, greaterThan(title.right), reason: name);
        expect(amount.center.dy, greaterThan(title.top), reason: name);
        expect(amount.center.dy, lessThan(sub.bottom), reason: name);
      }
    });

    for (final scale in [1.15, 2.0]) {
      testWidgets('$tab at ${(scale * 100).round()}%: names stay whole', (
        tester,
      ) async {
        await open(tester, tab, scale);
        expect(tester.takeException(), isNull);
        var stacked = 0;
        for (final (name, caption, balance) in rows) {
          final amount = tester.getRect(find.text(balance));
          final subtitle = tester.getRect(find.text(caption));
          final title = tester.getRect(find.text(name));
          // Beside the name and caption, or wholly below them.
          if (amount.left < title.right || amount.left < subtitle.right) {
            stacked++;
            expect(
              amount.top,
              greaterThanOrEqualTo(subtitle.bottom),
              reason: name,
            );
          }
          for (final label in [name, caption]) {
            expectWholeWords(tester, label);
            expect(
              tester
                  .renderObject<RenderParagraph>(find.text(label))
                  .didExceedMaxLines,
              isFalse,
              reason: label,
            );
          }
        }
        // Beranda has no menu button, so at 115% every word still fits.
        final allFit = tab == 'Beranda' && scale < 2;
        expect(stacked, allFit ? 0 : greaterThan(0));
      });
    }

    testWidgets('$tab at 200%: the amount sits below the caption', (
      tester,
    ) async {
      await open(tester, tab, 2);
      for (final (name, caption, balance) in rows) {
        final amount = tester.getRect(find.text(balance));
        final sub = tester.getRect(find.text(caption));
        expect(amount.top, greaterThanOrEqualTo(sub.bottom), reason: name);
        expect(
          amount.left,
          closeTo(tester.getRect(find.text(name)).left, 0.5),
          reason: name,
        );
      }
    });
  }
}
