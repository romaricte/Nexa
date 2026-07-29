import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/features/cart/data/cart_local_data_source.dart';
import 'package:nexa/features/cart/data/offline_first_cart_repository.dart';
import 'package:nexa/features/cart/domain/cart_models.dart';
import 'package:nexa/features/catalog/data/catalog_database.dart';
import 'package:nexa/features/catalog/data/demo_catalog_data_source.dart';
import 'package:nexa/features/catalog/data/demo_catalog_repository.dart';

void main() {
  late CatalogDatabase database;
  late CartLocalDataSource local;
  late OfflineFirstCartRepository repository;
  var now = DateTime.utc(2026, 7, 29, 10);

  setUp(() {
    database = CatalogDatabase.forTesting(NativeDatabase.memory());
    local = CartLocalDataSource(database);
    repository = OfflineFirstCartRepository(
      local,
      const DemoCatalogRepository(),
      clock: () => now,
    );
  });

  tearDown(() => database.close());

  test(
    'persiste les variantes, quantités et totaux en unités entières',
    () async {
      final product = DemoCatalogDataSource.products.first;
      final variant = product.variants.first;
      final shop = DemoCatalogDataSource.shops.first;

      final added = await repository.addItem(
        product: product,
        shop: shop,
        variant: variant,
        quantity: 2,
      );
      final restarted = OfflineFirstCartRepository(
        local,
        const DemoCatalogRepository(),
        clock: () => now,
      );
      final restored = await restarted.getCart();

      expect(restored, added);
      expect(restored.items.single.quantity, 2);
      expect(restored.totals.subtotalMinor, 2400);
      expect(restored.totals.serviceFeeMinor, 120);
      expect(restored.totals.estimatedTotalMinor, 2520);
    },
  );

  test('refuse silencieusement aucun changement de boutique', () async {
    final firstProduct = DemoCatalogDataSource.products.first;
    final secondProduct = DemoCatalogDataSource.products[2];

    await repository.addItem(
      product: firstProduct,
      shop: DemoCatalogDataSource.shops.first,
      variant: firstProduct.variants.first,
    );

    expect(
      () => repository.addItem(
        product: secondProduct,
        shop: DemoCatalogDataSource.shops[1],
        variant: secondProduct.variants.first,
      ),
      throwsA(isA<CartShopConflict>()),
    );

    final replaced = await repository.addItem(
      product: secondProduct,
      shop: DemoCatalogDataSource.shops[1],
      variant: secondProduct.variants.first,
      replaceDifferentShop: true,
    );
    expect(replaced.shopId, 'shop-tech');
    expect(replaced.items.single.product.id, 'product-chargeur');
  });

  test('respecte le stock pour les changements de quantité', () async {
    final product = DemoCatalogDataSource.products[2];
    final variant = product.variants.first;
    await repository.addItem(
      product: product,
      shop: DemoCatalogDataSource.shops[1],
      variant: variant,
      quantity: variant.stockAvailable,
    );

    await expectLater(
      repository.setQuantity(variant.id, variant.stockAvailable + 1),
      throwsA(isA<CartQuantityFailure>()),
    );

    now = now.add(const Duration(minutes: 1));
    final removed = await repository.setQuantity(variant.id, 0);
    expect(removed.isEmpty, isTrue);
  });
}
