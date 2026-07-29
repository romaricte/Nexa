import '../domain/catalog_models.dart';
import '../domain/catalog_repository.dart';
import 'demo_catalog_data_source.dart';

class DemoCatalogRepository implements CatalogRepository {
  const DemoCatalogRepository([this._source = const DemoCatalogDataSource()]);

  final DemoCatalogDataSource _source;

  CatalogSnapshot<T> _snapshot<T>(T data) =>
      CatalogSnapshot(data: data, source: CatalogSource.demo, isStale: false);

  @override
  Future<CatalogSnapshot<List<Category>>> getCategories(String shopId) async {
    return _snapshot(await _source.fetchCategories(shopId));
  }

  @override
  Future<CatalogSnapshot<Product>> getProduct(String id) async {
    return _snapshot(await _source.fetchProduct(id));
  }

  @override
  Future<CatalogSnapshot<CatalogPage<Product>>> getProducts({
    required String shopId,
    String? categoryId,
    int offset = 0,
    int limit = 10,
  }) async {
    return _snapshot(
      await _source.fetchProducts(
        shopId: shopId,
        categoryId: categoryId,
        offset: offset,
        limit: limit,
      ),
    );
  }

  @override
  Future<CatalogSnapshot<Shop>> getShop(String id) async {
    return _snapshot(await _source.fetchShop(id));
  }

  @override
  Future<CatalogSnapshot<List<Shop>>> getShops({
    bool forceRefresh = false,
  }) async {
    return _snapshot(await _source.fetchShops());
  }
}
