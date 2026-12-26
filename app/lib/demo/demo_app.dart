import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app.dart';
import '../app/demo_mode.dart';
import '../core/clock.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/budgets/data/budget_repository.dart';
import '../features/categories/data/category_repository.dart';
import '../features/export/data/file_saver.dart';
import '../features/reports/data/report_repository.dart';
import '../features/scan/data/scan_repository.dart';
import '../features/scan/data/shared_photo_source.dart';
import '../features/transactions/data/transaction_repository.dart';
import '../features/wallets/data/wallet_repository.dart';
import 'demo_budgets.dart';
import 'demo_categories.dart';
import 'demo_reports.dart';
import 'demo_scans.dart';
import 'demo_seed.dart';
import 'demo_transactions.dart';
import 'demo_wallets.dart';
import 'prepared_scans.dart';
import 'sample_photo.dart';

/// The whole app on invented data: the real screens and rules, but no login, no
/// server and no AI.
Future<Widget> buildDemoApp({
  required DateTime Function() clock,
  required FileSaver files,
  required VoidCallback openSource,
  Duration scanDelay = const Duration(seconds: 1),
}) async {
  final now = clock();
  final store = demoSeed(now);
  final samples = [
    for (final prepared in preparedScans(now))
      (prepared: prepared, photo: await drawSample(prepared.scan)),
  ];
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      authRepositoryProvider.overrideWithValue(const DemoAuthRepository()),
      walletRepositoryProvider.overrideWithValue(DemoWalletRepository(store)),
      categoryRepositoryProvider.overrideWithValue(
        DemoCategoryRepository(store),
      ),
      transactionRepositoryProvider.overrideWithValue(
        DemoTransactionRepository(store),
      ),
      budgetRepositoryProvider.overrideWithValue(DemoBudgetRepository(store)),
      reportRepositoryProvider.overrideWithValue(DemoReportRepository(store)),
      scanRepositoryProvider.overrideWithValue(
        DemoScanRepository(
          store,
          prepared: {
            for (final (:prepared, :photo) in samples) photo: prepared.scan,
          },
          delay: scanDelay,
        ),
      ),
      sharedPhotoSourceProvider.overrideWithValue(
        const DemoSharedPhotoSource(),
      ),
      fileSaverProvider.overrideWithValue(files),
      clockProvider.overrideWithValue(clock),
      demoModeProvider.overrideWithValue(
        DemoMode(
          samples: [
            for (final (:prepared, :photo) in samples)
              DemoSample(
                title: prepared.title,
                subtitle: prepared.subtitle,
                photo: photo,
              ),
          ],
          openSource: openSource,
        ),
      ),
    ],
    child: const DanaSenseApp(),
  );
}

/// Always signed in, as nobody in particular.
class DemoAuthRepository implements AuthRepository {
  const DemoAuthRepository();

  @override
  Stream<void> get changes => const Stream.empty();

  @override
  bool get isSignedIn => true;

  @override
  String? get currentEmail => null;

  @override
  String? get currentUserId => 'demo';

  @override
  Future<bool> signInWithGoogle() async => true;

  @override
  Future<void> signOut() async {}
}

/// A web page is not in the "Bagikan" menu of the phone.
class DemoSharedPhotoSource implements SharedPhotoSource {
  const DemoSharedPhotoSource();

  @override
  Stream<Uint8List> get photos => const Stream.empty();
}
