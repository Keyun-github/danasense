import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:danasense/core/widgets/content_width.dart';
import 'package:danasense/core/widgets/glass/large_title_scaffold.dart';
import 'package:danasense/core/widgets/solid/round_icon_button.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/categories/presentation/category_selection_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_category_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/theme_harness.dart';

void main() {
  const makan = 'tpl:expense:Makan & Minum';
  const jajan = '$makan/Jajan & kopi';
  const gaji = 'tpl:income:Gaji';
  const hint = 'Pilih minimal satu kategori pengeluaran.';
  final next = find.widgetWithText(FilledButton, 'Lanjut');
  final saveWallet = find.widgetWithText(FilledButton, 'Simpan & lanjut');

  late FakeWalletRepository wallets;
  late FakeCategoryRepository categories;

  setUp(() {
    wallets = FakeWalletRepository(initial: [testWallet(isPrimary: true)]);
    categories = FakeCategoryRepository();
  });

  Future<void> start(WidgetTester tester, {Size size = const Size(400, 800)}) =>
      pumpApp(tester, wallets: wallets, categories: categories, size: size);

  Finder row(String key) => find.byKey(Key('select-$key'));

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    // Mid-screen: at the top, the collapsed title bar covers the target.
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  bool isTicked(WidgetTester tester, String key) =>
      tester.widget<CheckboxListTile>(row(key)).value!;
  bool canContinue(WidgetTester tester) =>
      tester.widget<FilledButton>(next).onPressed != null;

  testWidgets('a new user creates a wallet, picks categories and gets in', (
    tester,
  ) async {
    wallets = FakeWalletRepository();
    await start(tester);
    expect(find.text('Buat dompet pertama'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Nama dompet'),
      'BCA',
    );
    await tester.pump();
    await tapVisible(tester, saveWallet);
    expect(wallets.calls, ['create:BCA']);
    expect(find.text('Pilih kategori'), findsOneWidget);
    expect(canContinue(tester), isFalse);
    expect(find.text(hint), findsOneWidget);

    await tapVisible(tester, row(gaji));
    expect(canContinue(tester), isFalse);
    expect(find.text(hint), findsOneWidget);

    await tapVisible(tester, row(jajan));
    expect(isTicked(tester, makan), isTrue);
    expect(canContinue(tester), isTrue);
    expect(find.text(hint), findsNothing);
    expect(categories.calls, isEmpty);

    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(categories.calls, ['createMany:3']);
    expect(categories.lastCreated.map((d) => d.name), [
      'Makan & Minum',
      'Gaji',
      'Jajan & kopi',
    ]);
    expect(find.byKey(const ValueKey('glass-tab-bar')), findsOneWidget);
    expect(find.text('Scan'), findsOneWidget);
  });

  testWidgets('the wallet step writes once on double tap', (tester) async {
    wallets = FakeWalletRepository()..hold = Completer<void>();
    await start(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama dompet'),
      'BCA',
    );
    await tester.pump();
    await tester.ensureVisible(saveWallet);
    await tester.pumpAndSettle();
    await tester.tap(saveWallet);
    await tester.tap(saveWallet);
    await tester.pump();
    wallets.hold!.complete();
    for (var frame = 0; frame < 5; frame++) {
      await tester.pump();
      if (saveWallet.evaluate().isNotEmpty) {
        await tester.tap(saveWallet, warnIfMissed: false);
      }
    }
    await tester.pumpAndSettle();
    expect(wallets.calls, ['create:BCA']);
    expect(find.text('Pilih kategori'), findsOneWidget);
  });

  testWidgets('Lanjut writes once on double tap', (tester) async {
    await start(tester);
    await tapVisible(tester, row(jajan));
    categories.hold = Completer<void>();
    await tester.tap(next);
    await tester.tap(next);
    await tester.pump();
    await tester.tap(next);
    categories.hold!.complete();
    await tester.pumpAndSettle();
    expect(categories.calls, ['createMany:2']);
  });

  testWidgets('continues at the category step after a restart', (tester) async {
    await start(tester);
    expect(find.text('Pilih kategori'), findsOneWidget);
    expect(find.text('Buat dompet pertama'), findsNothing);
  });

  testWidgets('a custom category joins the batch under its parent', (
    tester,
  ) async {
    await start(tester);
    await tapVisible(tester, find.text('Buat kategori sendiri'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama kategori'),
      'Kopi',
    );
    await tester.pump();
    await tapVisible(tester, find.byKey(const Key('category-parent')));
    await tester.tap(find.text('Makan & Minum').last);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Tambah'));

    expect(isTicked(tester, 'custom:1'), isTrue);
    expect(isTicked(tester, makan), isTrue);

    await tester.tap(next);
    await tester.pumpAndSettle();
    final drafts = categories.lastCreated;
    expect(drafts.map((d) => d.name), ['Makan & Minum', 'Kopi']);
    expect(drafts.last.parentId, drafts.first.id);
    expect(drafts.last.type, CategoryType.expense);
  });

  testWidgets('cancelling the custom category adds nothing', (tester) async {
    await start(tester);
    await tapVisible(tester, find.text('Buat kategori sendiri'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama kategori'),
      'Kopi',
    );
    await tester.tap(find.byTooltip('Batal'));
    await tester.pumpAndSettle();
    expect(row('custom:1'), findsNothing);
    expect(find.text('Pilih kategori'), findsOneWidget);
  });

  testWidgets('a failed save explains why and keeps the ticks', (tester) async {
    const message = 'Tidak ada koneksi internet. Coba lagi.';
    await start(tester);
    await tapVisible(tester, row(jajan));
    categories.failNext = const AppFailure(message);
    await tester.tap(next);
    await tester.pumpAndSettle();

    expect(find.text(message), findsOneWidget);
    // Scrolled, the title shows twice (large and compact): match the page.
    expect(
      find.byWidgetPredicate(
        (w) => w is LargeTitleScaffold && w.title == 'Pilih kategori',
      ),
      findsOneWidget,
    );
    expect(isTicked(tester, jajan), isTrue);
    expect(canContinue(tester), isTrue);
  });

  testWidgets('a saved wallet whose reload fails is not created twice', (
    tester,
  ) async {
    wallets = FakeWalletRepository();
    await start(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama dompet'),
      'BCA',
    );
    await tester.pump();
    wallets.listError = const AppFailure('Tidak ada koneksi internet.');
    await tapVisible(tester, saveWallet);
    expect(find.text('Gagal memuat data'), findsOneWidget);

    wallets.listError = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih kategori'), findsOneWidget);
    expect(wallets.calls, ['create:BCA']);
  });

  testWidgets('both steps show a large title and a round Keluar button', (
    tester,
  ) async {
    wallets = FakeWalletRepository();
    await start(tester);

    void expectStep(String title) {
      expect(find.widgetWithText(LargeTitleScaffold, title), findsOneWidget);
      expect(find.byTooltip('Keluar'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.byKey(const Key('sign-out')),
          matching: find.byType(RoundIconButton),
          matchRoot: true,
        ),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(find.text(title)),
        isSemantics(isHeader: true, namesRoute: true),
      );
    }

    expectStep('Buat dompet pertama');
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama dompet'),
      'BCA',
    );
    await tester.pump();
    await tapVisible(tester, saveWallet);
    expectStep('Pilih kategori');
  });

  testWidgets('the wallet step scrolls Simpan & lanjut into view above the '
      'keyboard', (tester) async {
    wallets = FakeWalletRepository();
    await start(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama dompet'),
      'BCA',
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    // Hidden behind the keyboard until the page scrolls.
    expect(tester.getRect(saveWallet).bottom, greaterThan(500));

    await tester.ensureVisible(saveWallet);
    await tester.pumpAndSettle();
    expect(tester.getRect(saveWallet).bottom, lessThanOrEqualTo(500));
  });

  testWidgets('both steps allow signing out', (tester) async {
    await start(tester);
    expect(find.text('Pilih kategori'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk dengan Google'), findsOneWidget);
  });

  testWidgets('the wallet step allows signing out', (tester) async {
    wallets = FakeWalletRepository();
    await start(tester);
    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk dengan Google'), findsOneWidget);
  });

  testWidgets('Lanjut stays above a 48-dp system bar', (tester) async {
    useBottomInset(tester, 48);
    await start(tester);
    expect(tester.getRect(next).bottom, lessThanOrEqualTo(800 - 48));
  });

  testWidgets('200% on a 360-dp phone: the step lays out and scrolls', (
    tester,
  ) async {
    useTextScale(tester, 2);
    await start(tester, size: const Size(360, 800));
    expect(tester.takeException(), isNull);
    await tapVisible(tester, row(jajan));
    expect(isTicked(tester, jajan), isTrue);
    expect(canContinue(tester), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wide screen keeps the list narrow', (tester) async {
    await start(tester, size: const Size(1200, 800));
    expect(
      tester.getSize(find.byType(CategorySelectionList)).width,
      kMaxContentWidth,
    );
  });
}
