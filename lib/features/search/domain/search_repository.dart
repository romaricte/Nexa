import 'search_models.dart';

abstract interface class SearchRepository {
  Future<ProductSearchPage> searchProducts({
    required String query,
    required ProductSearchFilters filters,
    required ProductSearchSort sort,
    int offset = 0,
    int limit = 10,
  });

  Future<List<ProductSearchItem>> getProductsByIds(Set<String> productIds);

  Future<SearchPreferencesState> readPreferences();

  Future<void> writePreferences(SearchPreferencesState preferences);
}
