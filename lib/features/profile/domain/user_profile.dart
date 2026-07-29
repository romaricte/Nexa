class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.displayName,
    this.phone,
    this.avatarUrl,
  });

  final String id;
  final String email;
  final String displayName;
  final String? phone;
  final String? avatarUrl;
}

class UserAddress {
  const UserAddress({
    required this.id,
    required this.userId,
    required this.label,
    required this.formattedAddress,
    required this.isDefault,
  });

  final String id;
  final String userId;
  final String label;
  final String formattedAddress;
  final bool isDefault;
}
