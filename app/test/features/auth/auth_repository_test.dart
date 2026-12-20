import 'package:danasense/features/auth/data/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockAuth extends Mock implements GoTrueClient {}

class _MockGoogle extends Mock implements GoogleSignIn {}

void main() {
  test(
    'signing out offline still signs out of Google and does not throw',
    () async {
      final auth = _MockAuth();
      final google = _MockGoogle();
      when(() => auth.signOut()).thenThrow(http.ClientException('offline'));
      when(() => google.signOut()).thenAnswer((_) async {});

      await SupabaseGoogleAuthRepository(
        auth: auth,
        googleSignIn: google,
      ).signOut();

      verify(() => google.signOut()).called(1);
    },
  );
}
