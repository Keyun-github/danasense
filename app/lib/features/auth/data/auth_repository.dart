import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Thrown when signing in fails. [message] is user-facing (Bahasa Indonesia).
class SignInFailure implements Exception {
  const SignInFailure(this.message);
  final String message;

  @override
  String toString() => 'SignInFailure: $message';
}

/// Authentication used by the router guard and the sign-in screen.
abstract class AuthRepository {
  /// Emits whenever the signed-in state may have changed.
  Stream<void> get changes;

  bool get isSignedIn;

  /// Email of the signed-in user, if any.
  String? get currentEmail;

  /// Id of the signed-in user, if any.
  String? get currentUserId;

  /// Returns normally on success, returns `false` if the user cancelled,
  /// throws [SignInFailure] on any other failure.
  Future<bool> signInWithGoogle();

  Future<void> signOut();
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) =>
      throw UnimplementedError('Override authRepositoryProvider in main()'),
);

/// Native Google Sign-In (google_sign_in 7.x / Credential Manager on Android)
/// whose ID token is exchanged for a Supabase session.
class SupabaseGoogleAuthRepository implements AuthRepository {
  SupabaseGoogleAuthRepository({
    required GoTrueClient auth,
    required GoogleSignIn googleSignIn,
  }) : _auth = auth, // ignore: prefer_initializing_formals
       _google = googleSignIn;

  final GoTrueClient _auth;
  final GoogleSignIn _google;

  /// Must be called once, before any other GoogleSignIn call.
  static Future<void> initializeGoogle({
    required String webClientId,
    String? iosClientId,
  }) {
    return GoogleSignIn.instance.initialize(
      serverClientId: webClientId,
      clientId: iosClientId,
    );
  }

  @override
  Stream<void> get changes => _auth.onAuthStateChange;

  @override
  bool get isSignedIn => _auth.currentSession != null;

  @override
  String? get currentEmail => _auth.currentUser?.email;

  @override
  String? get currentUserId => _auth.currentUser?.id;

  @override
  Future<bool> signInWithGoogle() async {
    final GoogleSignInAccount account;
    try {
      account = await _google.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return false;
      }
      throw SignInFailure(_messageFor(e.code));
    }

    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw const SignInFailure(
        'Google tidak mengirim token identitas. Coba lagi.',
      );
    }

    try {
      await _auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
    } on AuthException catch (e) {
      throw SignInFailure('Gagal masuk ke server: ${e.message}');
    }
    return true;
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      // Supabase drops the local session first, so the user is signed out even
      // when telling the server fails (for example, offline).
    }
    try {
      await _google.signOut();
    } on GoogleSignInException {
      // The Supabase session is already gone; nothing else to do.
    }
  }

  static String _messageFor(GoogleSignInExceptionCode code) {
    switch (code) {
      case GoogleSignInExceptionCode.clientConfigurationError:
      case GoogleSignInExceptionCode.providerConfigurationError:
        return 'Konfigurasi Google Sign-In belum benar. '
            'Periksa Client ID dan SHA-1 di Google Cloud.';
      case GoogleSignInExceptionCode.uiUnavailable:
        return 'Layar login Google tidak bisa ditampilkan.';
      default:
        return 'Gagal masuk dengan Google. Coba lagi.';
    }
  }
}
