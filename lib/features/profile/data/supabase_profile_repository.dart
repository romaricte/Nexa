import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/domain/auth_user.dart' as domain;
import '../domain/profile_repository.dart';
import '../domain/user_profile.dart';

class SupabaseProfileRepository implements ProfileRepository {
  const SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<UserProfile> getProfile(domain.AuthUser user) async {
    final data = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    if (data != null) {
      return _mapProfile(data, email: user.email);
    }

    final created = await _client
        .from('profiles')
        .upsert({
          'id': user.id,
          'display_name': user.displayName ?? user.email.split('@').first,
        })
        .select()
        .single();
    return _mapProfile(created, email: user.email);
  }

  @override
  Future<UserProfile> updateProfile({
    required String userId,
    required String email,
    required String displayName,
    String? phone,
  }) async {
    final data = await _client
        .from('profiles')
        .update({
          'display_name': displayName.trim(),
          'phone': phone?.trim().isEmpty == true ? null : phone?.trim(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', userId)
        .select()
        .single();
    return _mapProfile(data, email: email);
  }

  @override
  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String extension,
  }) async {
    final normalizedExtension = extension.toLowerCase() == 'png'
        ? 'png'
        : 'jpg';
    final path = '$userId/avatar.$normalizedExtension';
    final contentType = normalizedExtension == 'png'
        ? 'image/png'
        : 'image/jpeg';
    final storage = _client.storage.from('avatars');
    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(
        upsert: true,
        contentType: contentType,
        cacheControl: '3600',
      ),
    );
    final publicUrl = storage.getPublicUrl(path);
    final versionedUrl =
        '$publicUrl?v=${DateTime.now().millisecondsSinceEpoch}';
    await _client
        .from('profiles')
        .update({'avatar_url': versionedUrl})
        .eq('id', userId);
    return versionedUrl;
  }

  @override
  Future<List<UserAddress>> getAddresses(String userId) async {
    final rows = await _client
        .from('addresses')
        .select()
        .eq('user_id', userId)
        .order('is_default', ascending: false)
        .order('created_at');
    return [for (final row in rows) _mapAddress(row)];
  }

  @override
  Future<UserAddress> addAddress({
    required String userId,
    required String label,
    required String formattedAddress,
    required bool isDefault,
  }) async {
    final data = await _client.rpc<Map<String, dynamic>>(
      'create_user_address',
      params: {
        'p_label': label.trim(),
        'p_formatted_address': formattedAddress.trim(),
        'p_is_default': isDefault,
      },
    );
    return _mapAddress(data);
  }

  @override
  Future<void> deleteAddress({
    required String userId,
    required String addressId,
  }) async {
    await _client
        .from('addresses')
        .delete()
        .eq('id', addressId)
        .eq('user_id', userId);
  }

  UserProfile _mapProfile(Map<String, dynamic> data, {required String email}) {
    return UserProfile(
      id: data['id'] as String,
      email: email,
      displayName: data['display_name'] as String,
      phone: data['phone'] as String?,
      avatarUrl: data['avatar_url'] as String?,
    );
  }

  UserAddress _mapAddress(Map<String, dynamic> data) {
    return UserAddress(
      id: data['id'] as String,
      userId: data['user_id'] as String,
      label: data['label'] as String,
      formattedAddress: data['formatted_address'] as String,
      isDefault: data['is_default'] as bool,
    );
  }
}
