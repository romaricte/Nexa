import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/features/catalog/data/catalog_database.dart';
import 'package:nexa/features/catalog/data/demo_catalog_repository.dart';
import 'package:nexa/features/search/data/catalog_search_repository.dart';
import 'package:nexa/features/search/data/search_local_store.dart';
import 'package:nexa/features/search/domain/search_models.dart';

void main() {
  late CatalogDatabase database;
  late CatalogSearchRepository repository;

  setUp(() {
    database = CatalogDatabase.forTesting(NativeDatabase.memory());
    repository = CatalogSearchRepository(
      const DemoCatalogRepository(),
      SearchLocalStore(database),
    );
  });

  tearDown(() => database.close());

  test('recherche dans le produit et le nom de la boutique', () async {
    final productResult = await repository.searchProducts(
      query: 'cafe',
      filters: const ProductSearchFilters(),
      sort: ProductSearchSort.relevance,
    );
    final shopResult = await repository.searchProducts(
      query: 'akwa',
      filters: const ProductSearchFilters(),
      sort: ProductSearchSort.relevance,
    );

    expect(productResult.items.single.product.id, 'product-cafe');
    expect(shopResult.items.map((item) => item.product.shopId).toSet(), {
      'shop-tech',
    });
  });

  test('applique filtre, tri et pagination', () async {
    final first = await repository.searchProducts(
      query: 'a',
      filters: const ProductSearchFilters(shopId: 'shop-saveurs'),
      sort: ProductSearchSort.priceDescending,
      limit: 1,
    );
    final second = await repository.searchProducts(
      query: 'a',
      filters: const ProductSearchFilters(shopId: 'shop-saveurs'),
      sort: ProductSearchSort.priceDescending,
      offset: 1,
      limit: 1,
    );

    expect(first.items.single.product.id, 'product-cafe');
    expect(first.hasMore, isTrue);
    expect(second.items.single.product.id, 'product-plantain');
  });

  test('persiste localement historique et favoris', () async {
    const preferences = SearchPreferencesState(
      history: ['café', 'chargeur'],
      favoriteProductIds: {'product-cafe'},
    );

    await repository.writePreferences(preferences);

    expect(await repository.readPreferences(), preferences);
    expect(
      (await repository.getProductsByIds(
        preferences.favoriteProductIds,
      )).single.product.id,
      'product-cafe',
    );
  });
}
