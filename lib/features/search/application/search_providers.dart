import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../catalog/application/catalog_providers.dart';
import '../data/catalog_search_repository.dart';
import '../data/search_local_store.dart';
import '../domain/search_models.dart';
import '../domain/search_repository.dart';

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  return CatalogSearchRepository(
    ref.watch(catalogRepositoryProvider),
    SearchLocalStore(ref.watch(catalogDatabaseProvider)),
  );
}, name: 'searchRepositoryProvider');

final searchDebounceDurationProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 350),
  name: 'searchDebounceDurationProvider',
);

final searchPreferencesProvider =
    AsyncNotifierProvider<SearchPreferencesController, SearchPreferencesState>(
      SearchPreferencesController.new,
      name: 'searchPreferencesProvider',
    );

class SearchPreferencesController
    extends AsyncNotifier<SearchPreferencesState> {
  @override
  Future<SearchPreferencesState> build() {
    return ref.watch(searchRepositoryProvider).readPreferences();
  }

  Future<void> rememberQuery(String query) async {
    final normalized = query.trim();
    if (normalized.length < 2) return;
    final current = state.value ?? await future;
    final next = SearchPreferencesState(
      history: [
        normalized,
        ...current.history.where(
          (item) => item.toLowerCase() != normalized.toLowerCase(),
        ),
      ].take(8).toList(),
      favoriteProductIds: current.favoriteProductIds,
    );
    await _save(next);
  }

  Future<void> clearHistory() async {
    final current = state.value ?? await future;
    await _save(
      SearchPreferencesState(favoriteProductIds: current.favoriteProductIds),
    );
  }

  Future<void> toggleFavorite(String productId) async {
    final current = state.value ?? await future;
    final favorites = {...current.favoriteProductIds};
    if (!favorites.remove(productId)) favorites.add(productId);
    await _save(
      SearchPreferencesState(
        history: current.history,
        favoriteProductIds: favorites,
      ),
    );
  }

  Future<void> _save(SearchPreferencesState next) async {
    final previous = state;
    state = AsyncData(next);
    try {
      await ref.read(searchRepositoryProvider).writePreferences(next);
    } on Object catch (error, stackTrace) {
      state = previous;
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}

class ProductSearchState {
  const ProductSearchState({
    this.query = '',
    this.items = const [],
    this.filters = const ProductSearchFilters(),
    this.sort = ProductSearchSort.relevance,
    this.hasMore = false,
    this.total = 0,
    this.isSearching = false,
    this.isLoadingMore = false,
    this.error,
  });

  final String query;
  final List<ProductSearchItem> items;
  final ProductSearchFilters filters;
  final ProductSearchSort sort;
  final bool hasMore;
  final int total;
  final bool isSearching;
  final bool isLoadingMore;
  final Object? error;

  ProductSearchState copyWith({
    String? query,
    List<ProductSearchItem>? items,
    ProductSearchFilters? filters,
    ProductSearchSort? sort,
    bool? hasMore,
    int? total,
    bool? isSearching,
    bool? isLoadingMore,
    Object? error,
    bool clearError = false,
  }) {
    return ProductSearchState(
      query: query ?? this.query,
      items: items ?? this.items,
      filters: filters ?? this.filters,
      sort: sort ?? this.sort,
      hasMore: hasMore ?? this.hasMore,
      total: total ?? this.total,
      isSearching: isSearching ?? this.isSearching,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : error ?? this.error,
    );
  }
}

final productSearchProvider =
    NotifierProvider<ProductSearchController, ProductSearchState>(
      ProductSearchController.new,
      name: 'productSearchProvider',
    );

class ProductSearchController extends Notifier<ProductSearchState> {
  static const minimumQueryLength = 2;
  static const _pageSize = 10;

  Timer? _debounce;
  int _requestVersion = 0;

  @override
  ProductSearchState build() {
    ref.onDispose(() => _debounce?.cancel());
    return const ProductSearchState();
  }

  void updateQuery(String value) {
    _debounce?.cancel();
    _requestVersion++;
    state = state.copyWith(
      query: value,
      items: const [],
      hasMore: false,
      total: 0,
      isSearching: false,
      isLoadingMore: false,
      clearError: true,
    );
    if (value.trim().length < minimumQueryLength) return;
    _debounce = Timer(
      ref.read(searchDebounceDurationProvider),
      () => unawaited(_runSearch(reset: true)),
    );
  }

  Future<void> submitQuery([String? value]) async {
    if (value != null) {
      state = state.copyWith(query: value);
    }
    _debounce?.cancel();
    _requestVersion++;
    if (state.query.trim().length < minimumQueryLength) {
      state = state.copyWith(
        items: const [],
        hasMore: false,
        total: 0,
        isSearching: false,
        clearError: true,
      );
      return;
    }
    await _runSearch(reset: true);
  }

  Future<void> setFilters(ProductSearchFilters filters) async {
    if (filters == state.filters) return;
    state = state.copyWith(filters: filters);
    await submitQuery();
  }

  Future<void> setSort(ProductSearchSort sort) async {
    if (sort == state.sort) return;
    state = state.copyWith(sort: sort);
    await submitQuery();
  }

  Future<void> retry() => submitQuery();

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore || state.isSearching) return;
    final request = ++_requestVersion;
    final expectedQuery = state.query;
    final expectedFilters = state.filters;
    final expectedSort = state.sort;
    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final page = await ref
          .read(searchRepositoryProvider)
          .searchProducts(
            query: expectedQuery,
            filters: expectedFilters,
            sort: expectedSort,
            offset: state.items.length,
            limit: _pageSize,
          );
      if (request != _requestVersion ||
          expectedQuery != state.query ||
          expectedFilters != state.filters ||
          expectedSort != state.sort) {
        return;
      }
      state = state.copyWith(
        items: [...state.items, ...page.items],
        hasMore: page.hasMore,
        total: page.total,
        isLoadingMore: false,
      );
    } on Object catch (error) {
      if (request == _requestVersion) {
        state = state.copyWith(isLoadingMore: false, error: error);
      }
    }
  }

  Future<void> _runSearch({required bool reset}) async {
    final query = state.query.trim();
    if (query.length < minimumQueryLength) return;
    final request = ++_requestVersion;
    final expectedFilters = state.filters;
    final expectedSort = state.sort;
    state = state.copyWith(
      items: reset ? const [] : state.items,
      isSearching: true,
      isLoadingMore: false,
      clearError: true,
    );
    try {
      final page = await ref
          .read(searchRepositoryProvider)
          .searchProducts(
            query: query,
            filters: expectedFilters,
            sort: expectedSort,
            limit: _pageSize,
          );
      if (request != _requestVersion ||
          query != state.query.trim() ||
          expectedFilters != state.filters ||
          expectedSort != state.sort) {
        return;
      }
      state = state.copyWith(
        items: page.items,
        hasMore: page.hasMore,
        total: page.total,
        isSearching: false,
      );
      unawaited(
        ref.read(searchPreferencesProvider.notifier).rememberQuery(query),
      );
    } on Object catch (error) {
      if (request == _requestVersion) {
        state = state.copyWith(
          items: const [],
          hasMore: false,
          total: 0,
          isSearching: false,
          error: error,
        );
      }
    }
  }
}

final favoriteProductsProvider = FutureProvider<List<ProductSearchItem>>((
  ref,
) async {
  final preferences = await ref.watch(searchPreferencesProvider.future);
  return ref
      .watch(searchRepositoryProvider)
      .getProductsByIds(preferences.favoriteProductIds);
}, name: 'favoriteProductsProvider');
