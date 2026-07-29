import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/features/catalog/data/demo_catalog_data_source.dart';
import 'package:nexa/features/catalog/domain/catalog_models.dart';
import 'package:nexa/features/search/application/search_providers.dart';
import 'package:nexa/features/search/domain/search_models.dart';
import 'package:nexa/features/search/domain/search_repository.dart';

void main() {
  group('contrôleur de recherche', () {
    test('attend la fin de l’anti-rebond avant de rechercher', () async {
      final repository = _FakeSearchRepository()..respondImmediately = true;
      final container = ProviderContainer(
        overrides: [
          searchRepositoryProvider.overrideWithValue(repository),
          searchDebounceDurationProvider.overrideWithValue(
            const Duration(milliseconds: 20),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(productSearchProvider.notifier);
      controller
        ..updateQuery('ca')
        ..updateQuery('caf')
        ..updateQuery('café');

      expect(repository.queries, isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 35));

      expect(repository.queries, ['café']);
    });

    test('ignore une ancienne réponse arrivée après la plus récente', () async {
      final repository = _FakeSearchRepository();
      final container = ProviderContainer(
        overrides: [searchRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      final controller = container.read(productSearchProvider.notifier);

      final oldSearch = controller.submitQuery('café');
      final newSearch = controller.submitQuery('chargeur');

      repository.complete('chargeur', [
        _item('product-chargeur', 'Chargeur USB-C 30 W'),
      ]);
      await newSearch;
      repository.complete('café', [_item('product-cafe', 'Café du Moungo')]);
      await oldSearch;

      final state = container.read(productSearchProvider);
      expect(state.query, 'chargeur');
      expect(state.items.single.product.id, 'product-chargeur');
    });

    test('ajoute les pages suivantes sans perdre la première', () async {
      final repository = _FakeSearchRepository()..respondImmediately = true;
      repository.allItems = [
        for (var index = 0; index < 12; index++)
          _item('p$index', 'Produit $index'),
      ];
      final container = ProviderContainer(
        overrides: [searchRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      final controller = container.read(productSearchProvider.notifier);

      await controller.submitQuery('produit');
      expect(container.read(productSearchProvider).items, hasLength(10));

      await controller.loadMore();
      final state = container.read(productSearchProvider);
      expect(state.items, hasLength(12));
      expect(state.hasMore, isFalse);
    });
  });
}

ProductSearchItem _item(String id, String name) {
  final product = Product(
    id: id,
    shopId: 'shop-tech',
    name: name,
    description: '',
    variants: [
      ProductVariant(
        id: 'variant-$id',
        productId: id,
        name: 'Standard',
        sku: 'SKU-$id',
        priceMinor: 1000,
        stockAvailable: 1,
        isActive: true,
      ),
    ],
  );
  return ProductSearchItem(
    product: product,
    shop: DemoCatalogDataSource.shops[1],
  );
}

class _FakeSearchRepository implements SearchRepository {
  final Map<String, Completer<ProductSearchPage>> _pending = {};
  final List<String> queries = [];
  bool respondImmediately = false;
  List<ProductSearchItem> allItems = [];
  SearchPreferencesState preferences = const SearchPreferencesState();

  void complete(String query, List<ProductSearchItem> items) {
    _pending
        .remove(query)!
        .complete(
          ProductSearchPage(
            items: items,
            offset: 0,
            hasMore: false,
            total: items.length,
          ),
        );
  }

  @override
  Future<List<ProductSearchItem>> getProductsByIds(Set<String> productIds) {
    return Future.value(
      allItems.where((item) => productIds.contains(item.product.id)).toList(),
    );
  }

  @override
  Future<SearchPreferencesState> readPreferences() {
    return Future.value(preferences);
  }

  @override
  Future<ProductSearchPage> searchProducts({
    required String query,
    required ProductSearchFilters filters,
    required ProductSearchSort sort,
    int offset = 0,
    int limit = 10,
  }) {
    queries.add(query);
    if (respondImmediately) {
      final source = allItems.isEmpty
          ? [_item('result-$query', query)]
          : allItems;
      final end = (offset + limit).clamp(0, source.length);
      return Future.value(
        ProductSearchPage(
          items: source.sublist(offset, end),
          offset: offset,
          hasMore: end < source.length,
          total: source.length,
        ),
      );
    }
    final completer = Completer<ProductSearchPage>();
    _pending[query] = completer;
    return completer.future;
  }

  @override
  Future<void> writePreferences(SearchPreferencesState preferences) async {
    this.preferences = preferences;
  }
}
