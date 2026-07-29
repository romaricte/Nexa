import 'dart:convert';

import '../../catalog/data/catalog_database.dart';
import '../domain/search_models.dart';

class SearchLocalStore {
  const SearchLocalStore(this._database);

  final CatalogDatabase _database;

  static const _preferencesKey = 'search:preferences:v1';

  Future<SearchPreferencesState> readPreferences() async {
    final entry = await _database.readEntry(_preferencesKey);
    if (entry == null) return const SearchPreferencesState();

    try {
      final json = jsonDecode(entry.payload) as Map<String, dynamic>;
      return SearchPreferencesState(
        history: (json['history'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .toList(),
        favoriteProductIds:
            (json['favoriteProductIds'] as List<dynamic>? ?? const [])
                .whereType<String>()
                .toSet(),
      );
    } on Object {
      return const SearchPreferencesState();
    }
  }

  Future<void> writePreferences(SearchPreferencesState preferences) {
    return _database.writeEntry(
      cacheKey: _preferencesKey,
      payload: jsonEncode({
        'history': preferences.history,
        'favoriteProductIds': preferences.favoriteProductIds.toList()..sort(),
      }),
      cachedAt: DateTime.now().toUtc(),
    );
  }
}
