import 'dart:async';

import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/theme/app_theme.dart';
import 'package:danasense/features/auth/data/auth_repository.dart';
import 'package:danasense/features/auth/presentation/sign_in_screen.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/theme_harness.dart';

void main() {
  Widget screenWith(FakeAuthRepository auth) => ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(auth)],
    child: MaterialApp(
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      home: const SignInScreen(),
    ),
  );

  testWidgets('shows the failure message when sign-in fails', (tester) async {
    final auth = FakeAuthRepository()
      ..nextSignInOutcome = 'Gagal masuk ke server';
    await tester.pumpWidget(screenWith(auth));

    await tester.tap(find.byKey(const Key('google-sign-in')));
    await tester.pumpAndSettle();

    expect(find.text('Gagal masuk ke server'), findsOneWidget);
    expect(auth.isSignedIn, isFalse);
  });

  testWidgets('cancelling shows no error', (tester) async {
    final auth = FakeAuthRepository()..nextSignInOutcome = 'cancel';
    await tester.pumpWidget(screenWith(auth));

    await tester.tap(find.byKey(const Key('google-sign-in')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sign-in-error')), findsNothing);
  });

  testWidgets('button is disabled while signing in (no double submit)', (
    tester,
  ) async {
    final auth = FakeAuthRepository()..holdSignIn = Completer<void>();
    await tester.pumpWidget(screenWith(auth));

    await tester.tap(find.byKey(const Key('google-sign-in')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('google-sign-in')));
    await tester.pump();

    expect(auth.signInCalls, 1);

    auth.holdSignIn!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('a retry after a failure clears the old error', (tester) async {
    final auth = FakeAuthRepository()..nextSignInOutcome = 'Gagal';
    await tester.pumpWidget(screenWith(auth));

    await tester.tap(find.byKey(const Key('google-sign-in')));
    await tester.pumpAndSettle();
    expect(find.text('Gagal'), findsOneWidget);

    auth.nextSignInOutcome = 'cancel';
    await tester.tap(find.byKey(const Key('google-sign-in')));
    await tester.pumpAndSettle();
    expect(find.text('Gagal'), findsNothing);
  });

  testWidgets('DanaSense is 40-dp ExtraBold Plus Jakarta Sans', (tester) async {
    await tester.pumpWidget(screenWith(FakeAuthRepository()));

    final brand = tester.widget<Text>(find.byKey(const Key('brand')));
    expect(brand.data, 'DanaSense');
    expect(brand.style!.fontSize, 40);
    expect(brand.style!.fontWeight, FontWeight.w800);
    expect(brand.style!.fontFamily, 'PlusJakartaSans');
    expect(brand.style!.color, AppColors.light.ink);
  });

  Finder capsule() => find.descendant(
    of: find.byKey(const Key('google-sign-in')),
    matching: find.byType(Material),
  );

  testWidgets('the capsule uses the selected colour in light', (tester) async {
    await tester.pumpWidget(screenWith(FakeAuthRepository()));

    expect(tester.widget<Material>(capsule()).color, AppColors.light.selected);
    expect(tester.widget<Material>(capsule()).shape, isA<StadiumBorder>());
    expect(tester.getSize(capsule()).height, 52);
    expect(find.byIcon(Icons.login_rounded), findsOneWidget);
  });

  testWidgets('the capsule uses the selected colour in dark', (tester) async {
    useDarkMode(tester);
    await tester.pumpWidget(screenWith(FakeAuthRepository()));

    expect(tester.widget<Material>(capsule()).color, AppColors.dark.selected);
    expect(tester.getSize(capsule()).height, 52);
  });

  testWidgets('200% text on 360 dp does not overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    useTextScale(tester, 2);
    await tester.pumpWidget(screenWith(FakeAuthRepository()));

    expect(tester.takeException(), isNull);
    const surface = Rect.fromLTWH(0, 0, 360, 640);
    for (final finder in [
      find.byKey(const Key('brand')),
      find.byKey(const Key('google-sign-in')),
    ]) {
      final rect = tester.getRect(finder);
      expect(rect.left, greaterThanOrEqualTo(surface.left));
      expect(rect.top, greaterThanOrEqualTo(surface.top));
      expect(rect.right, lessThanOrEqualTo(surface.right));
      expect(rect.bottom, lessThanOrEqualTo(surface.bottom));
    }
    // The brand shrinks to fit: it never breaks in the middle of the word.
    final brand = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byKey(const Key('brand')),
        matching: find.byType(RichText),
      ),
    );
    final boxes = brand.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: 9),
    );
    expect(boxes.map((box) => box.top).toSet(), hasLength(1));
  });
}
