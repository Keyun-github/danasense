import 'package:danasense/core/errors.dart';
import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/features/wallets/domain/wallet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/theme_harness.dart';

void main() {
  late FakeWalletRepository wallets;

  Future<void> openDompet(WidgetTester tester) async {
    wallets = FakeWalletRepository(
      initial: [
        testWallet(id: 'bca', isPrimary: true, balance: 1500000),
        testWallet(
          id: 'gopay',
          name: 'GoPay',
          kind: WalletKind.ewallet,
          balance: 50000,
        ),
        testWallet(id: 'lama', name: 'Lama', archived: true),
      ],
    );
    await pumpApp(
      tester,
      wallets: wallets,
      categories: FakeCategoryRepository(initial: [testCategory()]),
    );
    await tester.tap(find.byKey(const ValueKey('tab-Dompet')));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String id, String action) async {
    await tester.tap(find.byKey(Key('wallet-menu-$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  testWidgets('shows balances, the primary star and the archive', (
    tester,
  ) async {
    await openDompet(tester);
    expect(find.text('Rp1.500.000'), findsOneWidget);
    expect(find.text('Rp50.000'), findsOneWidget);
    expect(find.byKey(const Key('primary-star-bca')), findsOneWidget);
    expect(find.byIcon(Icons.star), findsOneWidget);

    expect(find.text('Lama'), findsNothing);
    await tester.tap(find.text('Diarsipkan (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Lama'), findsOneWidget);
  });

  // Spec §6.1: balances stay ink. Inside a ListTile trailing slot an amount
  // without its own colour would inherit the tile's secondary ink2.
  Color? renderedColor(WidgetTester tester, String text) =>
      tester.renderObject<RenderParagraph>(find.text(text)).text.style!.color;

  testWidgets('wallet balances are ink in light mode', (tester) async {
    await openDompet(tester);
    expect(renderedColor(tester, 'Rp1.500.000'), AppColors.light.ink);
    expect(renderedColor(tester, 'Rp50.000'), AppColors.light.ink);
  });

  testWidgets('wallet balances are ink in dark mode', (tester) async {
    useDarkMode(tester);
    await openDompet(tester);
    expect(renderedColor(tester, 'Rp1.500.000'), AppColors.dark.ink);
    expect(renderedColor(tester, 'Rp50.000'), AppColors.dark.ink);
  });

  testWidgets('the primary wallet has no "Jadikan dompet utama"', (
    tester,
  ) async {
    await openDompet(tester);
    await tester.tap(find.byKey(const Key('wallet-menu-bca')));
    await tester.pumpAndSettle();
    expect(find.text('Jadikan dompet utama'), findsNothing);
    expect(find.text('Arsipkan'), findsOneWidget);
  });

  testWidgets('making another wallet primary moves the star', (tester) async {
    await openDompet(tester);
    await choose(tester, 'gopay', 'Jadikan dompet utama');
    expect(wallets.calls, ['setPrimary:gopay']);
    expect(find.byKey(const Key('primary-star-gopay')), findsOneWidget);
    expect(find.byKey(const Key('primary-star-bca')), findsNothing);
  });

  testWidgets('a rejected archive explains why', (tester) async {
    const message =
        'Dompet utama tidak bisa diarsipkan atau dihapus. '
        'Jadikan dompet lain sebagai utama dulu.';
    await openDompet(tester);
    wallets.failNext = const AppFailure(message, code: 'DS102');
    await choose(tester, 'bca', 'Arsipkan');
    expect(find.widgetWithText(SnackBar, message), findsOneWidget);
    expect(find.text('BCA'), findsOneWidget);
  });

  testWidgets('cancelling a delete writes nothing', (tester) async {
    await openDompet(tester);
    await choose(tester, 'gopay', 'Hapus');
    expect(find.text('Dompet "GoPay" akan dihapus.'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(wallets.calls, isEmpty);
  });

  testWidgets('deleting an unused wallet removes it', (tester) async {
    await openDompet(tester);
    await choose(tester, 'gopay', 'Hapus');
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(wallets.calls, ['delete:gopay']);
    expect(find.text('GoPay'), findsNothing);
  });

  testWidgets('deleting a used wallet offers to archive it', (tester) async {
    await openDompet(tester);
    wallets.failNext = const AppFailure('dipakai', code: '23503');
    await choose(tester, 'gopay', 'Hapus');
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(
      find.text('Dompet ini sudah dipakai transaksi. Arsipkan saja?'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Arsipkan'));
    await tester.pumpAndSettle();
    expect(wallets.calls, ['delete:gopay', 'setArchived:gopay:true']);
    expect(find.text('Diarsipkan (2)'), findsOneWidget);
  });

  testWidgets('an archived wallet can be restored', (tester) async {
    await openDompet(tester);
    await tester.tap(find.text('Diarsipkan (1)'));
    await tester.pumpAndSettle();
    await choose(tester, 'lama', 'Pulihkan');
    expect(wallets.calls, ['setArchived:lama:false']);
    expect(find.text('Diarsipkan (1)'), findsNothing);
  });

  testWidgets('a new wallet is saved and listed', (tester) async {
    await openDompet(tester);
    await tester.tap(find.text('Dompet baru'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama dompet'),
      'Jago',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Saldo saat ini'),
      '250000',
    );
    await tester.pump();
    expect(find.text('250.000'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(wallets.lastDraft!.openingBalance, 250000);
    expect(wallets.lastDraft!.kind, WalletKind.bank);
    expect(find.text('Jago'), findsOneWidget);
    expect(find.text('Rp250.000'), findsOneWidget);
  });

  testWidgets('tapping a wallet edits it', (tester) async {
    await openDompet(tester);
    await tester.tap(find.text('GoPay'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Ubah dompet'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Nama dompet'),
      'GoPay Kel',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(wallets.calls, ['update:gopay']);
    expect(find.text('GoPay Kel'), findsOneWidget);
  });

  testWidgets('works on a small phone with a huge balance', (tester) async {
    await pumpApp(
      tester,
      size: const Size(320, 568),
      wallets: FakeWalletRepository(
        initial: [
          testWallet(
            name: 'Rekening tabungan bersama keluarga besar',
            isPrimary: true,
            balance: 999999999999999,
          ),
        ],
      ),
      categories: FakeCategoryRepository(initial: [testCategory()]),
    );
    await tester.tap(find.byKey(const ValueKey('tab-Dompet')));
    await tester.pumpAndSettle();
    expect(find.text('Rp999.999.999.999.999'), findsOneWidget);
    await tester.tap(find.text('Dompet baru'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Simpan on the wallet form scrolls clear of the system bar', (
    tester,
  ) async {
    useBottomInset(tester, 48);
    await openDompet(tester);
    tester.view.physicalSize = const Size(400, 400);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dompet baru'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -2000),
    );
    await tester.pumpAndSettle();
    final submit = find.widgetWithText(FilledButton, 'Simpan');
    expect(tester.getRect(submit).bottom, lessThanOrEqualTo(400 - 48));
  });
}
