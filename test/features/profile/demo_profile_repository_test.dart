import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/features/auth/domain/auth_user.dart';
import 'package:nexa/features/profile/data/demo_profile_repository.dart';

void main() {
  const user = AuthUser(
    id: 'user-1',
    email: 'amina@nexa.test',
    emailVerified: true,
    displayName: 'Amina',
  );

  test('modifie le profil et gère les adresses par défaut', () async {
    final repository = DemoProfileRepository();

    final initial = await repository.getProfile(user);
    expect(initial.displayName, 'Amina');

    final updated = await repository.updateProfile(
      userId: user.id,
      email: user.email,
      displayName: 'Amina N.',
      phone: '+237 600 000 000',
    );
    expect(updated.phone, '+237 600 000 000');

    final home = await repository.addAddress(
      userId: user.id,
      label: 'Maison',
      formattedAddress: 'Bonamoussadi, Douala',
      isDefault: false,
    );
    expect(home.isDefault, isTrue);

    await repository.addAddress(
      userId: user.id,
      label: 'Bureau',
      formattedAddress: 'Akwa, Douala',
      isDefault: true,
    );

    final addresses = await repository.getAddresses(user.id);
    expect(addresses, hasLength(2));
    expect(addresses.where((address) => address.isDefault), hasLength(1));
    expect(
      addresses.singleWhere((address) => address.isDefault).label,
      'Bureau',
    );

    await repository.deleteAddress(userId: user.id, addressId: home.id);
    expect(await repository.getAddresses(user.id), hasLength(1));
  });
}
