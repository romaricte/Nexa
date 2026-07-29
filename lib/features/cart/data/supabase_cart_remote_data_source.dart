import 'package:supabase_flutter/supabase_flutter.dart';

import '../../catalog/domain/catalog_models.dart';
import '../domain/cart_models.dart';
import '../domain/cart_repository.dart';

class SupabaseCartRemoteDataSource implements CartRemoteDataSource {
  const SupabaseCartRemoteDataSource(this._client, this._userId);

  final SupabaseClient _client;
  final String _userId;

  static const _cartColumns =
      'id,shop_id,version,updated_at,shops(name),'
      'cart_items(quantity,price_seen_minor,'
      'product_variants(id,product_id,name,sku,price_minor,stock_available,'
      'is_active,products(id,shop_id,category_id,name,description,image_url,'
      'rating,status)))';

  @override
  Future<Cart?> fetchCart() async {
    final row = await _client
        .from('carts')
        .select(_cartColumns)
        .eq('user_id', _userId)
        .eq('status', 'active')
        .maybeSingle();
    if (row == null) return null;
    return _mapCart(row);
  }

  @override
  Future<Cart> synchronizeCart(Cart cart) async {
    try {
      await _client.rpc<void>(
        'sync_cart',
        params: {
          'p_shop_id': cart.shopId,
          'p_client_version': cart.version,
          'p_items': [
            for (final item in cart.items)
              {
                'variant_id': item.variant.id,
                'quantity': item.quantity,
                'price_seen_minor': item.priceSeenMinor,
              },
          ],
        },
      );
    } on PostgrestException catch (error) {
      if (error.message.startsWith('CART_VERSION_CONFLICT:')) {
        final current = int.tryParse(error.message.split(':').last) ?? 0;
        throw CartVersionConflict(current);
      }
      rethrow;
    }
    return (await fetchCart()) ?? cart;
  }

  @override
  Future<void> clearCart() async {
    await _client.rpc<void>('clear_cart');
  }

  Cart _mapCart(Map<String, dynamic> row) {
    final shop = row['shops'] as Map<String, dynamic>?;
    final items = <CartItem>[];
    for (final rawItem in row['cart_items'] as List<dynamic>? ?? const []) {
      final item = Map<String, dynamic>.from(rawItem as Map);
      final variantJson = Map<String, dynamic>.from(
        item['product_variants'] as Map,
      );
      final productJson = Map<String, dynamic>.from(
        variantJson['products'] as Map,
      );
      final variant = ProductVariant(
        id: variantJson['id'] as String,
        productId: variantJson['product_id'] as String,
        name: variantJson['name'] as String,
        sku: variantJson['sku'] as String,
        priceMinor: (variantJson['price_minor'] as num).toInt(),
        stockAvailable: (variantJson['stock_available'] as num).toInt(),
        isActive: variantJson['is_active'] as bool? ?? true,
      );
      final product = Product(
        id: productJson['id'] as String,
        shopId: productJson['shop_id'] as String,
        categoryId: productJson['category_id'] as String?,
        name: productJson['name'] as String,
        description: productJson['description'] as String? ?? '',
        imageUrl: productJson['image_url'] as String?,
        rating: (productJson['rating'] as num?)?.toDouble(),
        variants: [variant],
      );
      items.add(
        CartItem(
          product: product,
          variant: variant,
          quantity: (item['quantity'] as num).toInt(),
          priceSeenMinor: (item['price_seen_minor'] as num).toInt(),
        ),
      );
    }
    return Cart(
      id: row['id'] as String,
      shopId: row['shop_id'] as String,
      shopName: shop?['name'] as String?,
      items: items,
      version: (row['version'] as num).toInt(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toUtc(),
      syncStatus: CartSyncStatus.synced,
    );
  }
}
