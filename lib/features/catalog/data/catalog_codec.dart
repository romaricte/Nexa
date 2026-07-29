import 'dart:convert';

import '../domain/catalog_models.dart';

abstract final class CatalogCodec {
  static String encodeShops(List<Shop> shops) =>
      jsonEncode(shops.map(_shopToJson).toList());

  static List<Shop> decodeShops(String value) {
    return (jsonDecode(value) as List<Object?>)
        .map((item) => _shopFromJson(item! as Map<String, Object?>))
        .toList();
  }

  static String encodeCategories(List<Category> categories) =>
      jsonEncode(categories.map(_categoryToJson).toList());

  static List<Category> decodeCategories(String value) {
    return (jsonDecode(value) as List<Object?>)
        .map((item) => _categoryFromJson(item! as Map<String, Object?>))
        .toList();
  }

  static String encodeProduct(Product product) =>
      jsonEncode(_productToJson(product));

  static Product decodeProduct(String value) =>
      _productFromJson(jsonDecode(value) as Map<String, Object?>);

  static String encodePage(CatalogPage<Product> page) => jsonEncode({
    'items': page.items.map(_productToJson).toList(),
    'offset': page.offset,
    'hasMore': page.hasMore,
  });

  static CatalogPage<Product> decodePage(String value) {
    final json = jsonDecode(value) as Map<String, Object?>;
    return CatalogPage(
      items: (json['items']! as List<Object?>)
          .map((item) => _productFromJson(item! as Map<String, Object?>))
          .toList(),
      offset: json['offset']! as int,
      hasMore: json['hasMore']! as bool,
    );
  }

  static Map<String, Object?> _shopToJson(Shop shop) => {
    'id': shop.id,
    'name': shop.name,
    'slug': shop.slug,
    'description': shop.description,
    'isOpen': shop.isOpen,
    'imageUrl': shop.imageUrl,
  };

  static Shop _shopFromJson(Map<String, Object?> json) => Shop(
    id: json['id']! as String,
    name: json['name']! as String,
    slug: json['slug']! as String,
    description: json['description']! as String,
    isOpen: json['isOpen']! as bool,
    imageUrl: json['imageUrl'] as String?,
  );

  static Map<String, Object?> _categoryToJson(Category category) => {
    'id': category.id,
    'shopId': category.shopId,
    'name': category.name,
    'slug': category.slug,
  };

  static Category _categoryFromJson(Map<String, Object?> json) => Category(
    id: json['id']! as String,
    shopId: json['shopId']! as String,
    name: json['name']! as String,
    slug: json['slug']! as String,
  );

  static Map<String, Object?> _productToJson(Product product) => {
    'id': product.id,
    'shopId': product.shopId,
    'categoryId': product.categoryId,
    'name': product.name,
    'description': product.description,
    'imageUrl': product.imageUrl,
    'rating': product.rating,
    'variants': product.variants.map(_variantToJson).toList(),
  };

  static Product _productFromJson(Map<String, Object?> json) => Product(
    id: json['id']! as String,
    shopId: json['shopId']! as String,
    categoryId: json['categoryId'] as String?,
    name: json['name']! as String,
    description: json['description']! as String,
    imageUrl: json['imageUrl'] as String?,
    rating: (json['rating'] as num?)?.toDouble(),
    variants: (json['variants']! as List<Object?>)
        .map((item) => _variantFromJson(item! as Map<String, Object?>))
        .toList(),
  );

  static Map<String, Object?> _variantToJson(ProductVariant variant) => {
    'id': variant.id,
    'productId': variant.productId,
    'name': variant.name,
    'sku': variant.sku,
    'priceMinor': variant.priceMinor,
    'stockAvailable': variant.stockAvailable,
    'isActive': variant.isActive,
  };

  static ProductVariant _variantFromJson(Map<String, Object?> json) {
    return ProductVariant(
      id: json['id']! as String,
      productId: json['productId']! as String,
      name: json['name']! as String,
      sku: json['sku']! as String,
      priceMinor: json['priceMinor']! as int,
      stockAvailable: json['stockAvailable']! as int,
      isActive: json['isActive']! as bool,
    );
  }
}
