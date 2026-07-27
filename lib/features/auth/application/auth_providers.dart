import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/backend/supabase_provider.dart';
import '../data/demo_auth_repository.dart';
import '../data/supabase_auth_repository.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

part 'auth_providers.g.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client != null) {
    return SupabaseAuthRepository(client);
  }

  final repository = DemoAuthRepository();
  ref.onDispose(repository.dispose);
  return repository;
}, name: 'authRepositoryProvider');

final authUserProvider = StreamProvider<AuthUser?>((ref) async* {
  final repository = ref.watch(authRepositoryProvider);
  yield repository.currentUser;
  yield* repository.authStateChanges();
}, name: 'authUserProvider');

final authRouteNotifierProvider = Provider<AuthRouteNotifier>((ref) {
  final notifier = AuthRouteNotifier(ref.watch(authRepositoryProvider));
  ref.onDispose(notifier.dispose);
  return notifier;
}, name: 'authRouteNotifierProvider');

class AuthRouteNotifier extends ChangeNotifier {
  AuthRouteNotifier(this._repository) : _currentUser = _repository.currentUser {
    _subscription = _repository.authStateChanges().listen((user) {
      _currentUser = user;
      notifyListeners();
    });
  }

  final AuthRepository _repository;
  late StreamSubscription<AuthUser?> _subscription;
  AuthUser? _currentUser;

  AuthUser? get currentUser => _currentUser;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

@riverpod
class AuthController extends _$AuthController {
  @override
  FutureOr<void> build() {}

  Future<void> signIn({required String email, required String password}) {
    return _execute(
      () => ref
          .read(authRepositoryProvider)
          .signIn(email: email, password: password),
    );
  }

  Future<AuthSignUpResult> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    state = const AsyncLoading();
    try {
      final result = await ref
          .read(authRepositoryProvider)
          .signUp(email: email, password: password, displayName: displayName);
      state = const AsyncData(null);
      return result;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> sendPasswordReset(String email) {
    return _execute(
      () => ref.read(authRepositoryProvider).sendPasswordReset(email),
    );
  }

  Future<void> signOut() {
    return _execute(() => ref.read(authRepositoryProvider).signOut());
  }

  Future<void> _execute(Future<Object?> Function() operation) async {
    state = const AsyncLoading();
    try {
      await operation();
      state = const AsyncData(null);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}
