import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/features/catalog/data/catalog_database.dart';
import 'package:nexa/features/catalog/data/catalog_local_data_source.dart';
import 'package:nexa/features/catalog/data/catalog_remote_data_source.dart';
import 'package:nexa/features/catalog/data/demo_catalog_data_source.dart';
import 'package:nexa/features/catalog/data/offline_first_catalog_repository.dart';
import 'package:nexa/features/catalog/domain/catalog_models.dart';

void main() {
  late CatalogDatabase database;
  late CatalogLocalDataSource local;

  setUp(() {
    database = CatalogDatabase.forTesting(NativeDatabase.memory());
    local = CatalogLocalDataSource(database);
  });

  tearDown(() => database.close());

  test('met en cache les boutiques puis les relit sans réseau', () async {
    final online = OfflineFirstCatalogRepository(
      const DemoCatalogDataSource(),
      local,
      clock: () => DateTime.utc(2026, 7, 29, 10),
    );
    final remoteResult = await online.getShops(forceRefresh: true);

    final offline = OfflineFirstCatalogRepository(
      const _FailingCatalogDataSource(),
      local,
      clock: () => DateTime.utc(2026, 7, 29, 11),
    );
    final cacheResult = await offline.getShops(forceRefresh: true);

    expect(remoteResult.source, CatalogSource.demo);
    expect(cacheResult.source, CatalogSource.cache);
    expect(cacheResult.isStale, isTrue);
    expect(cacheResult.data, remoteResult.data);
  });

  test('met une page et les détails produits en cache', () async {
    final repository = OfflineFirstCatalogRepository(
      const DemoCatalogDataSource(),
      local,
    );

    final page = await repository.getProducts(shopId: 'shop-saveurs', limit: 1);
    final cachedProduct = await local.readProduct(page.data.items.single.id);

    expect(cachedProduct, isNotNull);
    expect(cachedProduct!.value, page.data.items.single);
  });
}

class _FailingCatalogDataSource implements CatalogRemoteDataSource {
  const _FailingCatalogDataSource();

  Never _offline() => throw const FormatException('offline');

  @override
  CatalogSource get source => CatalogSource.remote;

  @override
  Future<List<Category>> fetchCategories(String shopId) async => _offline();

  @override
  Future<Product> fetchProduct(String id) async => _offline();

  @override
  Future<CatalogPage<Product>> fetchProducts({
    required String shopId,
    String? categoryId,
    required int offset,
    required int limit,
  }) async => _offline();

  @override
  Future<Shop> fetchShop(String id) async => _offline();

  @override
  Future<List<Shop>> fetchShops() async => _offline();
}
