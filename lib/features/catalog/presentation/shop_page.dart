import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/async_value_view.dart';
import '../../../core/presentation/nexa_empty_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_button.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/components/nexa_status_badge.dart';
import '../../../design_system/tokens/nexa_breakpoints.dart';
import '../../../design_system/tokens/nexa_spacing.dart';
import '../application/catalog_providers.dart';
import '../domain/catalog_models.dart';
import 'catalog_artwork.dart';

class ShopPage extends ConsumerWidget {
  const ShopPage({required this.shopId, super.key});

  final String shopId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopProvider(shopId));
    final categories = ref.watch(shopCategoriesProvider(shopId));
    final products = ref.watch(shopProductsProvider(shopId));

    return NexaPageScaffold(
      title: 'Catalogue',
      actions: [
        IconButton(
          tooltip: 'Actualiser',
          onPressed: () {
            ref.invalidate(shopProvider(shopId));
            ref.invalidate(shopCategoriesProvider(shopId));
            ref.invalidate(shopProductsProvider(shopId));
          },
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: AsyncValueView(
        value: shop,
        onRetry: () => ref.invalidate(shopProvider(shopId)),
        data: (shopSnapshot) => SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ShopHeader(snapshot: shopSnapshot),
              const SizedBox(height: NexaSpacing.lg),
              AsyncValueView(
                value: categories,
                onRetry: () => ref.invalidate(shopCategoriesProvider(shopId)),
                data: (categorySnapshot) => _CategoryFilters(
                  categories: categorySnapshot.data,
                  selectedId: products.value?.selectedCategoryId,
                  onSelected: (id) => ref
                      .read(shopProductsProvider(shopId).notifier)
                      .selectCategory(id),
                ),
              ),
              const SizedBox(height: NexaSpacing.lg),
              AsyncValueView(
                value: products,
                loadingLabel: 'Chargement des produits…',
                onRetry: () => ref.invalidate(shopProductsProvider(shopId)),
                data: (state) => _ProductGrid(
                  state: state,
                  onLoadMore: () => ref
                      .read(shopProductsProvider(shopId).notifier)
                      .loadMore(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopHeader extends StatelessWidget {
  const _ShopHeader({required this.snapshot});

  final CatalogSnapshot<Shop> snapshot;

  @override
  Widget build(BuildContext context) {
    final shop = snapshot.data;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112,
          child: CatalogArtwork(
            icon: Icons.storefront_outlined,
            imageUrl: shop.imageUrl,
            height: 112,
          ),
        ),
        const SizedBox(width: NexaSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(shop.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: NexaSpacing.xs),
              Text(shop.description),
              const SizedBox(height: NexaSpacing.sm),
              Wrap(
                spacing: NexaSpacing.sm,
                children: [
                  NexaStatusBadge(
                    label: shop.isOpen ? 'Ouverte' : 'Fermée',
                    tone: shop.isOpen
                        ? NexaStatusTone.success
                        : NexaStatusTone.neutral,
                  ),
                  if (snapshot.isStale)
                    const NexaStatusBadge(
                      label: 'Hors-ligne',
                      tone: NexaStatusTone.warning,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryFilters extends StatelessWidget {
  const _CategoryFilters({
    required this.categories,
    required this.selectedId,
    required this.onSelected,
  });

  final List<Category> categories;
  final String? selectedId;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Catégories', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: NexaSpacing.sm),
        Wrap(
          spacing: NexaSpacing.sm,
          runSpacing: NexaSpacing.sm,
          children: [
            ChoiceChip(
              label: const Text('Tout'),
              selected: selectedId == null,
              onSelected: (_) => onSelected(null),
            ),
            ...categories.map(
              (category) => ChoiceChip(
                label: Text(category.name),
                selected: selectedId == category.id,
                onSelected: (_) => onSelected(category.id),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProductGrid extends StatelessWidget {
  const _ProductGrid({required this.state, required this.onLoadMore});

  final ProductListState state;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (state.items.isEmpty) {
      return const NexaEmptyView(
        title: 'Aucun produit',
        message: 'Cette catégorie ne contient pas encore de produit publié.',
        icon: Icons.inventory_2_outlined,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.isStale) ...[
          const NexaStatusBadge(
            label: 'Catalogue enregistré hors-ligne',
            tone: NexaStatusTone.warning,
          ),
          const SizedBox(height: NexaSpacing.md),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final count = constraints.maxWidth >= NexaBreakpoints.expanded
                ? 3
                : 1;
            final width = count == 1
                ? constraints.maxWidth
                : (constraints.maxWidth - NexaSpacing.md * (count - 1)) / count;
            return Wrap(
              spacing: NexaSpacing.md,
              runSpacing: NexaSpacing.md,
              children: state.items
                  .map(
                    (product) => SizedBox(
                      width: width,
                      child: _ProductCard(product: product),
                    ),
                  )
                  .toList(),
            );
          },
        ),
        if (state.loadMoreError != null) ...[
          const SizedBox(height: NexaSpacing.md),
          Text(
            'La page suivante n’a pas pu être chargée.',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (state.hasMore) ...[
          const SizedBox(height: NexaSpacing.lg),
          Center(
            child: NexaButton(
              label: state.isLoadingMore ? 'Chargement…' : 'Afficher plus',
              onPressed: state.isLoadingMore ? null : onLoadMore,
            ),
          ),
        ],
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final price = product.minimumPriceMinor;
    return NexaCard(
      onTap: () => context.go('/products/${product.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CatalogArtwork(
            icon: Icons.inventory_2_outlined,
            imageUrl: product.imageUrl,
          ),
          const SizedBox(height: NexaSpacing.md),
          Text(product.name, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: NexaSpacing.xs),
          Text(
            product.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: NexaSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  price == null ? 'Indisponible' : 'Dès ${price.asXaf}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (product.rating case final rating?)
                Row(
                  children: [
                    const Icon(Icons.star, size: 18),
                    Text(rating.toStringAsFixed(1)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
