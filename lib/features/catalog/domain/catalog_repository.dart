import 'catalog_models.dart';

abstract interface class CatalogRepository {
  Future<CatalogSnapshot<List<Shop>>> getShops({bool forceRefresh = false});

  Future<CatalogSnapshot<Shop>> getShop(String id);

  Future<CatalogSnapshot<List<Category>>> getCategories(String shopId);

  Future<CatalogSnapshot<CatalogPage<Product>>> getProducts({
    required String shopId,
    String? categoryId,
    int offset = 0,
    int limit = 10,
  });

  Future<CatalogSnapshot<Product>> getProduct(String id);
}
