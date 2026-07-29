import 'dart:convert';

import '../../catalog/domain/catalog_models.dart';
import '../domain/cart_models.dart';

abstract final class CartCodec {
  static String encode(Cart cart) => jsonEncode(_cartToJson(cart));

  static Cart decode(String value) {
    return _cartFromJson(jsonDecode(value) as Map<String, dynamic>);
  }

  static Map<String, dynamic> _cartToJson(Cart cart) => {
    'id': cart.id,
    'shopId': cart.shopId,
    'shopName': cart.shopName,
    'version': cart.version,
    'updatedAt': cart.updatedAt.toUtc().toIso8601String(),
    'syncStatus': cart.syncStatus.name,
    'items': cart.items.map(_itemToJson).toList(),
    'conflicts': cart.conflicts.map(_conflictToJson).toList(),
  };

  static Cart _cartFromJson(Map<String, dynamic> json) => Cart(
    id: json['id'] as String?,
    shopId: json['shopId'] as String?,
    shopName: json['shopName'] as String?,
    version: json['version'] as int? ?? 0,
    updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
    syncStatus: CartSyncStatus.values.byName(
      json['syncStatus'] as String? ?? CartSyncStatus.localOnly.name,
    ),
    items: (json['items'] as List<dynamic>? ?? const [])
        .map((item) => _itemFromJson(Map<String, dynamic>.from(item as Map)))
        .toList(),
    conflicts: (json['conflicts'] as List<dynamic>? ?? const [])
        .map(
          (item) => _conflictFromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
  );

  static Map<String, dynamic> _itemToJson(CartItem item) => {
    'product': _productToJson(item.product),
    'variant': _variantToJson(item.variant),
    'quantity': item.quantity,
    'priceSeenMinor': item.priceSeenMinor,
  };

  static CartItem _itemFromJson(Map<String, dynamic> json) => CartItem(
    product: _productFromJson(
      Map<String, dynamic>.from(json['product'] as Map),
    ),
    variant: _variantFromJson(
      Map<String, dynamic>.from(json['variant'] as Map),
    ),
    quantity: json['quantity'] as int,
    priceSeenMinor: json['priceSeenMinor'] as int,
  );

  static Map<String, dynamic> _productToJson(Product product) => {
    'id': product.id,
    'shopId': product.shopId,
    'categoryId': product.categoryId,
    'name': product.name,
    'description': product.description,
    'imageUrl': product.imageUrl,
    'rating': product.rating,
    'variants': product.variants.map(_variantToJson).toList(),
  };

  static Product _productFromJson(Map<String, dynamic> json) => Product(
    id: json['id'] as String,
    shopId: json['shopId'] as String,
    categoryId: json['categoryId'] as String?,
    name: json['name'] as String,
    description: json['description'] as String? ?? '',
    imageUrl: json['imageUrl'] as String?,
    rating: (json['rating'] as num?)?.toDouble(),
    variants: (json['variants'] as List<dynamic>? ?? const [])
        .map((item) => _variantFromJson(Map<String, dynamic>.from(item as Map)))
        .toList(),
  );

  static Map<String, dynamic> _variantToJson(ProductVariant variant) => {
    'id': variant.id,
    'productId': variant.productId,
    'name': variant.name,
    'sku': variant.sku,
    'priceMinor': variant.priceMinor,
    'stockAvailable': variant.stockAvailable,
    'isActive': variant.isActive,
  };

  static ProductVariant _variantFromJson(Map<String, dynamic> json) {
    return ProductVariant(
      id: json['id'] as String,
      productId: json['productId'] as String,
      name: json['name'] as String,
      sku: json['sku'] as String,
      priceMinor: json['priceMinor'] as int,
      stockAvailable: json['stockAvailable'] as int,
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  static Map<String, dynamic> _conflictToJson(CartConflict conflict) => {
    'type': conflict.type.name,
    'variantId': conflict.variantId,
    'productName': conflict.productName,
    'message': conflict.message,
    'previousPriceMinor': conflict.previousPriceMinor,
    'currentPriceMinor': conflict.currentPriceMinor,
    'requestedQuantity': conflict.requestedQuantity,
    'availableQuantity': conflict.availableQuantity,
  };

  static CartConflict _conflictFromJson(Map<String, dynamic> json) {
    return CartConflict(
      type: CartConflictType.values.byName(json['type'] as String),
      variantId: json['variantId'] as String,
      productName: json['productName'] as String,
      message: json['message'] as String,
      previousPriceMinor: json['previousPriceMinor'] as int?,
      currentPriceMinor: json['currentPriceMinor'] as int?,
      requestedQuantity: json['requestedQuantity'] as int?,
      availableQuantity: json['availableQuantity'] as int?,
    );
  }
}
