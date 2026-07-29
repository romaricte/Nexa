import '../domain/catalog_models.dart';
import 'catalog_remote_data_source.dart';

class DemoCatalogDataSource implements CatalogRemoteDataSource {
  const DemoCatalogDataSource();

  @override
  CatalogSource get source => CatalogSource.demo;

  static const shops = [
    Shop(
      id: 'shop-saveurs',
      name: 'Saveurs du Mboa',
      slug: 'saveurs-du-mboa',
      description: 'Produits frais et spécialités locales de Douala.',
      isOpen: true,
    ),
    Shop(
      id: 'shop-tech',
      name: 'Akwa Tech',
      slug: 'akwa-tech',
      description: 'Accessoires fiables pour le travail et le mobile.',
      isOpen: true,
    ),
    Shop(
      id: 'shop-style',
      name: 'Nexa Style',
      slug: 'nexa-style',
      description: 'Mode urbaine et créations camerounaises.',
      isOpen: false,
    ),
  ];

  static const categories = [
    Category(
      id: 'cat-frais',
      shopId: 'shop-saveurs',
      name: 'Produits frais',
      slug: 'produits-frais',
    ),
    Category(
      id: 'cat-epicerie',
      shopId: 'shop-saveurs',
      name: 'Épicerie',
      slug: 'epicerie',
    ),
    Category(
      id: 'cat-mobile',
      shopId: 'shop-tech',
      name: 'Mobile',
      slug: 'mobile',
    ),
    Category(
      id: 'cat-bureau',
      shopId: 'shop-tech',
      name: 'Bureau',
      slug: 'bureau',
    ),
    Category(id: 'cat-mode', shopId: 'shop-style', name: 'Mode', slug: 'mode'),
  ];

  static const products = [
    Product(
      id: 'product-plantain',
      shopId: 'shop-saveurs',
      categoryId: 'cat-frais',
      name: 'Plantain mûr',
      description: 'Régime sélectionné, vendu au kilogramme.',
      rating: 4.8,
      variants: [
        ProductVariant(
          id: 'variant-plantain-1kg',
          productId: 'product-plantain',
          name: '1 kg',
          sku: 'MBO-PLA-1KG',
          priceMinor: 1200,
          stockAvailable: 34,
          isActive: true,
        ),
        ProductVariant(
          id: 'variant-plantain-3kg',
          productId: 'product-plantain',
          name: '3 kg',
          sku: 'MBO-PLA-3KG',
          priceMinor: 3300,
          stockAvailable: 12,
          isActive: true,
        ),
      ],
    ),
    Product(
      id: 'product-cafe',
      shopId: 'shop-saveurs',
      categoryId: 'cat-epicerie',
      name: 'Café du Moungo',
      description: 'Café camerounais torréfié, notes de cacao.',
      rating: 4.9,
      variants: [
        ProductVariant(
          id: 'variant-cafe-250',
          productId: 'product-cafe',
          name: '250 g',
          sku: 'MBO-CAF-250',
          priceMinor: 3500,
          stockAvailable: 18,
          isActive: true,
        ),
      ],
    ),
    Product(
      id: 'product-chargeur',
      shopId: 'shop-tech',
      categoryId: 'cat-mobile',
      name: 'Chargeur USB-C 30 W',
      description: 'Charge rapide, protection contre la surchauffe.',
      rating: 4.6,
      variants: [
        ProductVariant(
          id: 'variant-chargeur-noir',
          productId: 'product-chargeur',
          name: 'Noir',
          sku: 'AKW-CHR-BLK',
          priceMinor: 12500,
          stockAvailable: 9,
          isActive: true,
        ),
        ProductVariant(
          id: 'variant-chargeur-blanc',
          productId: 'product-chargeur',
          name: 'Blanc',
          sku: 'AKW-CHR-WHT',
          priceMinor: 12500,
          stockAvailable: 0,
          isActive: true,
        ),
      ],
    ),
    Product(
      id: 'product-support',
      shopId: 'shop-tech',
      categoryId: 'cat-bureau',
      name: 'Support ordinateur',
      description: 'Support aluminium réglable pour ordinateur portable.',
      rating: 4.7,
      variants: [
        ProductVariant(
          id: 'variant-support-standard',
          productId: 'product-support',
          name: 'Standard',
          sku: 'AKW-SUP-STD',
          priceMinor: 18500,
          stockAvailable: 6,
          isActive: true,
        ),
      ],
    ),
    Product(
      id: 'product-chemise',
      shopId: 'shop-style',
      categoryId: 'cat-mode',
      name: 'Chemise Ndop',
      description: 'Coupe moderne et empiècements inspirés du Ndop.',
      rating: 4.9,
      variants: [
        ProductVariant(
          id: 'variant-chemise-m',
          productId: 'product-chemise',
          name: 'Taille M',
          sku: 'NST-NDP-M',
          priceMinor: 24000,
          stockAvailable: 4,
          isActive: true,
        ),
      ],
    ),
  ];

  Future<void> _latency() =>
      Future<void>.delayed(const Duration(milliseconds: 180));

  @override
  Future<List<Shop>> fetchShops() async {
    await _latency();
    return shops;
  }

  @override
  Future<Shop> fetchShop(String id) async {
    await _latency();
    return shops.firstWhere((shop) => shop.id == id);
  }

  @override
  Future<List<Category>> fetchCategories(String shopId) async {
    await _latency();
    return categories.where((category) => category.shopId == shopId).toList();
  }

  @override
  Future<CatalogPage<Product>> fetchProducts({
    required String shopId,
    String? categoryId,
    required int offset,
    required int limit,
  }) async {
    await _latency();
    final matching = products
        .where(
          (product) =>
              product.shopId == shopId &&
              (categoryId == null || product.categoryId == categoryId),
        )
        .toList();
    final end = (offset + limit).clamp(0, matching.length);
    final items = offset >= matching.length
        ? <Product>[]
        : matching.sublist(offset, end);
    return CatalogPage(
      items: items,
      offset: offset,
      hasMore: end < matching.length,
    );
  }

  @override
  Future<Product> fetchProduct(String id) async {
    await _latency();
    return products.firstWhere((product) => product.id == id);
  }
}
