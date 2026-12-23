import 'dart:async';

import 'package:danasense/app/loading_screen.dart';
import 'package:danasense/core/errors.dart';
import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/theme/app_theme.dart';
import 'package:danasense/features/auth/data/auth_repository.dart';
import 'package:danasense/features/categories/data/category_repository.dart';
import 'package:danasense/features/wallets/data/wallet_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_category_repository.dart';
import '../helpers/fake_wallet_repository.dart';

void main() {
  // No pumpAndSettle: the indicator never settles.
  Future<void> pumpLoading(
    WidgetTester tester, {
    required FakeWalletRepository wallets,
    FakeAuthRepository? auth,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          authRepositoryProvider.overrideWithValue(
            auth ?? FakeAuthRepository(signedIn: true),
          ),
          walletRepositoryProvider.overrideWithValue(wallets),
          categoryRepositoryProvider.overrideWithValue(
            FakeCategoryRepository(),
          ),
        ],
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: const LoadingScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('loading shows a thin indicator and Memuat data…', (
    tester,
  ) async {
    final wallets = FakeWalletRepository()..listHold = Completer<void>();
    await pumpLoading(tester, wallets: wallets);

    final indicator = find.byType(CircularProgressIndicator);
    expect(tester.widget<CircularProgressIndicator>(indicator).strokeWidth, 2);
    expect(tester.getSize(indicator), const Size.square(28));
    final label = tester.widget<Text>(find.text('Memuat data…'));
    expect(label.style!.fontSize, 13);
    expect(label.style!.color, AppColors.light.ink2);
    expect(
      tester.getTopLeft(find.text('Memuat data…')).dy -
          tester.getBottomLeft(indicator).dy,
      12,
    );

    wallets.listHold!.complete();
  });

  testWidgets('the failure keeps Coba lagi and Keluar', (tester) async {
    final wallets = FakeWalletRepository()
      ..listError = const AppFailure('Tidak ada koneksi internet. Coba lagi.');
    final auth = FakeAuthRepository(signedIn: true);
    await pumpLoading(tester, wallets: wallets, auth: auth);

    final title = tester.widget<Text>(find.text('Gagal memuat data'));
    expect(title.style!.fontSize, 17);
    expect(title.style!.color, AppColors.light.ink);
    final message = tester.widget<Text>(
      find.text('Tidak ada koneksi internet. Coba lagi.'),
    );
    expect(message.style!.fontSize, 16);
    expect(message.style!.color, AppColors.light.ink2);
    final retry = find.widgetWithText(FilledButton, 'Coba lagi');
    expect(tester.getSize(retry).height, 52);

    final calls = wallets.listCalls;
    await tester.tap(retry);
    await tester.pump();
    await tester.pump();
    expect(wallets.listCalls, calls + 1);

    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pump();
    expect(auth.isSignedIn, isFalse);
  });
}
