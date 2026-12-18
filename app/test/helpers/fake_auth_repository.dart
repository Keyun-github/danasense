import 'dart:async';

import 'package:danasense/features/auth/data/auth_repository.dart';

/// In-memory [AuthRepository] for widget tests.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({bool signedIn = false, this.email = 'pemilik@contoh.id'})
      : _signedIn = signedIn; // ignore: prefer_initializing_formals

  final String email;
  final _controller = StreamController<void>.broadcast();
  bool _signedIn;

  /// What the next [signInWithGoogle] call does:
  /// `null` = succeed, `'cancel'` = user cancelled, anything else = failure
  /// with that message.
  String? nextSignInOutcome;
  int signInCalls = 0;
  Completer<void>? holdSignIn;

  @override
  Stream<void> get changes => _controller.stream;

  @override
  bool get isSignedIn => _signedIn;

  @override
  String? get currentEmail => _signedIn ? email : null;

  @override
  Future<bool> signInWithGoogle() async {
    signInCalls++;
    if (holdSignIn != null) await holdSignIn!.future;
    final outcome = nextSignInOutcome;
    if (outcome == 'cancel') return false;
    if (outcome != null) throw SignInFailure(outcome);
    _signedIn = true;
    _controller.add(null);
    return true;
  }

  @override
  Future<void> signOut() async {
    _signedIn = false;
    _controller.add(null);
  }
}
