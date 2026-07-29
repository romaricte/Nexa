import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/features/catalog/data/catalog_codec.dart';
import 'package:nexa/features/catalog/data/demo_catalog_data_source.dart';
import 'package:nexa/features/catalog/domain/catalog_models.dart';

void main() {
  group('catalogue métier', () {
    test('le prix minimum ignore les variantes indisponibles', () {
      const product = Product(
        id: 'p1',
        shopId: 's1',
        name: 'Produit',
        description: '',
        variants: [
          ProductVariant(
            id: 'v1',
            productId: 'p1',
            name: 'Rupture',
            sku: 'SKU-1',
            priceMinor: 500,
            stockAvailable: 0,
            isActive: true,
          ),
          ProductVariant(
            id: 'v2',
            productId: 'p1',
            name: 'Disponible',
            sku: 'SKU-2',
            priceMinor: 1200,
            stockAvailable: 2,
            isActive: true,
          ),
        ],
      );

      expect(product.minimumPriceMinor, 1200);
      expect(product.isAvailable, isTrue);
    });

    test('formate les montants XAF sans décimales', () {
      expect(12500.asXaf, '12 500 FCFA');
    });

    test('le codec préserve un produit et ses variantes', () {
      final product = DemoCatalogDataSource.products.first;
      final decoded = CatalogCodec.decodeProduct(
        CatalogCodec.encodeProduct(product),
      );

      expect(decoded, product);
    });
  });

  group('source de démonstration', () {
    const source = DemoCatalogDataSource();

    test('filtre les produits par boutique et catégorie', () async {
      final page = await source.fetchProducts(
        shopId: 'shop-saveurs',
        categoryId: 'cat-frais',
        offset: 0,
        limit: 10,
      );

      expect(page.items, hasLength(1));
      expect(page.items.single.id, 'product-plantain');
      expect(page.hasMore, isFalse);
    });

    test('respecte la pagination', () async {
      final first = await source.fetchProducts(
        shopId: 'shop-saveurs',
        offset: 0,
        limit: 1,
      );
      final second = await source.fetchProducts(
        shopId: 'shop-saveurs',
        offset: 1,
        limit: 1,
      );

      expect(first.items.single.id, isNot(second.items.single.id));
      expect(first.hasMore, isTrue);
      expect(second.hasMore, isFalse);
    });
  });
}
