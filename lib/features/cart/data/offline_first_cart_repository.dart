import '../../catalog/domain/catalog_models.dart';
import '../../catalog/domain/catalog_repository.dart';
import '../domain/cart_models.dart';
import '../domain/cart_repository.dart';
import 'cart_local_data_source.dart';

class OfflineFirstCartRepository implements CartRepository {
  OfflineFirstCartRepository(
    this._local,
    this._catalog, {
    this.remote,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final CartLocalDataSource _local;
  final CatalogRepository _catalog;
  final CartRemoteDataSource? remote;
  final DateTime Function() _clock;

  @override
  Future<Cart> getCart() async {
    final local = await _local.readCart();
    final distantSource = remote;
    if (distantSource == null) return local;

    try {
      final distant = await distantSource.fetchCart();
      if (distant == null || distant.isEmpty) {
        if (local.isEmpty) return local;
        return _push(local);
      }
      if (local.isEmpty || distant.updatedAt.isAfter(local.updatedAt)) {
        final synchronized = distant.copyWith(
          syncStatus: CartSyncStatus.synced,
        );
        await _local.writeCart(synchronized);
        return synchronized;
      }
      if (local.updatedAt.isAfter(distant.updatedAt)) {
        return _push(local);
      }
      final synchronized = distant.copyWith(syncStatus: CartSyncStatus.synced);
      await _local.writeCart(synchronized);
      return synchronized;
    } on Object {
      if (local.isEmpty) return local;
      final pending = local.copyWith(syncStatus: CartSyncStatus.pending);
      await _local.writeCart(pending);
      return pending;
    }
  }

  @override
  Future<Cart> addItem({
    required Product product,
    required Shop shop,
    required ProductVariant variant,
    int quantity = 1,
    bool replaceDifferentShop = false,
  }) async {
    if (!variant.isAvailable) {
      throw const CartQuantityFailure('Cette variante est indisponible.');
    }
    if (quantity < 1 || quantity > variant.stockAvailable) {
      throw CartQuantityFailure(
        'La quantité doit être comprise entre 1 et '
        '${variant.stockAvailable}.',
      );
    }

    var current = await _local.readCart();
    if (!current.isEmpty && current.shopId != product.shopId) {
      if (!replaceDifferentShop) {
        throw CartShopConflict(
          currentShopName: current.shopName ?? 'la boutique actuelle',
          requestedShopName: shop.name,
        );
      }
      current = Cart.empty(now: _clock().toUtc());
    }

    final items = [...current.items];
    final index = items.indexWhere((item) => item.variant.id == variant.id);
    if (index == -1) {
      items.add(
        CartItem(
          product: product,
          variant: variant,
          quantity: quantity,
          priceSeenMinor: variant.priceMinor,
        ),
      );
    } else {
      final nextQuantity = items[index].quantity + quantity;
      if (nextQuantity > variant.stockAvailable) {
        throw CartQuantityFailure(
          'Il ne reste que ${variant.stockAvailable} unité(s).',
        );
      }
      items[index] = items[index].copyWith(
        product: product,
        variant: variant,
        quantity: nextQuantity,
      );
    }

    return _persist(
      Cart(
        id: current.id,
        shopId: product.shopId,
        shopName: shop.name,
        items: items,
        version: current.version + 1,
        updatedAt: _clock().toUtc(),
        syncStatus: remote == null
            ? CartSyncStatus.localOnly
            : CartSyncStatus.pending,
      ),
    );
  }

  @override
  Future<Cart> setQuantity(String variantId, int quantity) async {
    if (quantity <= 0) return removeItem(variantId);
    final current = await _local.readCart();
    final index = current.items.indexWhere(
      (item) => item.variant.id == variantId,
    );
    if (index == -1) return current;
    final item = current.items[index];
    if (quantity > item.variant.stockAvailable) {
      throw CartQuantityFailure(
        'Il ne reste que ${item.variant.stockAvailable} unité(s).',
      );
    }
    final items = [...current.items];
    items[index] = item.copyWith(quantity: quantity);
    return _persist(_next(current, items));
  }

  @override
  Future<Cart> removeItem(String variantId) async {
    final current = await _local.readCart();
    final items = current.items
        .where((item) => item.variant.id != variantId)
        .toList();
    if (items.length == current.items.length) return current;
    if (items.isEmpty) return clear();
    return _persist(_next(current, items));
  }

  @override
  Future<Cart> clear() async {
    final empty = Cart.empty(now: _clock().toUtc());
    await _local.writeCart(empty);
    final distantSource = remote;
    if (distantSource != null) {
      try {
        await distantSource.clearCart();
      } on Object {
        // Le panier vide local reste la décision explicite de l’utilisateur.
      }
    }
    return empty;
  }

  @override
  Future<Cart> synchronize() async {
    final local = await _local.readCart();
    if (local.isEmpty) return local;
    final revalidated = await _revalidateLocally(local);
    return _persist(revalidated);
  }

  Cart _next(Cart current, List<CartItem> items) => current.copyWith(
    items: items,
    version: current.version + 1,
    updatedAt: _clock().toUtc(),
    syncStatus: remote == null
        ? CartSyncStatus.localOnly
        : CartSyncStatus.pending,
    clearConflicts: true,
  );

  Future<Cart> _persist(Cart cart) async {
    await _local.writeCart(cart);
    if (remote == null) return cart;
    return _push(cart);
  }

  Future<Cart> _push(Cart cart) async {
    final distantSource = remote;
    if (distantSource == null) return cart;
    try {
      final synchronized = await distantSource.synchronizeCart(cart);
      final validated = await _compare(cart, synchronized);
      await _local.writeCart(validated);
      return validated;
    } on CartVersionConflict {
      final distant = await distantSource.fetchCart();
      if (distant == null) rethrow;
      final conflict = distant.copyWith(syncStatus: CartSyncStatus.conflict);
      await _local.writeCart(conflict);
      return conflict;
    } on Object {
      final pending = cart.copyWith(syncStatus: CartSyncStatus.pending);
      await _local.writeCart(pending);
      return pending;
    }
  }

  Future<Cart> _revalidateLocally(Cart cart) async {
    final freshItems = <CartItem>[];
    final conflicts = <CartConflict>[];
    for (final item in cart.items) {
      try {
        final product = (await _catalog.getProduct(item.product.id)).data;
        final variants = product.variants.where(
          (variant) => variant.id == item.variant.id,
        );
        if (variants.isEmpty || !variants.first.isActive) {
          conflicts.add(
            CartConflict(
              type: CartConflictType.unavailable,
              variantId: item.variant.id,
              productName: item.product.name,
              message: '${item.product.name} n’est plus disponible.',
            ),
          );
          freshItems.add(item);
          continue;
        }
        final variant = variants.first;
        if (variant.priceMinor != item.variant.priceMinor) {
          conflicts.add(
            CartConflict(
              type: CartConflictType.priceChanged,
              variantId: variant.id,
              productName: product.name,
              message: 'Le prix de ${product.name} a changé.',
              previousPriceMinor: item.variant.priceMinor,
              currentPriceMinor: variant.priceMinor,
            ),
          );
        }
        if (variant.stockAvailable < item.quantity) {
          conflicts.add(
            CartConflict(
              type: CartConflictType.stockReduced,
              variantId: variant.id,
              productName: product.name,
              message: 'Le stock de ${product.name} a diminué.',
              requestedQuantity: item.quantity,
              availableQuantity: variant.stockAvailable,
            ),
          );
        }
        freshItems.add(item.copyWith(product: product, variant: variant));
      } on Object {
        freshItems.add(item);
      }
    }
    return cart.copyWith(
      items: freshItems,
      conflicts: conflicts,
      syncStatus: conflicts.isEmpty ? cart.syncStatus : CartSyncStatus.conflict,
    );
  }

  Future<Cart> _compare(Cart local, Cart remote) async {
    final conflicts = <CartConflict>[];
    for (final localItem in local.items) {
      final matches = remote.items.where(
        (item) => item.variant.id == localItem.variant.id,
      );
      if (matches.isEmpty) {
        conflicts.add(
          CartConflict(
            type: CartConflictType.unavailable,
            variantId: localItem.variant.id,
            productName: localItem.product.name,
            message: '${localItem.product.name} n’est plus disponible.',
          ),
        );
        continue;
      }
      final remoteItem = matches.first;
      if (remoteItem.variant.priceMinor != localItem.variant.priceMinor) {
        conflicts.add(
          CartConflict(
            type: CartConflictType.priceChanged,
            variantId: localItem.variant.id,
            productName: localItem.product.name,
            message: 'Le prix de ${localItem.product.name} a changé.',
            previousPriceMinor: localItem.variant.priceMinor,
            currentPriceMinor: remoteItem.variant.priceMinor,
          ),
        );
      }
      if (remoteItem.variant.stockAvailable < localItem.quantity) {
        conflicts.add(
          CartConflict(
            type: CartConflictType.stockReduced,
            variantId: localItem.variant.id,
            productName: localItem.product.name,
            message: 'Le stock de ${localItem.product.name} a diminué.',
            requestedQuantity: localItem.quantity,
            availableQuantity: remoteItem.variant.stockAvailable,
          ),
        );
      }
    }
    return remote.copyWith(
      conflicts: conflicts,
      syncStatus: conflicts.isEmpty
          ? CartSyncStatus.synced
          : CartSyncStatus.conflict,
    );
  }
}
