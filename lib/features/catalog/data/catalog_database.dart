import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'catalog_database.g.dart';

class CatalogCacheEntries extends Table {
  TextColumn get key => text()();
  TextColumn get payload => text()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(tables: [CatalogCacheEntries])
class CatalogDatabase extends _$CatalogDatabase {
  CatalogDatabase() : super(driftDatabase(name: 'nexa_catalog'));

  CatalogDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  Future<CatalogCacheEntry?> readEntry(String cacheKey) {
    return (select(
      catalogCacheEntries,
    )..where((entry) => entry.key.equals(cacheKey))).getSingleOrNull();
  }

  Future<void> writeEntry({
    required String cacheKey,
    required String payload,
    required DateTime cachedAt,
  }) {
    return into(catalogCacheEntries).insertOnConflictUpdate(
      CatalogCacheEntriesCompanion.insert(
        key: cacheKey,
        payload: payload,
        cachedAt: cachedAt,
      ),
    );
  }
}
