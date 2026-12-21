import 'package:danasense/app/setup_status.dart';
import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/features/home/balance_hero.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/theme_harness.dart';

const complete = SetupStatus(
  userId: 'u1',
  hasActiveWallet: true,
  hasActiveExpenseCategory: true,
);
const noCategory = SetupStatus(
  userId: 'u1',
  hasActiveWallet: true,
  hasActiveExpenseCategory: false,
);

Widget hero(SetupStatus? status) => BalanceHero(
  wallets: [testWallet(balance: 1000000)],
  status: status,
  onAdd: () {},
);

Finder tambah() => find.widgetWithText(FilledButton, 'Tambah');

void main() {
  testWidgets('Tambah and Scan share a row when Scan fits', (tester) async {
    await pumpThemed(tester, hero(complete));
    final scan = find.widgetWithText(FilledButton, 'Scan');
    expect(scan, findsOneWidget);
    expect(tester.getTopLeft(tambah()).dy, tester.getTopLeft(scan).dy);
    expect(tester.getSize(tambah()).height, 52);
  });

  testWidgets('they stack when the Scan label does not fit', (tester) async {
    await pumpThemed(tester, hero(noCategory), size: const Size(360, 800));
    final scan = find.widgetWithText(FilledButton, 'Buat kategori dulu');
    expect(
      tester.getBottomLeft(tambah()).dy,
      lessThanOrEqualTo(tester.getTopLeft(scan).dy),
    );
    expect(tester.getSize(tambah()).width, tester.getSize(scan).width);
    expect(tester.getSize(tambah()).width, 360 - 2 * 20);
  });

  testWidgets('no status: only Tambah', (tester) async {
    await pumpThemed(tester, hero(null));
    expect(tambah(), findsOneWidget);
    expect(find.byIcon(Icons.document_scanner), findsNothing);
  });

  testWidgets('200% text on 360 dp stacks and does not overflow', (
    tester,
  ) async {
    useTextScale(tester, 2.0);
    await pumpThemed(tester, hero(complete), size: const Size(360, 800));
    expect(tester.takeException(), isNull);
    final scan = find.widgetWithText(FilledButton, 'Scan');
    expect(
      tester.getBottomLeft(tambah()).dy,
      lessThanOrEqualTo(tester.getTopLeft(scan).dy),
    );
  });

  testWidgets('dark mode: the card is #2C2C2E and the text stays white', (
    tester,
  ) async {
    useDarkMode(tester);
    await pumpThemed(tester, hero(complete));
    final fill = find.ancestor(
      of: find.text('Total saldo'),
      matching: find.byKey(const ValueKey('solid-fill')),
    );
    final decoration =
        tester.widget<DecoratedBox>(fill.first).decoration as ShapeDecoration;
    expect(decoration.color, const Color(0xFF2C2C2E));
    expect(decoration.color, AppColors.dark.hero);
    expect(
      tester.widget<Text>(find.text('Dari 1 dompet aktif')).style!.color,
      AppColors.dark.onHeroSecondary,
    );
  });
}
