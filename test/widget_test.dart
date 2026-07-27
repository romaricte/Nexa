import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/app/app.dart';
import 'package:nexa/app/config/app_config.dart';

void main() {
  testWidgets('affiche la fondation Nexa sur un écran compact', (tester) async {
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

    expect(find.text('Fondation du produit'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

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
        overrides: [appConfigProvider.overrideWithValue(AppConfig.development)],
        child: const NexaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
