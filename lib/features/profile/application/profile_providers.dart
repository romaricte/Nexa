import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/backend/supabase_provider.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/domain/auth_user.dart';
import '../data/demo_profile_repository.dart';
import '../data/supabase_profile_repository.dart';
import '../domain/profile_repository.dart';
import '../domain/user_profile.dart';

part 'profile_providers.g.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null
      ? DemoProfileRepository()
      : SupabaseProfileRepository(client);
}, name: 'profileRepositoryProvider');

final profileProvider = FutureProvider<UserProfile>((ref) async {
  final user = await _requireUser(ref);
  return ref.watch(profileRepositoryProvider).getProfile(user);
}, name: 'profileProvider');

final addressesProvider = FutureProvider<List<UserAddress>>((ref) async {
  final user = await _requireUser(ref);
  return ref.watch(profileRepositoryProvider).getAddresses(user.id);
}, name: 'addressesProvider');

Future<AuthUser> _requireUser(Ref ref) async {
  final user = await ref.watch(authUserProvider.future);
  if (user == null) {
    throw StateError('Une session est nécessaire.');
  }
  return user;
}

@riverpod
class ProfileController extends _$ProfileController {
  @override
  FutureOr<void> build() {}

  Future<void> updateProfile({
    required String displayName,
    String? phone,
  }) async {
    final user = await _requireUser(ref);
    await _execute(() async {
      await ref
          .read(profileRepositoryProvider)
          .updateProfile(
            userId: user.id,
            email: user.email,
            displayName: displayName,
            phone: phone,
          );
      ref.invalidate(profileProvider);
    });
  }

  Future<void> uploadAvatar({
    required Uint8List bytes,
    required String extension,
  }) async {
    final user = await _requireUser(ref);
    await _execute(() async {
      await ref
          .read(profileRepositoryProvider)
          .uploadAvatar(userId: user.id, bytes: bytes, extension: extension);
      ref.invalidate(profileProvider);
    });
  }

  Future<void> addAddress({
    required String label,
    required String formattedAddress,
    required bool isDefault,
  }) async {
    final user = await _requireUser(ref);
    await _execute(() async {
      await ref
          .read(profileRepositoryProvider)
          .addAddress(
            userId: user.id,
            label: label,
            formattedAddress: formattedAddress,
            isDefault: isDefault,
          );
      ref.invalidate(addressesProvider);
    });
  }

  Future<void> deleteAddress(String addressId) async {
    final user = await _requireUser(ref);
    await _execute(() async {
      await ref
          .read(profileRepositoryProvider)
          .deleteAddress(userId: user.id, addressId: addressId);
      ref.invalidate(addressesProvider);
    });
  }

  Future<void> _execute(Future<void> Function() operation) async {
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
