import '../domain/catalog_models.dart';
import 'catalog_codec.dart';
import 'catalog_database.dart';

class CatalogLocalDataSource {
  const CatalogLocalDataSource(this._database);

  final CatalogDatabase _database;

  static const shopsKey = 'shops';

  String categoriesKey(String shopId) => 'categories:$shopId';

  String productKey(String id) => 'product:$id';

  String pageKey({
    required String shopId,
    required String? categoryId,
    required int offset,
    required int limit,
  }) => 'products:$shopId:${categoryId ?? 'all'}:$offset:$limit';

  Future<CachedValue<List<Shop>>?> readShops() async {
    final entry = await _database.readEntry(shopsKey);
    if (entry == null) return null;
    return CachedValue(CatalogCodec.decodeShops(entry.payload), entry.cachedAt);
  }

  Future<void> writeShops(List<Shop> shops, DateTime now) {
    return _database.writeEntry(
      cacheKey: shopsKey,
      payload: CatalogCodec.encodeShops(shops),
      cachedAt: now,
    );
  }

  Future<CachedValue<List<Category>>?> readCategories(String shopId) async {
    final entry = await _database.readEntry(categoriesKey(shopId));
    if (entry == null) return null;
    return CachedValue(
      CatalogCodec.decodeCategories(entry.payload),
      entry.cachedAt,
    );
  }

  Future<void> writeCategories(
    String shopId,
    List<Category> categories,
    DateTime now,
  ) {
    return _database.writeEntry(
      cacheKey: categoriesKey(shopId),
      payload: CatalogCodec.encodeCategories(categories),
      cachedAt: now,
    );
  }

  Future<CachedValue<Product>?> readProduct(String id) async {
    final entry = await _database.readEntry(productKey(id));
    if (entry == null) return null;
    return CachedValue(
      CatalogCodec.decodeProduct(entry.payload),
      entry.cachedAt,
    );
  }

  Future<void> writeProduct(Product product, DateTime now) {
    return _database.writeEntry(
      cacheKey: productKey(product.id),
      payload: CatalogCodec.encodeProduct(product),
      cachedAt: now,
    );
  }

  Future<CachedValue<CatalogPage<Product>>?> readPage({
    required String shopId,
    required String? categoryId,
    required int offset,
    required int limit,
  }) async {
    final entry = await _database.readEntry(
      pageKey(
        shopId: shopId,
        categoryId: categoryId,
        offset: offset,
        limit: limit,
      ),
    );
    if (entry == null) return null;
    return CachedValue(CatalogCodec.decodePage(entry.payload), entry.cachedAt);
  }

  Future<void> writePage({
    required String shopId,
    required String? categoryId,
    required int limit,
    required CatalogPage<Product> page,
    required DateTime now,
  }) async {
    await _database.writeEntry(
      cacheKey: pageKey(
        shopId: shopId,
        categoryId: categoryId,
        offset: page.offset,
        limit: limit,
      ),
      payload: CatalogCodec.encodePage(page),
      cachedAt: now,
    );
    for (final product in page.items) {
      await writeProduct(product, now);
    }
  }
}

class CachedValue<T> {
  const CachedValue(this.value, this.cachedAt);

  final T value;
  final DateTime cachedAt;
}
