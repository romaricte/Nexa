import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/auth_repository.dart';
import '../domain/auth_user.dart' as domain;
import '../domain/authentication_failure.dart';

class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  domain.AuthUser? get currentUser => _mapUser(_client.auth.currentUser);

  @override
  Stream<domain.AuthUser?> authStateChanges() {
    return _client.auth.onAuthStateChange
        .map((state) => _mapUser(state.session?.user))
        .distinct((previous, next) => previous?.id == next?.id);
  }

  @override
  Future<domain.AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = _mapUser(response.user);
      if (user == null) {
        throw const AuthenticationFailure(
          'La session n’a pas pu être créée.',
          code: 'SESSION_MISSING',
        );
      }
      return user;
    } on AuthException catch (error) {
      throw AuthenticationFailure(_friendlyMessage(error.message));
    }
  }

  @override
  Future<domain.AuthSignUpResult> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'display_name': displayName.trim()},
      );
      final user = _mapUser(response.user);
      if (user == null) {
        throw const AuthenticationFailure(
          'Le compte n’a pas pu être créé.',
          code: 'USER_MISSING',
        );
      }
      return domain.AuthSignUpResult(
        user: user,
        emailConfirmationRequired: response.session == null,
      );
    } on AuthException catch (error) {
      throw AuthenticationFailure(_friendlyMessage(error.message));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email.trim());
    } on AuthException catch (error) {
      throw AuthenticationFailure(_friendlyMessage(error.message));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on AuthException catch (error) {
      throw AuthenticationFailure(_friendlyMessage(error.message));
    }
  }

  domain.AuthUser? _mapUser(User? user) {
    if (user == null || user.email == null) {
      return null;
    }
    return domain.AuthUser(
      id: user.id,
      email: user.email!,
      emailVerified: user.emailConfirmedAt != null,
      displayName: user.userMetadata?['display_name'] as String?,
    );
  }

  String _friendlyMessage(String message) {
    final normalized = message.toLowerCase();
    if (normalized.contains('invalid login credentials')) {
      return 'Email ou mot de passe incorrect.';
    }
    if (normalized.contains('already registered')) {
      return 'Un compte existe déjà avec cette adresse email.';
    }
    if (normalized.contains('password')) {
      return 'Le mot de passe ne respecte pas les règles de sécurité.';
    }
    return 'Authentification impossible. Réessayez dans un instant.';
  }
}
