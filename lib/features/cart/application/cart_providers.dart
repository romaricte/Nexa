import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/supabase_provider.dart';
import '../../auth/application/auth_providers.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog_models.dart';
import '../data/cart_local_data_source.dart';
import '../data/offline_first_cart_repository.dart';
import '../data/supabase_cart_remote_data_source.dart';
import '../domain/cart_models.dart';
import '../domain/cart_repository.dart';

final cartRepositoryProvider = Provider<CartRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final user = ref.watch(authUserProvider).value;
  final remote = client != null && user != null
      ? SupabaseCartRemoteDataSource(client, user.id)
      : null;
  return OfflineFirstCartRepository(
    CartLocalDataSource(ref.watch(catalogDatabaseProvider)),
    ref.watch(catalogRepositoryProvider),
    remote: remote,
  );
}, name: 'cartRepositoryProvider');

final cartProvider = AsyncNotifierProvider<CartController, Cart>(
  CartController.new,
  name: 'cartProvider',
);

class CartController extends AsyncNotifier<Cart> {
  @override
  Future<Cart> build() {
    return ref.watch(cartRepositoryProvider).getCart();
  }

  Future<Cart> addItem({
    required Product product,
    required ProductVariant variant,
    int quantity = 1,
    bool replaceDifferentShop = false,
  }) async {
    final shop =
        (await ref.read(catalogRepositoryProvider).getShop(product.shopId))
            .data;
    return _mutate(
      () => ref
          .read(cartRepositoryProvider)
          .addItem(
            product: product,
            shop: shop,
            variant: variant,
            quantity: quantity,
            replaceDifferentShop: replaceDifferentShop,
          ),
    );
  }

  Future<Cart> setQuantity(String variantId, int quantity) {
    return _mutate(
      () => ref.read(cartRepositoryProvider).setQuantity(variantId, quantity),
    );
  }

  Future<Cart> removeItem(String variantId) {
    return _mutate(
      () => ref.read(cartRepositoryProvider).removeItem(variantId),
    );
  }

  Future<Cart> clear() {
    return _mutate(() => ref.read(cartRepositoryProvider).clear());
  }

  Future<Cart> synchronize() {
    return _mutate(() => ref.read(cartRepositoryProvider).synchronize());
  }

  Future<Cart> _mutate(Future<Cart> Function() operation) async {
    final previous = state;
    state = const AsyncLoading();
    try {
      final cart = await operation();
      state = AsyncData(cart);
      return cart;
    } catch (error, stackTrace) {
      state = previous;
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}
