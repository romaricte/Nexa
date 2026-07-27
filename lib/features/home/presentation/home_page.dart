import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/config/app_config.dart';
import '../../../app/router/app_router.dart';
import '../../../app/theme/theme_controller.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_button.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/components/nexa_status_badge.dart';
import '../../../design_system/tokens/nexa_breakpoints.dart';
import '../../../design_system/tokens/nexa_spacing.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final themeMode = ref.watch(themeControllerProvider);

    return NexaPageScaffold(
      title: 'Nexa',
      actions: [
        IconButton(
          tooltip: 'Changer de thème',
          onPressed: () {
            ref
                .read(themeControllerProvider.notifier)
                .toggle(MediaQuery.platformBrightnessOf(context));
          },
          icon: Icon(
            themeMode == ThemeMode.dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
          ),
        ),
        const SizedBox(width: NexaSpacing.xs),
      ],
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: NexaSpacing.sm,
              runSpacing: NexaSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Fondation du produit',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                NexaStatusBadge(
                  label: config.label,
                  tone: config.environment == AppEnvironment.production
                      ? NexaStatusTone.success
                      : NexaStatusTone.info,
                ),
              ],
            ),
            const SizedBox(height: NexaSpacing.xs),
            Text(
              'Le Sprint 1 pose les conventions qui permettront aux futures '
              'fonctionnalités de rester cohérentes, testables et adaptatives.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: NexaSpacing.xl),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= NexaBreakpoints.expanded
                    ? 3
                    : 1;
                final cardWidth = columns == 1
                    ? constraints.maxWidth
                    : (constraints.maxWidth -
                              (NexaSpacing.md * (columns - 1))) /
                          columns;
                return Wrap(
                  spacing: NexaSpacing.md,
                  runSpacing: NexaSpacing.md,
                  children: [
                    _FoundationCard(
                      width: cardWidth,
                      icon: Icons.layers_outlined,
                      title: 'Architecture',
                      description:
                          'Découpage feature-first, dépendances explicites et '
                          'configuration par environnement.',
                    ),
                    _FoundationCard(
                      width: cardWidth,
                      icon: Icons.palette_outlined,
                      title: 'Design system',
                      description:
                          'Thèmes clair et sombre, tokens et composants '
                          'réutilisables accessibles.',
                    ),
                    _FoundationCard(
                      width: cardWidth,
                      icon: Icons.verified_outlined,
                      title: 'Qualité',
                      description:
                          'Analyse stricte, erreurs centralisées et première '
                          'pyramide de tests.',
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: NexaSpacing.xl),
            NexaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Prochaine étape',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: NexaSpacing.xs),
                  const Text(
                    'Le Sprint 2 branchera l’authentification et les profils '
                    'sur ce socle sans modifier les fondations.',
                  ),
                  const SizedBox(height: NexaSpacing.md),
                  NexaButton(
                    label: 'Voir la recherche',
                    icon: Icons.search,
                    onPressed: () => context.go(AppRoutes.search),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FoundationCard extends StatelessWidget {
  const _FoundationCard({
    required this.width,
    required this.icon,
    required this.title,
    required this.description,
  });

  final double width;
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: NexaCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 32, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: NexaSpacing.md),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: NexaSpacing.xs),
            Text(description),
          ],
        ),
      ),
    );
  }
}
