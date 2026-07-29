import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/nexa_empty_view.dart';
import '../../../core/presentation/nexa_error_view.dart';
import '../../../core/presentation/nexa_loading_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/tokens/nexa_spacing.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../catalog/presentation/catalog_artwork.dart';
import '../application/search_providers.dart';
import '../domain/search_models.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late final TextEditingController _queryController;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _queryController = TextEditingController();
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      ref.read(productSearchProvider.notifier).loadMore();
    }
  }

  void _useQuery(String query) {
    _queryController
      ..text = query
      ..selection = TextSelection.collapsed(offset: query.length);
    ref.read(productSearchProvider.notifier).submitQuery(query);
  }

  @override
  void dispose() {
    _queryController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final search = ref.watch(productSearchProvider);
    final preferences = ref.watch(searchPreferencesProvider);
    final shops = ref.watch(shopsProvider);

    return NexaPageScaffold(
      title: 'Recherche',
      body: Column(
        children: [
          SearchBar(
            controller: _queryController,
            hintText: 'Produit ou boutique',
            leading: const Icon(Icons.search),
            trailing: [
              if (search.query.isNotEmpty)
                IconButton(
                  tooltip: 'Effacer la recherche',
                  onPressed: () {
                    _queryController.clear();
                    ref.read(productSearchProvider.notifier).updateQuery('');
                  },
                  icon: const Icon(Icons.close),
                ),
            ],
            onChanged: ref.read(productSearchProvider.notifier).updateQuery,
            onSubmitted: (query) =>
                ref.read(productSearchProvider.notifier).submitQuery(query),
          ),
          const SizedBox(height: NexaSpacing.md),
          _SearchControls(search: search, shops: shops),
          const SizedBox(height: NexaSpacing.md),
          Expanded(
            child: _SearchBody(
              search: search,
              preferences: preferences,
              scrollController: _scrollController,
              onUseQuery: _useQuery,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchControls extends ConsumerWidget {
  const _SearchControls({required this.search, required this.shops});

  final ProductSearchState search;
  final AsyncValue<CatalogSnapshot<List<Shop>>> shops;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(productSearchProvider.notifier);
    final shopItems = shops.value?.data ?? const <Shop>[];
    return Wrap(
      spacing: NexaSpacing.sm,
      runSpacing: NexaSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        DropdownButton<String>(
          value: search.filters.shopId ?? '',
          items: [
            const DropdownMenuItem(value: '', child: Text('Toutes boutiques')),
            ...shopItems.map(
              (shop) =>
                  DropdownMenuItem(value: shop.id, child: Text(shop.name)),
            ),
          ],
          onChanged: (shopId) {
            controller.setFilters(
              search.filters.copyWith(
                shopId: shopId,
                clearShop: shopId == null || shopId.isEmpty,
              ),
            );
          },
        ),
        FilterChip(
          label: const Text('En stock'),
          avatar: const Icon(Icons.inventory_2_outlined, size: 18),
          selected: search.filters.onlyAvailable,
          onSelected: (selected) => controller.setFilters(
            search.filters.copyWith(onlyAvailable: selected),
          ),
        ),
        DropdownButton<ProductSearchSort>(
          value: search.sort,
          items: const [
            DropdownMenuItem(
              value: ProductSearchSort.relevance,
              child: Text('Pertinence'),
            ),
            DropdownMenuItem(
              value: ProductSearchSort.priceAscending,
              child: Text('Prix croissant'),
            ),
            DropdownMenuItem(
              value: ProductSearchSort.priceDescending,
              child: Text('Prix décroissant'),
            ),
            DropdownMenuItem(
              value: ProductSearchSort.ratingDescending,
              child: Text('Mieux notés'),
            ),
          ],
          onChanged: (sort) {
            if (sort != null) controller.setSort(sort);
          },
        ),
      ],
    );
  }
}

class _SearchBody extends ConsumerWidget {
  const _SearchBody({
    required this.search,
    required this.preferences,
    required this.scrollController,
    required this.onUseQuery,
  });

  final ProductSearchState search;
  final AsyncValue<SearchPreferencesState> preferences;
  final ScrollController scrollController;
  final ValueChanged<String> onUseQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (search.query.trim().isEmpty) {
      return _SearchLanding(
        preferences: preferences,
        onUseQuery: onUseQuery,
        scrollController: scrollController,
      );
    }
    if (search.query.trim().length <
        ProductSearchController.minimumQueryLength) {
      return const NexaEmptyView(
        title: 'Précisez votre recherche',
        message: 'Saisissez au moins deux caractères.',
        icon: Icons.manage_search,
      );
    }
    if (search.isSearching && search.items.isEmpty) {
      return const NexaLoadingView(label: 'Recherche des produits…');
    }
    if (search.error != null && search.items.isEmpty) {
      return NexaErrorView(
        title: 'Recherche indisponible',
        message:
            'Le catalogue ne peut pas être interrogé pour le moment. '
            'Vous pouvez réessayer.',
        onRetry: ref.read(productSearchProvider.notifier).retry,
      );
    }
    if (search.items.isEmpty) {
      return NexaEmptyView(
        title: 'Aucun résultat',
        message:
            'Aucun produit ne correspond à « ${search.query.trim()} » '
            'avec ces filtres.',
        icon: Icons.search_off,
      );
    }

    final favorites = preferences.value?.favoriteProductIds ?? const <String>{};
    return ListView.separated(
      controller: scrollController,
      itemCount: search.items.length + 2,
      separatorBuilder: (_, _) => const SizedBox(height: NexaSpacing.sm),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: NexaSpacing.xs),
            child: Text(
              '${search.total} résultat${search.total > 1 ? 's' : ''}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          );
        }
        if (index == search.items.length + 1) {
          if (search.isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.all(NexaSpacing.lg),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (search.error != null) {
            return Padding(
              padding: const EdgeInsets.all(NexaSpacing.md),
              child: Center(
                child: TextButton.icon(
                  onPressed: ref.read(productSearchProvider.notifier).loadMore,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Réessayer la suite'),
                ),
              ),
            );
          }
          return const SizedBox(height: NexaSpacing.lg);
        }
        final item = search.items[index - 1];
        return _SearchProductCard(
          item: item,
          isFavorite: favorites.contains(item.product.id),
        );
      },
    );
  }
}

class _SearchLanding extends ConsumerWidget {
  const _SearchLanding({
    required this.preferences,
    required this.onUseQuery,
    required this.scrollController,
  });

  final AsyncValue<SearchPreferencesState> preferences;
  final ValueChanged<String> onUseQuery;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return preferences.when(
      loading: () => const NexaLoadingView(),
      error: (_, _) => const NexaEmptyView(
        title: 'Commencez une recherche',
        message: 'Recherchez un produit, une description ou une boutique.',
        icon: Icons.manage_search,
      ),
      data: (preferences) {
        final favorites = ref.watch(favoriteProductsProvider);
        final hasContent =
            preferences.history.isNotEmpty ||
            preferences.favoriteProductIds.isNotEmpty;
        if (!hasContent) {
          return const NexaEmptyView(
            title: 'Commencez une recherche',
            message:
                'Recherchez un produit ou une boutique. Vos recherches '
                'récentes et favoris resteront disponibles ici.',
            icon: Icons.manage_search,
          );
        }

        return ListView(
          controller: scrollController,
          children: [
            if (preferences.history.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Recherches récentes',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: ref
                        .read(searchPreferencesProvider.notifier)
                        .clearHistory,
                    child: const Text('Effacer'),
                  ),
                ],
              ),
              Wrap(
                spacing: NexaSpacing.sm,
                runSpacing: NexaSpacing.sm,
                children: preferences.history
                    .map(
                      (query) => ActionChip(
                        avatar: const Icon(Icons.history, size: 18),
                        label: Text(query),
                        onPressed: () => onUseQuery(query),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: NexaSpacing.xl),
            ],
            if (preferences.favoriteProductIds.isNotEmpty) ...[
              Text(
                'Vos favoris',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: NexaSpacing.sm),
              favorites.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(NexaSpacing.lg),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => const Text(
                  'Les favoris ne peuvent pas être chargés pour le moment.',
                ),
                data: (items) => Column(
                  children: items
                      .map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(
                            bottom: NexaSpacing.sm,
                          ),
                          child: _SearchProductCard(
                            item: item,
                            isFavorite: true,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _SearchProductCard extends ConsumerWidget {
  const _SearchProductCard({required this.item, required this.isFavorite});

  final ProductSearchItem item;
  final bool isFavorite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = item.product;
    final price = product.minimumPriceMinor;
    return NexaCard(
      onTap: () => context.go('/products/${product.id}'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: CatalogArtwork(
              icon: Icons.inventory_2_outlined,
              imageUrl: product.imageUrl,
              height: 96,
            ),
          ),
          const SizedBox(width: NexaSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: NexaSpacing.xs),
                Text(
                  item.shop.name,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: NexaSpacing.xs),
                Text(
                  product.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: NexaSpacing.sm),
                Wrap(
                  spacing: NexaSpacing.md,
                  children: [
                    Text(
                      price == null ? 'Indisponible' : 'Dès ${price.asXaf}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (product.rating case final rating?)
                      Text('★ ${rating.toStringAsFixed(1)}'),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
            onPressed: () => ref
                .read(searchPreferencesProvider.notifier)
                .toggleFavorite(product.id),
            icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
          ),
        ],
      ),
    );
  }
}
