import '../../catalog/domain/catalog_models.dart';
import 'cart_models.dart';

abstract interface class CartRepository {
  Future<Cart> getCart();

  Future<Cart> addItem({
    required Product product,
    required Shop shop,
    required ProductVariant variant,
    int quantity = 1,
    bool replaceDifferentShop = false,
  });

  Future<Cart> setQuantity(String variantId, int quantity);

  Future<Cart> removeItem(String variantId);

  Future<Cart> clear();

  Future<Cart> synchronize();
}

abstract interface class CartRemoteDataSource {
  Future<Cart?> fetchCart();

  Future<Cart> synchronizeCart(Cart cart);

  Future<void> clearCart();
}
