import '../domain/catalog_models.dart';
import '../domain/catalog_repository.dart';
import 'catalog_local_data_source.dart';
import 'catalog_remote_data_source.dart';

class OfflineFirstCatalogRepository implements CatalogRepository {
  OfflineFirstCatalogRepository(
    this._remote,
    this._local, {
    DateTime Function()? clock,
    this.freshness = const Duration(minutes: 30),
  }) : _clock = clock ?? DateTime.now;

  final CatalogRemoteDataSource _remote;
  final CatalogLocalDataSource _local;
  final DateTime Function() _clock;
  final Duration freshness;

  bool _isFresh(DateTime cachedAt) =>
      _clock().difference(cachedAt) <= freshness;

  @override
  Future<CatalogSnapshot<List<Shop>>> getShops({
    bool forceRefresh = false,
  }) async {
    final cached = await _local.readShops();
    if (!forceRefresh && cached != null && _isFresh(cached.cachedAt)) {
      return CatalogSnapshot(
        data: cached.value,
        source: CatalogSource.cache,
        isStale: false,
        cachedAt: cached.cachedAt,
      );
    }
    try {
      final shops = await _remote.fetchShops();
      final now = _clock();
      await _local.writeShops(shops, now);
      return CatalogSnapshot(
        data: shops,
        source: _remote.source,
        isStale: false,
        cachedAt: now,
      );
    } on Object {
      if (cached == null) rethrow;
      return CatalogSnapshot(
        data: cached.value,
        source: CatalogSource.cache,
        isStale: true,
        cachedAt: cached.cachedAt,
      );
    }
  }

  @override
  Future<CatalogSnapshot<Shop>> getShop(String id) async {
    try {
      final shop = await _remote.fetchShop(id);
      return CatalogSnapshot(
        data: shop,
        source: _remote.source,
        isStale: false,
      );
    } on Object {
      final shops = await _local.readShops();
      if (shops == null) rethrow;
      final shop = shops.value.firstWhere((item) => item.id == id);
      return CatalogSnapshot(
        data: shop,
        source: CatalogSource.cache,
        isStale: true,
        cachedAt: shops.cachedAt,
      );
    }
  }

  @override
  Future<CatalogSnapshot<List<Category>>> getCategories(String shopId) async {
    try {
      final categories = await _remote.fetchCategories(shopId);
      final now = _clock();
      await _local.writeCategories(shopId, categories, now);
      return CatalogSnapshot(
        data: categories,
        source: _remote.source,
        isStale: false,
        cachedAt: now,
      );
    } on Object {
      final cached = await _local.readCategories(shopId);
      if (cached == null) rethrow;
      return CatalogSnapshot(
        data: cached.value,
        source: CatalogSource.cache,
        isStale: true,
        cachedAt: cached.cachedAt,
      );
    }
  }

  @override
  Future<CatalogSnapshot<CatalogPage<Product>>> getProducts({
    required String shopId,
    String? categoryId,
    int offset = 0,
    int limit = 10,
  }) async {
    try {
      final page = await _remote.fetchProducts(
        shopId: shopId,
        categoryId: categoryId,
        offset: offset,
        limit: limit,
      );
      final now = _clock();
      await _local.writePage(
        shopId: shopId,
        categoryId: categoryId,
        limit: limit,
        page: page,
        now: now,
      );
      return CatalogSnapshot(
        data: page,
        source: _remote.source,
        isStale: false,
        cachedAt: now,
      );
    } on Object {
      final cached = await _local.readPage(
        shopId: shopId,
        categoryId: categoryId,
        offset: offset,
        limit: limit,
      );
      if (cached == null) rethrow;
      return CatalogSnapshot(
        data: cached.value,
        source: CatalogSource.cache,
        isStale: true,
        cachedAt: cached.cachedAt,
      );
    }
  }

  @override
  Future<CatalogSnapshot<Product>> getProduct(String id) async {
    try {
      final product = await _remote.fetchProduct(id);
      final now = _clock();
      await _local.writeProduct(product, now);
      return CatalogSnapshot(
        data: product,
        source: _remote.source,
        isStale: false,
        cachedAt: now,
      );
    } on Object {
      final cached = await _local.readProduct(id);
      if (cached == null) rethrow;
      return CatalogSnapshot(
        data: cached.value,
        source: CatalogSource.cache,
        isStale: true,
        cachedAt: cached.cachedAt,
      );
    }
  }
}
