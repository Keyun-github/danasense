import 'package:danasense/app/router.dart';
import 'package:danasense/app/setup_status.dart';
import 'package:danasense/core/errors.dart';
import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/content_width.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_category_repository.dart';
import '../helpers/fake_wallet_repository.dart';
import '../helpers/fixtures.dart';
import '../helpers/theme_harness.dart';

void main() {
  group('appRedirect', () {
    SetupStatus status({
      String? userId = 'u1',
      bool wallet = true,
      bool category = true,
    }) => SetupStatus(
      userId: userId,
      hasActiveWallet: wallet,
      hasActiveExpenseCategory: category,
    );

    String? go(String location, SetupStatus? setup, {String? userId = 'u1'}) =>
        appRedirect(userId: userId, setup: setup, location: location);

    test('signed out: only the sign-in screen', () {
      expect(go(Routes.home, null, userId: null), Routes.signIn);
      expect(go(Routes.signIn, null, userId: null), isNull);
      expect(go(Routes.mulaiDompet, null, userId: null), Routes.signIn);
    });

    test('setup not loaded yet: the loading screen', () {
      expect(go(Routes.home, null), Routes.memuat);
      expect(go(Routes.memuat, null), isNull);
      expect(go(Routes.signIn, null), Routes.memuat);
    });

    test('setup of another user counts as unknown', () {
      expect(go(Routes.home, status(userId: 'u2')), Routes.memuat);
      expect(
        go(Routes.home, status(userId: null, wallet: false, category: false)),
        Routes.memuat,
      );
    });

    test('no wallet: the wallet step, whatever the categories', () {
      final setup = status(wallet: false);
      expect(go(Routes.home, setup), Routes.mulaiDompet);
      expect(go(Routes.mulaiKategori, setup), Routes.mulaiDompet);
      expect(go(Routes.mulaiDompet, setup), isNull);
    });

    test('no expense category: the category step', () {
      final setup = status(category: false);
      expect(go(Routes.home, setup), Routes.mulaiKategori);
      expect(go(Routes.mulaiDompet, setup), Routes.mulaiKategori);
      expect(go(Routes.mulaiKategori, setup), isNull);
    });

    test('complete: leaves the gate screens, stays anywhere else', () {
      for (final location in [
        Routes.signIn,
        Routes.memuat,
        Routes.mulaiDompet,
        Routes.mulaiKategori,
      ]) {
        expect(go(location, status()), Routes.home, reason: location);
      }
      expect(go(Routes.dompet, status()), isNull);
      expect(go(Routes.kategoriUbah('abc'), status()), isNull);
    });
  });

  FakeWalletRepository someWallet() =>
      FakeWalletRepository(initial: [testWallet(isPrimary: true)]);
  FakeCategoryRepository someCategory() =>
      FakeCategoryRepository(initial: [testCategory()]);

  testWidgets('signed out: app opens on the sign-in screen', (tester) async {
    await pumpApp(tester, auth: FakeAuthRepository());
    expect(find.text('Masuk dengan Google'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
  });

  testWidgets('new user: app opens on the wallet step', (tester) async {
    await pumpApp(tester);
    expect(find.text('Buat dompet pertama'), findsOneWidget);
  });

  testWidgets('only archived wallets also means the wallet step', (
    tester,
  ) async {
    await pumpApp(
      tester,
      wallets: FakeWalletRepository(initial: [testWallet(archived: true)]),
      categories: someCategory(),
    );
    expect(find.text('Buat dompet pertama'), findsOneWidget);
  });

  testWidgets('wallet but no expense category: the category step', (
    tester,
  ) async {
    await pumpApp(
      tester,
      wallets: someWallet(),
      categories: FakeCategoryRepository(
        initial: [testCategory(name: 'Gaji', type: CategoryType.income)],
      ),
    );
    expect(find.text('Pilih kategori'), findsOneWidget);
  });

  testWidgets('complete: Beranda with four tabs', (tester) async {
    await pumpApp(tester, wallets: someWallet(), categories: someCategory());
    expect(find.text('Masuk sebagai pemilik@contoh.id'), findsOneWidget);

    final bar = find.byType(NavigationBar);
    for (final label in ['Beranda', 'Riwayat', 'Kategori', 'Dompet']) {
      expect(
        find.descendant(of: bar, matching: find.text(label)),
        findsOneWidget,
      );
    }

    await tester.tap(find.descendant(of: bar, matching: find.text('Dompet')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Dompet'), findsOneWidget);
  });

  testWidgets('every tab limits its content width', (tester) async {
    await pumpApp(
      tester,
      wallets: someWallet(),
      categories: someCategory(),
      size: const Size(1200, 800),
    );
    for (final label in ['Beranda', 'Riwayat', 'Kategori', 'Dompet']) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ContentWidth), findsWidgets, reason: label);
    }
  });

  testWidgets('load failure shows retry, not onboarding', (tester) async {
    const message = 'Tidak ada koneksi internet. Coba lagi.';
    final wallets = someWallet()..listError = const AppFailure(message);
    await pumpApp(tester, wallets: wallets, categories: someCategory());

    expect(find.text('Gagal memuat data'), findsOneWidget);
    expect(find.text(message), findsOneWidget);
    expect(find.text('Buat dompet pertama'), findsNothing);

    wallets.listError = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk sebagai pemilik@contoh.id'), findsOneWidget);
  });

  testWidgets('signing out is possible from the load failure', (tester) async {
    await pumpApp(
      tester,
      wallets: someWallet()..listError = const AppFailure('x'),
    );
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk dengan Google'), findsOneWidget);
  });

  testWidgets('signing in goes to Beranda, signing out returns to sign-in', (
    tester,
  ) async {
    await pumpApp(
      tester,
      auth: FakeAuthRepository(),
      wallets: someWallet(),
      categories: someCategory(),
    );

    await tester.tap(find.byKey(const Key('google-sign-in')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk sebagai pemilik@contoh.id'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk dengan Google'), findsOneWidget);
  });

  testWidgets('signing in never shows onboarding while data loads', (
    tester,
  ) async {
    await pumpApp(
      tester,
      auth: FakeAuthRepository(),
      wallets: someWallet(),
      categories: someCategory(),
    );

    await tester.tap(find.byKey(const Key('google-sign-in')));
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.text('Buat dompet pertama'), findsNothing);
      expect(find.text('Pilih kategori'), findsNothing);
    }
    await tester.pumpAndSettle();
    expect(find.text('Masuk sebagai pemilik@contoh.id'), findsOneWidget);
  });

  testWidgets('the theme follows a dark phone', (tester) async {
    useDarkMode(tester);
    await pumpApp(tester, wallets: someWallet(), categories: someCategory());
    final context = tester.element(find.byType(NavigationBar));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(AppColors.of(context), AppColors.dark);
  });

  testWidgets('and a light phone', (tester) async {
    await pumpApp(tester, wallets: someWallet(), categories: someCategory());
    expect(
      AppColors.of(tester.element(find.byType(NavigationBar))),
      AppColors.light,
    );
  });
}
