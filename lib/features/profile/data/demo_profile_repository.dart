import 'dart:typed_data';

import '../../auth/domain/auth_user.dart';
import '../domain/profile_repository.dart';
import '../domain/user_profile.dart';

class DemoProfileRepository implements ProfileRepository {
  final _profiles = <String, UserProfile>{};
  final _addresses = <String, List<UserAddress>>{};
  var _nextAddressId = 1;

  @override
  Future<UserProfile> getProfile(AuthUser user) async {
    return _profiles.putIfAbsent(
      user.id,
      () => UserProfile(
        id: user.id,
        email: user.email,
        displayName: user.displayName ?? user.email.split('@').first,
      ),
    );
  }

  @override
  Future<UserProfile> updateProfile({
    required String userId,
    required String email,
    required String displayName,
    String? phone,
  }) async {
    final current = _profiles[userId];
    final profile = UserProfile(
      id: userId,
      email: email,
      displayName: displayName.trim(),
      phone: phone?.trim().isEmpty == true ? null : phone?.trim(),
      avatarUrl: current?.avatarUrl,
    );
    _profiles[userId] = profile;
    return profile;
  }

  @override
  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String extension,
  }) async {
    final current = _profiles[userId];
    if (current == null) {
      throw StateError('Profil local introuvable.');
    }
    final avatarUrl = 'demo://avatar/${bytes.length}.$extension';
    _profiles[userId] = UserProfile(
      id: current.id,
      email: current.email,
      displayName: current.displayName,
      phone: current.phone,
      avatarUrl: avatarUrl,
    );
    return avatarUrl;
  }

  @override
  Future<List<UserAddress>> getAddresses(String userId) async {
    return List.unmodifiable(_addresses[userId] ?? const []);
  }

  @override
  Future<UserAddress> addAddress({
    required String userId,
    required String label,
    required String formattedAddress,
    required bool isDefault,
  }) async {
    final addresses = _addresses.putIfAbsent(userId, () => []);
    if (isDefault) {
      for (var index = 0; index < addresses.length; index++) {
        final address = addresses[index];
        addresses[index] = UserAddress(
          id: address.id,
          userId: address.userId,
          label: address.label,
          formattedAddress: address.formattedAddress,
          isDefault: false,
        );
      }
    }
    final address = UserAddress(
      id: 'demo-address-${_nextAddressId++}',
      userId: userId,
      label: label.trim(),
      formattedAddress: formattedAddress.trim(),
      isDefault: isDefault || addresses.isEmpty,
    );
    addresses.add(address);
    return address;
  }

  @override
  Future<void> deleteAddress({
    required String userId,
    required String addressId,
  }) async {
    _addresses[userId]?.removeWhere((address) => address.id == addressId);
  }
}
