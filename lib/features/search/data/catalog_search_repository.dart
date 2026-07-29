import '../../catalog/domain/catalog_models.dart';
import '../../catalog/domain/catalog_repository.dart';
import '../domain/search_models.dart';
import '../domain/search_repository.dart';
import 'search_local_store.dart';

class CatalogSearchRepository implements SearchRepository {
  CatalogSearchRepository(this._catalog, this._localStore);

  final CatalogRepository _catalog;
  final SearchLocalStore _localStore;

  Future<List<ProductSearchItem>>? _index;

  @override
  Future<List<ProductSearchItem>> getProductsByIds(
    Set<String> productIds,
  ) async {
    if (productIds.isEmpty) return const [];
    final index = await _loadIndex();
    return index.where((item) => productIds.contains(item.product.id)).toList();
  }

  @override
  Future<SearchPreferencesState> readPreferences() {
    return _localStore.readPreferences();
  }

  @override
  Future<ProductSearchPage> searchProducts({
    required String query,
    required ProductSearchFilters filters,
    required ProductSearchSort sort,
    int offset = 0,
    int limit = 10,
  }) async {
    final normalizedQuery = _normalize(query);
    final matching = (await _loadIndex()).where((item) {
      final product = item.product;
      final matchesQuery =
          normalizedQuery.isEmpty ||
          _normalize(product.name).contains(normalizedQuery) ||
          _normalize(product.description).contains(normalizedQuery) ||
          _normalize(item.shop.name).contains(normalizedQuery);
      final matchesShop =
          filters.shopId == null || product.shopId == filters.shopId;
      final matchesAvailability = !filters.onlyAvailable || product.isAvailable;
      return matchesQuery && matchesShop && matchesAvailability;
    }).toList();

    matching.sort(
      (left, right) => _compare(left, right, sort, normalizedQuery),
    );
    final safeOffset = offset.clamp(0, matching.length);
    final end = (safeOffset + limit).clamp(0, matching.length);

    return ProductSearchPage(
      items: matching.sublist(safeOffset, end),
      offset: safeOffset,
      hasMore: end < matching.length,
      total: matching.length,
    );
  }

  @override
  Future<void> writePreferences(SearchPreferencesState preferences) {
    return _localStore.writePreferences(preferences);
  }

  Future<List<ProductSearchItem>> _loadIndex() {
    return _index ??= _buildIndex().catchError((Object error) {
      _index = null;
      throw error;
    });
  }

  Future<List<ProductSearchItem>> _buildIndex() async {
    final shops = (await _catalog.getShops()).data;
    final items = <ProductSearchItem>[];
    for (final shop in shops) {
      var offset = 0;
      const pageSize = 50;
      while (true) {
        final page = (await _catalog.getProducts(
          shopId: shop.id,
          offset: offset,
          limit: pageSize,
        )).data;
        items.addAll(
          page.items.map(
            (product) => ProductSearchItem(product: product, shop: shop),
          ),
        );
        if (!page.hasMore || page.items.isEmpty) break;
        offset += page.items.length;
      }
    }
    return items;
  }

  int _compare(
    ProductSearchItem left,
    ProductSearchItem right,
    ProductSearchSort sort,
    String query,
  ) {
    final leftProduct = left.product;
    final rightProduct = right.product;
    return switch (sort) {
      ProductSearchSort.priceAscending => _price(
        leftProduct,
      ).compareTo(_price(rightProduct)),
      ProductSearchSort.priceDescending => _price(
        rightProduct,
      ).compareTo(_price(leftProduct)),
      ProductSearchSort.ratingDescending =>
        (rightProduct.rating ?? 0).compareTo(leftProduct.rating ?? 0),
      ProductSearchSort.relevance => _relevance(
        left,
        query,
      ).compareTo(_relevance(right, query)),
    };
  }

  int _price(Product product) => product.minimumPriceMinor ?? 1 << 62;

  int _relevance(ProductSearchItem item, String query) {
    final name = _normalize(item.product.name);
    if (name == query) return 0;
    if (name.startsWith(query)) return 1;
    if (name.contains(query)) return 2;
    if (_normalize(item.shop.name).contains(query)) return 3;
    return 4;
  }

  String _normalize(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp('[àáâäãå]'), 'a')
        .replaceAll(RegExp('[ç]'), 'c')
        .replaceAll(RegExp('[èéêë]'), 'e')
        .replaceAll(RegExp('[ìíîï]'), 'i')
        .replaceAll(RegExp('[ñ]'), 'n')
        .replaceAll(RegExp('[òóôöõ]'), 'o')
        .replaceAll(RegExp('[ùúûü]'), 'u')
        .replaceAll(RegExp('[ýÿ]'), 'y');
  }
}
