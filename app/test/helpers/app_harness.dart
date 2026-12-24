import 'package:danasense/app/app.dart';
import 'package:danasense/core/clock.dart';
import 'package:danasense/features/auth/data/auth_repository.dart';
import 'package:danasense/features/categories/data/category_repository.dart';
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
import 'fake_category_repository.dart';
import 'fake_photo_source.dart';
import 'fake_scan_repository.dart';
import 'fake_shared_photo_source.dart';
import 'fake_transaction_repository.dart';
import 'fake_wallet_repository.dart';

/// Runs the whole app on fakes. Signed in unless [auth] says otherwise. The
/// clock stands at 19 Dec 2026, 14.05 unless [now] says otherwise.
Future<void> pumpApp(
  WidgetTester tester, {
  FakeAuthRepository? auth,
  FakeWalletRepository? wallets,
  FakeCategoryRepository? categories,
  FakeTransactionRepository? transactions,
  FakeScanRepository? scans,
  FakePhotoSource? photos,
  FakeSharedPhotoSource? shared,
  DateTime Function()? now,
  Size size = const Size(400, 800),
}) async {
  await initializeDateFormatting('id_ID');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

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
        transactionRepositoryProvider.overrideWithValue(
          transactions ?? FakeTransactionRepository(),
        ),
        scanRepositoryProvider.overrideWithValue(scans ?? FakeScanRepository()),
        receiptPhotoSourceProvider.overrideWithValue(
          photos ?? FakePhotoSource(),
        ),
        sharedPhotoSourceProvider.overrideWithValue(
          shared ?? FakeSharedPhotoSource(),
        ),
        clockProvider.overrideWithValue(
          now ?? () => DateTime(2026, 12, 19, 14, 5),
        ),
      ],
      child: const DanaSenseApp(),
    ),
  );
  await tester.pumpAndSettle();
}
