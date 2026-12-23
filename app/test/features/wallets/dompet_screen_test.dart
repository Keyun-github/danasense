import 'package:danasense/core/errors.dart';
import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/theme/app_typography.dart';
import 'package:danasense/core/widgets/glass/sheet_page.dart';
import 'package:danasense/features/wallets/domain/wallet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show FontLoader, rootBundle;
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
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    expect(find.text('Dompet utama'), findsOneWidget);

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
    await tester.tap(find.byTooltip('Dompet baru'));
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
    expect(find.widgetWithText(SheetPage, 'Ubah dompet'), findsOneWidget);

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

  testWidgets('the total and the footnote', (tester) async {
    await openDompet(tester);
    expect(find.text('Total Rp1.550.000 di 2 dompet'), findsOneWidget);
    expect(
      find.text(
        'Saldo dihitung dari saldo awal, lalu ditambah semua '
        'transaksi sejak tanggal saldo awal.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the menu header shows the name and balance; Hapus is red', (
    tester,
  ) async {
    await openDompet(tester);
    await tester.tap(find.byKey(const Key('wallet-menu-gopay')));
    await tester.pumpAndSettle();
    expect(find.text('GoPay'), findsNWidgets(2));
    expect(find.text('Rp50.000'), findsNWidgets(2));
    expect(renderedColor(tester, 'Hapus'), AppColors.light.danger);
  });

  testWidgets('the ⋯ buttons are named for TalkBack', (tester) async {
    await openDompet(tester);
    final button = tester.widget<IconButton>(
      find.byKey(const Key('wallet-menu-bca')),
    );
    expect(button.tooltip, 'Tampilkan menu');
  });

  testWidgets('TalkBack reads the row and its menu as two buttons', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openDompet(tester);
    final row = tester.getSemantics(find.text('GoPay'));
    expect(row, isSemantics(isButton: true, hasTapAction: true));
    expect(row.label, contains('Rp50.000'));
    expect(row.label, isNot(contains('Tampilkan menu')));
    final menu = tester.getSemantics(
      find.byKey(const Key('wallet-menu-gopay')),
    );
    expect(menu.id, isNot(row.id));
    semantics.dispose();
  });

  testWidgets('200% text and a 15-digit balance fit 360 dp', (tester) async {
    useTextScale(tester, 2);
    await pumpApp(
      tester,
      size: const Size(360, 800),
      wallets: FakeWalletRepository(
        initial: [
          testWallet(id: 'bca', isPrimary: true, balance: 999999999999999),
        ],
      ),
      categories: FakeCategoryRepository(initial: [testCategory()]),
    );
    await tester.tap(find.byKey(const ValueKey('tab-Dompet')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('wallets-total')), findsOneWidget);
    expect(find.text('Rp999.999.999.999.999'), findsOneWidget);

    await tester.tap(find.byKey(const Key('wallet-menu-bca')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the end of the list scrolls clear of the tab bar with a 48-dp inset',
    (tester) async {
      useBottomInset(tester, 48);
      await pumpApp(
        tester,
        wallets: FakeWalletRepository(
          initial: [
            testWallet(isPrimary: true),
            // Wallets sort by name, so 'Dompet 8' stays last.
            for (var i = 2; i <= 8; i++)
              testWallet(id: 'w$i', name: 'Dompet $i'),
          ],
        ),
        categories: FakeCategoryRepository(initial: [testCategory()]),
      );
      await tester.tap(find.byKey(const ValueKey('tab-Dompet')));
      await tester.pumpAndSettle();
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -3000),
        3000,
      );
      await tester.pumpAndSettle();
      // The footnote is the last thing on the page.
      expect(
        tester.getRect(find.textContaining('Saldo dihitung dari')).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.byKey(const ValueKey('glass-tab-bar'))).top,
        ),
      );
    },
  );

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
    await tester.tap(find.byTooltip('Dompet baru'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the last wallet field scrolls clear of a 48-dp system bar', (
    tester,
  ) async {
    useBottomInset(tester, 48);
    await openDompet(tester);
    tester.view.physicalSize = const Size(400, 400);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Dompet baru'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.descendant(
        of: find.byType(SheetPage),
        matching: find.byType(SingleChildScrollView),
      ),
      const Offset(0, -2000),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(const Key('opening-date'))).bottom,
      lessThanOrEqualTo(400 - 48),
    );
  });

  testWidgets('Batal closes the wallet sheet without saving', (tester) async {
    await openDompet(tester);
    await tester.tap(find.byTooltip('Dompet baru'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SheetPage, 'Dompet baru'), findsOneWidget);

    await tester.tap(find.byTooltip('Batal'));
    await tester.pumpAndSettle();
    expect(find.byType(SheetPage), findsNothing);
    expect(find.byKey(const Key('wallets-total')), findsOneWidget);
    expect(wallets.calls, isEmpty);
  });

  // The default test font is 1 em per glyph, far wider than the app font, so
  // these measure with the real one. A loaded font stays loaded, so the group
  // comes last.
  group('with the app font at 360 dp', () {
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final loader = FontLoader(AppTypography.family);
      for (final weight in [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
      ]) {
        loader.addFont(
          rootBundle.load(
            'assets/fonts/plus_jakarta_sans/PlusJakartaSans-$weight.ttf',
          ),
        );
      }
      await loader.load();
    });

    testWidgets('"Dompet utama" and the name are not cut off', (tester) async {
      await pumpApp(
        tester,
        size: const Size(360, 800),
        wallets: FakeWalletRepository(
          initial: [testWallet(isPrimary: true, balance: 1500000)],
        ),
        categories: FakeCategoryRepository(initial: [testCategory()]),
      );
      await tester.tap(find.byKey(const ValueKey('tab-Dompet')));
      await tester.pumpAndSettle();

      RenderParagraph paragraph(String text) =>
          tester.renderObject<RenderParagraph>(find.text(text));
      expect(paragraph('BCA').didExceedMaxLines, isFalse);
      expect(paragraph('Dompet utama').didExceedMaxLines, isFalse);

      // The star stays beside the caption's first line.
      final star = tester.getRect(find.byKey(const Key('primary-star-w1')));
      final caption = tester.getRect(find.text('Dompet utama'));
      expect(star.center.dy, closeTo(caption.top + 17 / 2, 1));
    });
  });
}
