import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/features/auth/data/demo_auth_repository.dart';
import 'package:nexa/features/auth/domain/auth_user.dart';
import 'package:nexa/features/auth/domain/authentication_failure.dart';

void main() {
  late DemoAuthRepository repository;

  setUp(() => repository = DemoAuthRepository());
  tearDown(() => repository.dispose());

  test('crée puis ferme une session observable', () async {
    final events = expectLater(
      repository.authStateChanges(),
      emitsInOrder([isA<AuthUser>(), isNull]),
    );

    final result = await repository.signUp(
      email: 'amina@nexa.test',
      password: 'mot-de-passe-solide',
      displayName: 'Amina',
    );

    expect(result.emailConfirmationRequired, isFalse);
    expect(repository.currentUser?.displayName, 'Amina');

    await repository.signOut();
    await events;
    expect(repository.currentUser, isNull);
  });

  test('refuse un mot de passe trop court', () {
    expect(
      () => repository.signIn(email: 'amina@nexa.test', password: 'court'),
      throwsA(isA<AuthenticationFailure>()),
    );
  });
}
