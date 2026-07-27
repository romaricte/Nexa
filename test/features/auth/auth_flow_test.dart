import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/app/app.dart';
import 'package:nexa/app/config/app_config.dart';

void main() {
  testWidgets('protège le profil puis ouvre une session locale', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appConfigProvider.overrideWithValue(AppConfig.development)],
        child: const NexaApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Connexion'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('login-email')),
      'client@nexa.test',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'mot-de-passe',
    );
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();

    expect(find.text('Démonstration locale'), findsOneWidget);
    expect(find.text('client'), findsOneWidget);

    await tester.tap(find.byTooltip('Se déconnecter'));
    await tester.pumpAndSettle();

    expect(find.text('Connexion'), findsOneWidget);
  });
}
