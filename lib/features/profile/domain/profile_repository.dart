import 'dart:typed_data';

import '../../auth/domain/auth_user.dart';
import 'user_profile.dart';

abstract interface class ProfileRepository {
  Future<UserProfile> getProfile(AuthUser user);

  Future<UserProfile> updateProfile({
    required String userId,
    required String email,
    required String displayName,
    String? phone,
  });

  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String extension,
  });

  Future<List<UserAddress>> getAddresses(String userId);

  Future<UserAddress> addAddress({
    required String userId,
    required String label,
    required String formattedAddress,
    required bool isDefault,
  });

  Future<void> deleteAddress({
    required String userId,
    required String addressId,
  });
}
