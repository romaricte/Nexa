import 'dart:async';

import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';
import '../domain/authentication_failure.dart';

class DemoAuthRepository implements AuthRepository {
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;
  var _nextUserId = 1;

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Stream<AuthUser?> authStateChanges() => _controller.stream;

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    _validate(email: email, password: password);
    final user = AuthUser(
      id: 'demo-user-${_nextUserId++}',
      email: email.trim().toLowerCase(),
      emailVerified: true,
      displayName: email.split('@').first,
    );
    _currentUser = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<AuthSignUpResult> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    _validate(email: email, password: password);
    if (displayName.trim().length < 2) {
      throw const AuthenticationFailure(
        'Le nom doit contenir au moins deux caractères.',
        code: 'INVALID_DISPLAY_NAME',
      );
    }
    final user = AuthUser(
      id: 'demo-user-${_nextUserId++}',
      email: email.trim().toLowerCase(),
      emailVerified: true,
      displayName: displayName.trim(),
    );
    _currentUser = user;
    _controller.add(user);
    return AuthSignUpResult(user: user, emailConfirmationRequired: false);
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    if (!_isValidEmail(email)) {
      throw const AuthenticationFailure(
        'Saisissez une adresse email valide.',
        code: 'INVALID_EMAIL',
      );
    }
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();

  void _validate({required String email, required String password}) {
    if (!_isValidEmail(email)) {
      throw const AuthenticationFailure(
        'Saisissez une adresse email valide.',
        code: 'INVALID_EMAIL',
      );
    }
    if (password.length < 8) {
      throw const AuthenticationFailure(
        'Le mot de passe doit contenir au moins huit caractères.',
        code: 'WEAK_PASSWORD',
      );
    }
  }

  bool _isValidEmail(String email) {
    final parts = email.trim().split('@');
    return parts.length == 2 &&
        parts.first.isNotEmpty &&
        parts.last.contains('.');
  }
}
