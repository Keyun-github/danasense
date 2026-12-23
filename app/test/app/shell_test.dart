import 'package:danasense/core/widgets/glass/large_title_scaffold.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fake_category_repository.dart';
import '../helpers/fake_wallet_repository.dart';
import '../helpers/fixtures.dart';
import '../helpers/theme_harness.dart';

void main() {
  FakeWalletRepository someWallet() =>
      FakeWalletRepository(initial: [testWallet(isPrimary: true)]);
  FakeCategoryRepository someCategory() =>
      FakeCategoryRepository(initial: [testCategory()]);

  Future<void> goTo(WidgetTester tester, String tab) async {
    await tester.tap(find.byKey(ValueKey('tab-$tab')));
    await tester.pumpAndSettle();
  }

  Finder bar() => find.byKey(const ValueKey('glass-tab-bar'));

  testWidgets('the bar floats 16 dp above a 48-dp inset', (tester) async {
    useBottomInset(tester, 48);
    await pumpApp(tester, wallets: someWallet(), categories: someCategory());
    final rect = tester.getRect(bar());
    expect(rect.bottom, 800 - 48 - 16);
    expect(rect.height, 64);
  });

  testWidgets('on a wide screen it stays centred and within 440', (
    tester,
  ) async {
    await pumpApp(
      tester,
      wallets: someWallet(),
      categories: someCategory(),
      size: const Size(1000, 800),
    );
    final rect = tester.getRect(bar());
    expect(rect.width, lessThanOrEqualTo(440));
    expect(rect.center.dx, 500);
  });

  testWidgets('switching tabs changes the screen', (tester) async {
    await pumpApp(tester, wallets: someWallet(), categories: someCategory());
    await goTo(tester, 'Dompet');
    expect(find.widgetWithText(LargeTitleScaffold, 'Dompet'), findsOneWidget);
  });

  testWidgets('Kategori button and the end of Dompet stay above the bar', (
    tester,
  ) async {
    useBottomInset(tester, 48);
    final many = FakeWalletRepository(
      initial: [
        testWallet(isPrimary: true),
        // Wallets sort by name, so pad the numbers to keep 'Dompet 14' last.
        for (var i = 2; i <= 14; i++)
          testWallet(id: 'w$i', name: 'Dompet ${i.toString().padLeft(2, '0')}'),
      ],
    );
    await pumpApp(tester, wallets: many, categories: someCategory());
    final top = tester.getRect(bar()).top;
    await goTo(tester, 'Kategori');
    expect(
      tester.getRect(find.byTooltip('Kategori baru')).bottom,
      lessThanOrEqualTo(top),
    );
    await goTo(tester, 'Dompet');
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, -3000),
      3000,
    );
    await tester.pumpAndSettle();
    // The footnote is the last thing on the page.
    expect(
      tester.getRect(find.textContaining('Saldo dihitung dari')).bottom,
      lessThanOrEqualTo(top),
    );
  });

  testWidgets('large text does not overflow the bar', (tester) async {
    useTextScale(tester, 2.0);
    await pumpApp(
      tester,
      wallets: someWallet(),
      categories: someCategory(),
      size: const Size(360, 640),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a SnackBar floats above the bar', (tester) async {
    await pumpApp(tester, wallets: someWallet(), categories: someCategory());
    final context = tester.element(bar());
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Halo')));
    await tester.pumpAndSettle();
    final snack = find.byType(SnackBar);
    expect(
      tester.getRect(snack).bottom,
      lessThanOrEqualTo(tester.getRect(bar()).top),
    );
    expect(
      tester
          .widget<Material>(
            find.descendant(of: snack, matching: find.byType(Material)).first,
          )
          .shape,
      isA<StadiumBorder>(),
    );
  });
}
