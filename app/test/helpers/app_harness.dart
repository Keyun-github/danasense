import 'package:danasense/app/app.dart';
import 'package:danasense/features/auth/data/auth_repository.dart';
import 'package:danasense/features/categories/data/category_repository.dart';
import 'package:danasense/features/wallets/data/wallet_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_auth_repository.dart';
import 'fake_category_repository.dart';
import 'fake_wallet_repository.dart';

/// Runs the whole app on fakes. Signed in unless [auth] says otherwise.
Future<void> pumpApp(
  WidgetTester tester, {
  FakeAuthRepository? auth,
  FakeWalletRepository? wallets,
  FakeCategoryRepository? categories,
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
      ],
      child: const DanaSenseApp(),
    ),
  );
  await tester.pumpAndSettle();
}
