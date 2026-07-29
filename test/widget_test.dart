import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/app/app.dart';
import 'package:nexa/app/config/app_config.dart';
import 'package:nexa/features/catalog/application/catalog_providers.dart';
import 'package:nexa/features/catalog/data/catalog_database.dart';

void main() {
  late CatalogDatabase database;

  setUp(() {
    database = CatalogDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() => database.close());

  testWidgets('affiche les boutiques Nexa sur un écran compact', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(AppConfig.development),
          catalogDatabaseProvider.overrideWithValue(database),
        ],
        child: const NexaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Boutiques locales'), findsOneWidget);
    expect(find.text('Saveurs du Mboa'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Saveurs du Mboa'));
    await tester.pumpAndSettle();

    expect(find.text('Catégories'), findsOneWidget);
    expect(find.text('Plantain mûr'), findsOneWidget);

    await tester.tap(find.text('Plantain mûr'));
    await tester.pumpAndSettle();

    expect(find.text('Choisir une variante'), findsOneWidget);
    expect(find.text('1 200 FCFA'), findsOneWidget);

    await tester.tap(find.text('Recherche'));
    await tester.pumpAndSettle();

    expect(find.text('Commencez une recherche'), findsOneWidget);
  });

  testWidgets('utilise un rail de navigation sur un grand écran', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(AppConfig.development),
          catalogDatabaseProvider.overrideWithValue(database),
        ],
        child: const NexaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('parcourt produit, panier, checkout et commande', (tester) async {
    tester.view
      ..physicalSize = const Size(430, 932)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(AppConfig.development),
          catalogDatabaseProvider.overrideWithValue(database),
        ],
        child: const NexaApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Saveurs du Mboa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plantain mûr'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ajouter au panier'));
    await tester.tap(find.text('Ajouter au panier'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Panier'));
    await tester.pumpAndSettle();
    expect(find.text('Total prévisionnel'), findsOneWidget);

    await tester.ensureVisible(find.text('Continuer vers le checkout'));
    await tester.tap(find.text('Continuer vers le checkout'));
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

    expect(find.text('Devis final'), findsOneWidget);
    await tester.ensureVisible(find.text('Continuer vers le paiement'));
    await tester.tap(find.text('Continuer vers le paiement'));
    await tester.pumpAndSettle();

    expect(find.text('Paiement simulé'), findsOneWidget);
    expect(find.text('Scénario de test'), findsOneWidget);
    await tester.ensureVisible(find.text('Lancer le paiement'));
    await tester.tap(find.text('Lancer le paiement'));
    await tester.pumpAndSettle();

    expect(find.text('Chronologie'), findsOneWidget);
    expect(find.text('Confirmée'), findsWidgets);
    expect(find.text('Payé'), findsOneWidget);
  });
}
