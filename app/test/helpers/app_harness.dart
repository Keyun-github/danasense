import 'package:danasense/app/app.dart';
import 'package:danasense/app/demo_mode.dart';
import 'package:danasense/core/clock.dart';
import 'package:danasense/features/auth/data/auth_repository.dart';
import 'package:danasense/features/budgets/data/budget_repository.dart';
import 'package:danasense/features/categories/data/category_repository.dart';
import 'package:danasense/features/export/data/file_saver.dart';
import 'package:danasense/features/reports/data/report_repository.dart';
import 'package:danasense/features/scan/data/receipt_photo_source.dart';
import 'package:danasense/features/scan/data/scan_repository.dart';
import 'package:danasense/features/scan/data/shared_photo_source.dart';
import 'package:danasense/features/transactions/data/transaction_repository.dart';
import 'package:danasense/features/wallets/data/wallet_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_auth_repository.dart';
import 'fake_budget_repository.dart';
import 'fake_category_repository.dart';
import 'fake_file_saver.dart';
import 'fake_photo_source.dart';
import 'fake_report_repository.dart';
import 'fake_scan_repository.dart';
import 'fake_shared_photo_source.dart';
import 'fake_transaction_repository.dart';
import 'fake_wallet_repository.dart';

/// Runs the whole app on fakes. Signed in unless [auth] says otherwise. The
/// clock stands at 19 Dec 2026, 14.05 unless [now] says otherwise. The reports
/// add up [transactions]. With [demo] the shared screens show the web demo.
Future<void> pumpApp(
  WidgetTester tester, {
  FakeAuthRepository? auth,
  FakeWalletRepository? wallets,
  FakeCategoryRepository? categories,
  FakeTransactionRepository? transactions,
  FakeBudgetRepository? budgets,
  FakeScanRepository? scans,
  FakePhotoSource? photos,
  FakeSharedPhotoSource? shared,
  FakeFileSaver? files,
  DemoMode? demo,
  DateTime Function()? now,
  Size size = const Size(400, 800),
}) async {
  await initializeDateFormatting('id_ID');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final spending = transactions ?? FakeTransactionRepository();
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(
          auth ?? FakeAuthRepository(signedIn: true),
        ),
        walletRepositoryProvider.overrideWithValue(
          wallets ?? FakeWalletRepository(),
        ),
        categoryRepositoryProvider.overrideWithValue(
          categories ?? FakeCategoryRepository(),
        ),
        transactionRepositoryProvider.overrideWithValue(spending),
        reportRepositoryProvider.overrideWithValue(
          FakeReportRepository(spending),
        ),
        budgetRepositoryProvider.overrideWithValue(
          budgets ?? FakeBudgetRepository(),
        ),
        scanRepositoryProvider.overrideWithValue(scans ?? FakeScanRepository()),
        receiptPhotoSourceProvider.overrideWithValue(
          photos ?? FakePhotoSource(),
        ),
        sharedPhotoSourceProvider.overrideWithValue(
          shared ?? FakeSharedPhotoSource(),
        ),
        fileSaverProvider.overrideWithValue(files ?? FakeFileSaver()),
        demoModeProvider.overrideWithValue(demo),
        clockProvider.overrideWithValue(
          now ?? () => DateTime(2026, 12, 19, 14, 5),
        ),
      ],
      child: const DanaSenseApp(),
    ),
  );
  await tester.pumpAndSettle();
}
