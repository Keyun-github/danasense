import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/glass/sheet_page.dart';
import '../features/auth/application/current_user.dart';
import '../features/auth/presentation/sign_in_screen.dart';
import '../features/categories/domain/category.dart';
import '../features/categories/presentation/category_form_screen.dart';
import '../features/categories/presentation/kategori_screen.dart';
import '../features/categories/presentation/template_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/onboarding_category_screen.dart';
import '../features/onboarding/onboarding_wallet_screen.dart';
import '../features/reports/presentation/laporan_screen.dart';
import '../features/scan/presentation/scan_screen.dart';
import '../features/transactions/presentation/riwayat_screen.dart';
import '../features/transactions/presentation/transaction_form_screen.dart';
import '../features/wallets/presentation/dompet_screen.dart';
import '../features/wallets/presentation/wallet_form_screen.dart';
import 'demo_mode.dart';
import 'loading_screen.dart';
import 'setup_status.dart';
import 'shell.dart';

abstract final class Routes {
  static const home = '/';
  static const riwayat = '/riwayat';
  static const kategori = '/kategori';
  static const dompet = '/dompet';
  static const signIn = '/masuk';
  static const memuat = '/memuat';
  static const mulaiDompet = '/mulai/dompet';
  static const mulaiKategori = '/mulai/kategori';
  static const dompetBaru = '/dompet/baru';
  static const kategoriBaru = '/kategori/baru';
  static const kategoriTemplate = '/kategori/template';
  static const transaksiBaru = '/transaksi/baru';
  static const scan = '/scan';
  static const laporan = '/laporan';

  static String dompetUbah(String id) => '$dompet/$id';
  static String kategoriUbah(String id) => '$kategori/$id';
  static String transaksiUbah(String id) => '/transaksi/$id';
  static String kategoriBaruFor(CategoryType type) =>
      '$kategoriBaru?jenis=${type.name}';
}

/// Pure redirect rule so it can be unit-tested. [setup] is null while it is
/// unknown; a status computed for another user counts as unknown too.
String? appRedirect({
  required String? userId,
  required SetupStatus? setup,
  required String location,
}) {
  String? goTo(String target) => location == target ? null : target;

  if (userId == null) return goTo(Routes.signIn);
  if (setup == null || setup.userId != userId) return goTo(Routes.memuat);
  if (!setup.hasActiveWallet) return goTo(Routes.mulaiDompet);
  if (!setup.hasActiveExpenseCategory) return goTo(Routes.mulaiKategori);

  const gates = {
    Routes.signIn,
    Routes.memuat,
    Routes.mulaiDompet,
    Routes.mulaiKategori,
  };
  return gates.contains(location) ? Routes.home : null;
}

class _RouterRefresh extends ChangeNotifier {
  void notify() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref
    ..listen(currentUserIdProvider, (_, _) => refresh.notify())
    // Only when it can change the redirect. A refresh puts the present screens
    // back, so one after every write could bring back a form that is closing.
    ..listen(
      setupStatusProvider.select(knownSetup),
      (_, _) => refresh.notify(),
    );

  final router = GoRouter(
    initialLocation: Routes.home,
    // A reload of the web demo starts over, whatever address the browser has.
    overridePlatformDefaultLocation: ref.read(demoModeProvider) != null,
    refreshListenable: refresh,
    redirect: (context, state) {
      return appRedirect(
        userId: ref.read(currentUserIdProvider),
        setup: knownSetup(ref.read(setupStatusProvider)),
        location: state.matchedLocation,
      );
    },
    routes: [
      GoRoute(
        path: Routes.signIn,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: Routes.memuat,
        builder: (context, state) => const LoadingScreen(),
      ),
      GoRoute(
        path: Routes.mulaiDompet,
        builder: (context, state) => const OnboardingWalletScreen(),
      ),
      GoRoute(
        path: Routes.mulaiKategori,
        builder: (context, state) => const OnboardingCategoryScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          for (final (path, screen) in const [
            (Routes.home, HomeScreen()),
            (Routes.riwayat, RiwayatScreen()),
            (Routes.kategori, KategoriScreen()),
            (Routes.dompet, DompetScreen()),
          ])
            StatefulShellBranch(
              routes: [
                GoRoute(path: path, builder: (context, state) => screen),
              ],
            ),
        ],
      ),
      // Forms sit above the shell, so they have no bottom bar. Fixed paths
      // come before the `:id` ones.
      GoRoute(
        path: Routes.dompetBaru,
        pageBuilder: (context, state) => sheetPage<void>(
          key: state.pageKey,
          reduceMotion: MediaQuery.disableAnimationsOf(context),
          child: const WalletFormScreen(),
        ),
      ),
      GoRoute(
        path: '${Routes.dompet}/:id',
        pageBuilder: (context, state) => sheetPage<void>(
          key: state.pageKey,
          reduceMotion: MediaQuery.disableAnimationsOf(context),
          child: WalletFormScreen(walletId: state.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: Routes.kategoriBaru,
        pageBuilder: (context, state) => sheetPage<void>(
          key: state.pageKey,
          reduceMotion: MediaQuery.disableAnimationsOf(context),
          child: CategoryFormScreen(
            type: CategoryType.values
                .asNameMap()[state.uri.queryParameters['jenis']],
          ),
        ),
      ),
      GoRoute(
        path: Routes.kategoriTemplate,
        builder: (context, state) => const TemplateScreen(),
      ),
      GoRoute(
        path: '${Routes.kategori}/:id',
        pageBuilder: (context, state) => sheetPage<void>(
          key: state.pageKey,
          reduceMotion: MediaQuery.disableAnimationsOf(context),
          child: CategoryFormScreen(categoryId: state.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: Routes.laporan,
        builder: (context, state) => const LaporanScreen(),
      ),
      GoRoute(
        path: Routes.scan,
        pageBuilder: (context, state) => sheetPage<void>(
          key: state.pageKey,
          reduceMotion: MediaQuery.disableAnimationsOf(context),
          child: const ScanScreen(),
        ),
      ),
      GoRoute(
        path: Routes.transaksiBaru,
        pageBuilder: (context, state) => sheetPage<void>(
          key: state.pageKey,
          reduceMotion: MediaQuery.disableAnimationsOf(context),
          child: const TransactionFormScreen(),
        ),
      ),
      GoRoute(
        path: Routes.transaksiUbah(':id'),
        pageBuilder: (context, state) => sheetPage<void>(
          key: state.pageKey,
          reduceMotion: MediaQuery.disableAnimationsOf(context),
          child: TransactionFormScreen(
            transactionId: state.pathParameters['id'],
          ),
        ),
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
