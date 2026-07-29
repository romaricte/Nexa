import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/config/app_config.dart';
import '../../../app/theme/theme_controller.dart';
import '../../../core/presentation/async_value_view.dart';
import '../../../core/presentation/nexa_empty_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/components/nexa_status_badge.dart';
import '../../../design_system/tokens/nexa_breakpoints.dart';
import '../../../design_system/tokens/nexa_spacing.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../catalog/presentation/catalog_artwork.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final themeMode = ref.watch(themeControllerProvider);
    final shops = ref.watch(shopsProvider);

    return NexaPageScaffold(
      title: 'Nexa',
      actions: [
        IconButton(
          tooltip: 'Actualiser les boutiques',
          onPressed: () => ref.invalidate(shopsProvider),
          icon: const Icon(Icons.refresh),
        ),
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
      body: AsyncValueView(
        value: shops,
        loadingLabel: 'Chargement des boutiques…',
        onRetry: () => ref.invalidate(shopsProvider),
        data: (snapshot) =>
            _ShopList(snapshot: snapshot, environmentLabel: config.label),
      ),
    );
  }
}

class _ShopList extends StatelessWidget {
  const _ShopList({required this.snapshot, required this.environmentLabel});

  final CatalogSnapshot<List<Shop>> snapshot;
  final String environmentLabel;

  @override
  Widget build(BuildContext context) {
    if (snapshot.data.isEmpty) {
      return const NexaEmptyView(
        title: 'Aucune boutique',
        message: 'Les boutiques publiées apparaîtront ici.',
        icon: Icons.storefront_outlined,
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: NexaSpacing.sm,
            runSpacing: NexaSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Boutiques locales',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              NexaStatusBadge(
                label: snapshot.source == CatalogSource.demo
                    ? 'Données de démonstration'
                    : environmentLabel,
                tone: snapshot.isStale
                    ? NexaStatusTone.warning
                    : NexaStatusTone.info,
              ),
            ],
          ),
          const SizedBox(height: NexaSpacing.xs),
          Text(
            'Découvrez les commerces, puis parcourez leurs produits et '
            'leurs variantes en XAF.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          if (snapshot.isStale) ...[
            const SizedBox(height: NexaSpacing.md),
            const _OfflineBanner(),
          ],
          const SizedBox(height: NexaSpacing.xl),
          LayoutBuilder(
            builder: (context, constraints) {
              final columnCount =
                  constraints.maxWidth >= NexaBreakpoints.expanded ? 3 : 1;
              final width = columnCount == 1
                  ? constraints.maxWidth
                  : (constraints.maxWidth -
                            NexaSpacing.md * (columnCount - 1)) /
                        columnCount;
              return Wrap(
                spacing: NexaSpacing.md,
                runSpacing: NexaSpacing.md,
                children: snapshot.data
                    .map(
                      (shop) => SizedBox(
                        width: width,
                        child: _ShopCard(shop: shop),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({required this.shop});

  final Shop shop;

  @override
  Widget build(BuildContext context) {
    return NexaCard(
      onTap: () => context.go('/shops/${shop.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CatalogArtwork(
            icon: Icons.storefront_outlined,
            imageUrl: shop.imageUrl,
          ),
          const SizedBox(height: NexaSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  shop.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              NexaStatusBadge(
                label: shop.isOpen ? 'Ouverte' : 'Fermée',
                tone: shop.isOpen
                    ? NexaStatusTone.success
                    : NexaStatusTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: NexaSpacing.xs),
          Text(shop.description, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: NexaSpacing.md),
          const Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('Voir le catalogue'),
              SizedBox(width: NexaSpacing.xs),
              Icon(Icons.arrow_forward, size: 18),
            ],
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(12),
      child: const Padding(
        padding: EdgeInsets.all(NexaSpacing.md),
        child: Row(
          children: [
            Icon(Icons.cloud_off_outlined),
            SizedBox(width: NexaSpacing.sm),
            Expanded(
              child: Text(
                'Connexion indisponible : les dernières données enregistrées '
                'sont affichées.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
