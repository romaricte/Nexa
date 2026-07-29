import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/backend/supabase_provider.dart';
import '../data/catalog_database.dart';
import '../data/catalog_local_data_source.dart';
import '../data/catalog_remote_data_source.dart';
import '../data/demo_catalog_data_source.dart';
import '../data/demo_catalog_repository.dart';
import '../data/offline_first_catalog_repository.dart';
import '../data/supabase_catalog_data_source.dart';
import '../domain/catalog_models.dart';
import '../domain/catalog_repository.dart';

part 'catalog_providers.g.dart';

final catalogDatabaseProvider = Provider<CatalogDatabase>((ref) {
  final database = CatalogDatabase();
  ref.onDispose(database.close);
  return database;
}, name: 'catalogDatabaseProvider');

final catalogRemoteDataSourceProvider = Provider<CatalogRemoteDataSource>((
  ref,
) {
  final client = ref.watch(supabaseClientProvider);
  return client == null
      ? const DemoCatalogDataSource()
      : SupabaseCatalogDataSource(client);
}, name: 'catalogRemoteDataSourceProvider');

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  if (ref.watch(supabaseClientProvider) == null) {
    return const DemoCatalogRepository();
  }
  return OfflineFirstCatalogRepository(
    ref.watch(catalogRemoteDataSourceProvider),
    CatalogLocalDataSource(ref.watch(catalogDatabaseProvider)),
  );
}, name: 'catalogRepositoryProvider');

@riverpod
Future<CatalogSnapshot<List<Shop>>> shops(Ref ref) {
  return ref.watch(catalogRepositoryProvider).getShops();
}

@riverpod
Future<CatalogSnapshot<Shop>> shop(Ref ref, String id) {
  return ref.watch(catalogRepositoryProvider).getShop(id);
}

@riverpod
Future<CatalogSnapshot<List<Category>>> shopCategories(Ref ref, String shopId) {
  return ref.watch(catalogRepositoryProvider).getCategories(shopId);
}

@riverpod
Future<CatalogSnapshot<Product>> product(Ref ref, String id) {
  return ref.watch(catalogRepositoryProvider).getProduct(id);
}

class ProductListState {
  const ProductListState({
    required this.items,
    required this.hasMore,
    required this.source,
    required this.isStale,
    this.selectedCategoryId,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<Product> items;
  final bool hasMore;
  final CatalogSource source;
  final bool isStale;
  final String? selectedCategoryId;
  final bool isLoadingMore;
  final Object? loadMoreError;

  ProductListState copyWith({
    List<Product>? items,
    bool? hasMore,
    CatalogSource? source,
    bool? isStale,
    String? selectedCategoryId,
    bool clearCategory = false,
    bool? isLoadingMore,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return ProductListState(
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      source: source ?? this.source,
      isStale: isStale ?? this.isStale,
      selectedCategoryId: clearCategory
          ? null
          : selectedCategoryId ?? this.selectedCategoryId,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: clearLoadMoreError
          ? null
          : loadMoreError ?? this.loadMoreError,
    );
  }
}

@riverpod
class ShopProducts extends _$ShopProducts {
  static const _pageSize = 10;

  @override
  Future<ProductListState> build(String shopId) => _loadFirstPage();

  Future<ProductListState> _loadFirstPage({String? categoryId}) async {
    final snapshot = await ref
        .read(catalogRepositoryProvider)
        .getProducts(shopId: shopId, categoryId: categoryId, limit: _pageSize);
    return ProductListState(
      items: snapshot.data.items,
      hasMore: snapshot.data.hasMore,
      source: snapshot.source,
      isStale: snapshot.isStale,
      selectedCategoryId: categoryId,
    );
  }

  Future<void> selectCategory(String? categoryId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _loadFirstPage(categoryId: categoryId),
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;
    state = AsyncData(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );
    try {
      final snapshot = await ref
          .read(catalogRepositoryProvider)
          .getProducts(
            shopId: shopId,
            categoryId: current.selectedCategoryId,
            offset: current.items.length,
            limit: _pageSize,
          );
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...snapshot.data.items],
          hasMore: snapshot.data.hasMore,
          source: snapshot.source,
          isStale: snapshot.isStale,
          isLoadingMore: false,
        ),
      );
    } on Object catch (error) {
      state = AsyncData(
        current.copyWith(isLoadingMore: false, loadMoreError: error),
      );
    }
  }
}
