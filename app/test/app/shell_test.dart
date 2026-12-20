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
    await tester.tap(
      find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)),
    );
    await tester.pumpAndSettle();
  }

  Finder bar() => find.byKey(const ValueKey('glass-tab-bar'));

  testWidgets('a blurred glass capsule holds NavigationBar with four tabs', (
    tester,
  ) async {
    await pumpApp(tester, wallets: someWallet(), categories: someCategory());
    expect(
      find.descendant(of: bar(), matching: find.byType(NavigationBar)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bar(), matching: find.byType(NavigationDestination)),
      findsNWidgets(4),
    );
    expect(
      find.descendant(of: bar(), matching: find.byType(BackdropFilter)),
      findsOneWidget,
    );
  });

  testWidgets('floats 16 dp from the sides and above the system inset', (
    tester,
  ) async {
    useBottomInset(tester, 48);
    await pumpApp(tester, wallets: someWallet(), categories: someCategory());
    final rect = tester.getRect(bar());
    expect(rect.left, 16);
    expect(rect.right, 400 - 16);
    expect(rect.bottom, 800 - 48 - 16);
    expect(rect.height, 62);
  });

  testWidgets('the bar is at most 440 dp wide and centered', (tester) async {
    await pumpApp(
      tester,
      wallets: someWallet(),
      categories: someCategory(),
      size: const Size(1000, 800),
    );
    final rect = tester.getRect(bar());
    expect(rect.width, 440);
    expect(rect.center.dx, 500);
  });

  testWidgets('on a phone the bar still spans 16 to 384', (tester) async {
    await pumpApp(tester, wallets: someWallet(), categories: someCategory());
    final rect = tester.getRect(bar());
    expect(rect.left, 16);
    expect(rect.right, 384);
  });

  testWidgets(
    'Beranda and Kategori buttons and the last wallet stay above the bar',
    (tester) async {
      useBottomInset(tester, 48);
      final many = FakeWalletRepository(
        initial: [
          testWallet(isPrimary: true),
          // Wallets sort by name, so pad the numbers to keep 'Dompet 14' last.
          for (var i = 2; i <= 14; i++)
            testWallet(
              id: 'w$i',
              name: 'Dompet ${i.toString().padLeft(2, '0')}',
            ),
        ],
      );
      await pumpApp(tester, wallets: many, categories: someCategory());
      final top = tester.getRect(bar()).top;
      expect(
        tester.getRect(find.byType(FloatingActionButton)).bottom,
        lessThanOrEqualTo(top),
      );
      await goTo(tester, 'Kategori');
      expect(
        tester.getRect(find.byType(FloatingActionButton)).bottom,
        lessThanOrEqualTo(top),
      );
      await goTo(tester, 'Dompet');
      await tester.fling(find.byType(ListView), const Offset(0, -3000), 3000);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text('Dompet 14')).bottom,
        lessThanOrEqualTo(top),
      );
    },
  );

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
}
