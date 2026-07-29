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
}
