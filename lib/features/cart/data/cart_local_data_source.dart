import '../../catalog/data/catalog_database.dart';
import '../domain/cart_models.dart';
import 'cart_codec.dart';

class CartLocalDataSource {
  const CartLocalDataSource(this._database);

  final CatalogDatabase _database;

  static const _cartKey = 'cart:current:v1';

  Future<Cart> readCart() async {
    final entry = await _database.readEntry(_cartKey);
    if (entry == null) return Cart.empty();
    try {
      return CartCodec.decode(entry.payload);
    } on Object {
      return Cart.empty();
    }
  }

  Future<void> writeCart(Cart cart) {
    return _database.writeEntry(
      cacheKey: _cartKey,
      payload: CartCodec.encode(cart),
      cachedAt: cart.updatedAt,
    );
  }
}
