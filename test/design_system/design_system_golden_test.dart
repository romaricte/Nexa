import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/app/theme/app_theme.dart';
import 'package:nexa/design_system/components/nexa_button.dart';
import 'package:nexa/design_system/components/nexa_card.dart';
import 'package:nexa/design_system/components/nexa_status_badge.dart';
import 'package:nexa/design_system/tokens/nexa_spacing.dart';

void main() {
  testWidgets('catalogue visuel clair et sombre', (tester) async {
    tester.view
      ..physicalSize = const Size(430, 760)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final (name, mode) in [
      ('light', ThemeMode.light),
      ('dark', ThemeMode.dark),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: const _DesignSystemCatalogue(),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byKey(const Key('design-system-catalogue')),
        matchesGoldenFile('goldens/design_system_$name.png'),
      );
    }
  });
}

class _DesignSystemCatalogue extends StatelessWidget {
  const _DesignSystemCatalogue();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('design-system-catalogue'),
      appBar: AppBar(title: const Text('Nexa Design System')),
      body: ListView(
        padding: NexaSpacing.pagePadding,
        children: [
          Text(
            'Composants fondamentaux',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: NexaSpacing.md),
          const Wrap(
            spacing: NexaSpacing.xs,
            runSpacing: NexaSpacing.xs,
            children: [
              NexaStatusBadge(label: 'Confirmée'),
              NexaStatusBadge(
                label: 'Disponible',
                tone: NexaStatusTone.success,
              ),
              NexaStatusBadge(
                label: 'Stock faible',
                tone: NexaStatusTone.warning,
              ),
            ],
          ),
          const SizedBox(height: NexaSpacing.lg),
          NexaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Commande NX-7K4P2M',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: NexaSpacing.xs),
                const Text('3 articles · prête pour récupération'),
                const SizedBox(height: NexaSpacing.md),
                const TextField(
                  decoration: InputDecoration(
                    labelText: 'Code de récupération',
                    prefixIcon: Icon(Icons.pin_outlined),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: NexaSpacing.lg),
          Wrap(
            spacing: NexaSpacing.xs,
            runSpacing: NexaSpacing.xs,
            children: [
              NexaButton(label: 'Confirmer', onPressed: () {}),
              NexaButton(
                label: 'Annuler',
                style: NexaButtonStyle.secondary,
                onPressed: () {},
              ),
              NexaButton(
                label: 'Détails',
                style: NexaButtonStyle.text,
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }
}
