import '../domain/catalog_models.dart';

abstract interface class CatalogRemoteDataSource {
  CatalogSource get source;

  Future<List<Shop>> fetchShops();

  Future<Shop> fetchShop(String id);

  Future<List<Category>> fetchCategories(String shopId);

  Future<CatalogPage<Product>> fetchProducts({
    required String shopId,
    String? categoryId,
    required int offset,
    required int limit,
  });

  Future<Product> fetchProduct(String id);
}
