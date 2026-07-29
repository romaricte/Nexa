import 'package:equatable/equatable.dart';

import '../../catalog/domain/catalog_models.dart';

enum CartSyncStatus { localOnly, pending, synced, conflict }

enum CartConflictType { priceChanged, stockReduced, unavailable }

class CartConflict extends Equatable {
  const CartConflict({
    required this.type,
    required this.variantId,
    required this.productName,
    required this.message,
    this.previousPriceMinor,
    this.currentPriceMinor,
    this.requestedQuantity,
    this.availableQuantity,
  });

  final CartConflictType type;
  final String variantId;
  final String productName;
  final String message;
  final int? previousPriceMinor;
  final int? currentPriceMinor;
  final int? requestedQuantity;
  final int? availableQuantity;

  @override
  List<Object?> get props => [
    type,
    variantId,
    productName,
    message,
    previousPriceMinor,
    currentPriceMinor,
    requestedQuantity,
    availableQuantity,
  ];
}

class CartItem extends Equatable {
  const CartItem({
    required this.product,
    required this.variant,
    required this.quantity,
    required this.priceSeenMinor,
  });

  final Product product;
  final ProductVariant variant;
  final int quantity;
  final int priceSeenMinor;

  int get lineTotalMinor => variant.priceMinor * quantity;

  CartItem copyWith({
    Product? product,
    ProductVariant? variant,
    int? quantity,
    int? priceSeenMinor,
  }) {
    return CartItem(
      product: product ?? this.product,
      variant: variant ?? this.variant,
      quantity: quantity ?? this.quantity,
      priceSeenMinor: priceSeenMinor ?? this.priceSeenMinor,
    );
  }

  @override
  List<Object?> get props => [product, variant, quantity, priceSeenMinor];
}

class CartTotals extends Equatable {
  const CartTotals({
    required this.subtotalMinor,
    required this.discountMinor,
    required this.serviceFeeMinor,
  });

  final int subtotalMinor;
  final int discountMinor;
  final int serviceFeeMinor;

  int get estimatedTotalMinor =>
      subtotalMinor - discountMinor + serviceFeeMinor;

  @override
  List<Object?> get props => [subtotalMinor, discountMinor, serviceFeeMinor];
}

class Cart extends Equatable {
  const Cart({
    required this.items,
    required this.version,
    required this.updatedAt,
    required this.syncStatus,
    this.id,
    this.shopId,
    this.shopName,
    this.conflicts = const [],
  });

  factory Cart.empty({DateTime? now}) => Cart(
    items: const [],
    version: 0,
    updatedAt: now ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    syncStatus: CartSyncStatus.localOnly,
  );

  final String? id;
  final String? shopId;
  final String? shopName;
  final List<CartItem> items;
  final int version;
  final DateTime updatedAt;
  final CartSyncStatus syncStatus;
  final List<CartConflict> conflicts;

  bool get isEmpty => items.isEmpty;
  int get itemCount => items.fold(0, (total, item) => total + item.quantity);

  CartTotals get totals {
    final subtotal = items.fold(
      0,
      (total, item) => total + item.lineTotalMinor,
    );
    final serviceFee = subtotal == 0 ? 0 : ((subtotal * 5 + 99) ~/ 100);
    return CartTotals(
      subtotalMinor: subtotal,
      discountMinor: 0,
      serviceFeeMinor: serviceFee,
    );
  }

  Cart copyWith({
    String? id,
    String? shopId,
    String? shopName,
    List<CartItem>? items,
    int? version,
    DateTime? updatedAt,
    CartSyncStatus? syncStatus,
    List<CartConflict>? conflicts,
    bool clearIdentity = false,
    bool clearConflicts = false,
  }) {
    return Cart(
      id: clearIdentity ? null : id ?? this.id,
      shopId: clearIdentity ? null : shopId ?? this.shopId,
      shopName: clearIdentity ? null : shopName ?? this.shopName,
      items: items ?? this.items,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      conflicts: clearConflicts ? const [] : conflicts ?? this.conflicts,
    );
  }

  @override
  List<Object?> get props => [
    id,
    shopId,
    shopName,
    items,
    version,
    updatedAt,
    syncStatus,
    conflicts,
  ];
}

class CartShopConflict implements Exception {
  const CartShopConflict({
    required this.currentShopName,
    required this.requestedShopName,
  });

  final String currentShopName;
  final String requestedShopName;

  @override
  String toString() =>
      'Le panier contient déjà des produits de $currentShopName.';
}

class CartQuantityFailure implements Exception {
  const CartQuantityFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class CartVersionConflict implements Exception {
  const CartVersionConflict(this.currentVersion);

  final int currentVersion;

  @override
  String toString() => 'Le panier distant est à la version $currentVersion.';
}
