import 'package:firebase_auth/firebase_auth.dart' as firebase;

import '../auth.dart';
import 'app_backend.dart';
import 'cloudflare_api_client.dart';

class FirebaseAuthService implements AuthService {
  const FirebaseAuthService(this._auth, this._api, {this.adminOnly = false});

  final firebase.FirebaseAuth _auth;
  final CloudflareApiClient _api;
  final bool adminOnly;

  @override
  Stream<void> get passwordRecoveryEvents => const Stream<void>.empty();

  @override
  Future<AppSession?> restoreSession() async {
    final user = _auth.currentUser ?? await _auth.authStateChanges().first;
    if (user == null || user.isAnonymous) return null;
    return _sessionFor(user);
  }

  @override
  Future<AppSession> authenticate({
    required String identifier,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: identifier.trim().toLowerCase(),
        password: password,
      );
      final session = await _sessionFor(credential.user!);
      if (adminOnly && session.role == AppRole.user) {
        await _auth.signOut();
        throw const AuthException(
          'This account does not have access to the Athletic Commons Admin app.',
        );
      }
      return session;
    } on firebase.FirebaseAuthException catch (error) {
      throw AuthException(_friendly(error));
    } on BackendException catch (error) {
      throw AuthException(error.message);
    }
  }

  @override
  Future<AppSession> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final current = _auth.currentUser;
      final firebase.UserCredential credential;
      if (current?.isAnonymous == true) {
        credential = await current!.linkWithCredential(
          firebase.EmailAuthProvider.credential(
            email: normalizedEmail,
            password: password,
          ),
        );
      } else {
        credential = await _auth.createUserWithEmailAndPassword(
          email: normalizedEmail,
          password: password,
        );
      }
      final user = credential.user!;
      await user.updateDisplayName(displayName.trim());
      if (!user.emailVerified) await user.sendEmailVerification();
      await user.getIdToken(true);
      await _api.request(
        'PATCH',
        '/profile',
        authenticated: true,
        body: {'displayName': displayName.trim()},
      );
      return _sessionFor(user);
    } on firebase.FirebaseAuthException catch (error) {
      throw AuthException(_friendly(error));
    } on BackendException catch (error) {
      throw AuthException(error.message);
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
    } on firebase.FirebaseAuthException catch (error) {
      throw AuthException(_friendly(error));
    }
  }

  @override
  Future<void> updatePassword(String password) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('Sign in to update your password.');
    }
    try {
      await user.updatePassword(password);
    } on firebase.FirebaseAuthException catch (error) {
      throw AuthException(_friendly(error));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  Future<AppSession> _sessionFor(firebase.User user) async {
    final value = await _api.request('GET', '/me', authenticated: true);
    final row = Map<String, dynamic>.from(value! as Map);
    final role = switch (row['role'] as String?) {
      'venue_admin' || 'platform_admin' => AppRole.admin,
      'super_admin' => AppRole.superAdmin,
      _ => AppRole.user,
    };
    return AppSession(
      userId: user.uid,
      role: role,
      displayName:
          row['displayName'] as String? ??
          user.displayName ??
          user.email!.split('@').first,
      email: user.email ?? row['email'] as String? ?? '',
    );
  }

  String _friendly(
    firebase.FirebaseAuthException error,
  ) => switch (error.code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'The email or password is incorrect.',
    'email-already-in-use' || 'credential-already-in-use' =>
      'An account already exists for that email address.',
    'invalid-email' => 'Enter a valid email address.',
    'weak-password' =>
      'Use a stronger password with at least eight characters.',
    'network-request-failed' => 'Check your internet connection and try again.',
    'requires-recent-login' => 'Sign in again before changing your password.',
    _ => error.message ?? 'Authentication could not be completed.',
  };
}
