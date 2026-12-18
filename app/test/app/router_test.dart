import 'package:danasense/app/app.dart';
import 'package:danasense/app/router.dart';
import 'package:danasense/features/auth/data/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_auth_repository.dart';

void main() {
  group('authRedirect', () {
    test('signed out users are sent to the sign-in screen', () {
      expect(authRedirect(signedIn: false, location: Routes.home), Routes.signIn);
      expect(authRedirect(signedIn: false, location: '/apa-saja'), Routes.signIn);
    });

    test('signed out users may stay on the sign-in screen', () {
      expect(authRedirect(signedIn: false, location: Routes.signIn), isNull);
    });

    test('signed in users leave the sign-in screen', () {
      expect(authRedirect(signedIn: true, location: Routes.signIn), Routes.home);
    });

    test('signed in users stay where they are', () {
      expect(authRedirect(signedIn: true, location: Routes.home), isNull);
    });
  });

  Widget appWith(FakeAuthRepository auth) => ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
        child: const DanaSenseApp(),
      );

  testWidgets('signed out: app opens on the sign-in screen', (tester) async {
    await tester.pumpWidget(appWith(FakeAuthRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Masuk dengan Google'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
  });

  testWidgets('signed in: app opens on Beranda', (tester) async {
    await tester.pumpWidget(appWith(FakeAuthRepository(signedIn: true)));
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Masuk sebagai pemilik@contoh.id'), findsOneWidget);
  });

  testWidgets('signing in goes to Beranda, signing out returns to sign-in',
      (tester) async {
    final auth = FakeAuthRepository();
    await tester.pumpWidget(appWith(auth));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('google-sign-in')));
    await tester.pumpAndSettle();
    expect(find.text('Beranda'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk dengan Google'), findsOneWidget);
  });
}
