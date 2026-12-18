import 'dart:async';

import 'package:danasense/features/auth/data/auth_repository.dart';
import 'package:danasense/features/auth/presentation/sign_in_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth_repository.dart';

void main() {
  Widget screenWith(FakeAuthRepository auth) => ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
        child: const MaterialApp(home: SignInScreen()),
      );

  testWidgets('shows the failure message when sign-in fails', (tester) async {
    final auth = FakeAuthRepository()..nextSignInOutcome = 'Gagal masuk ke server';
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

  testWidgets('button is disabled while signing in (no double submit)',
      (tester) async {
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
}
