import 'package:equatable/equatable.dart';

import '../../cart/domain/cart_models.dart';
import '../../profile/domain/user_profile.dart';

enum FulfillmentType { pickup, delivery }

enum PaymentScenario { success, refused, expired }

extension PaymentScenarioLabel on PaymentScenario {
  String get label => switch (this) {
    PaymentScenario.success => 'Succès',
    PaymentScenario.refused => 'Refus',
    PaymentScenario.expired => 'Expiration',
  };
}

enum PaymentStatus { pending, captured, refused, expired }

extension PaymentStatusLabel on PaymentStatus {
  String get label => switch (this) {
    PaymentStatus.pending => 'En attente',
    PaymentStatus.captured => 'Payé',
    PaymentStatus.refused => 'Refusé',
    PaymentStatus.expired => 'Expiré',
  };
}

enum OrderStatus {
  draft,
  awaitingPayment,
  confirmed,
  accepted,
  preparing,
  readyForPickup,
  pickedUp,
  delivering,
  delivered,
  cancelled,
  rejected,
  paymentFailed,
  refunded,
}

extension OrderStatusRules on OrderStatus {
  Set<OrderStatus> get allowedTransitions => switch (this) {
    OrderStatus.draft => {OrderStatus.awaitingPayment, OrderStatus.cancelled},
    OrderStatus.awaitingPayment => {
      OrderStatus.confirmed,
      OrderStatus.paymentFailed,
      OrderStatus.cancelled,
    },
    OrderStatus.confirmed => {
      OrderStatus.accepted,
      OrderStatus.rejected,
      OrderStatus.cancelled,
    },
    OrderStatus.accepted => {OrderStatus.preparing, OrderStatus.cancelled},
    OrderStatus.preparing => {
      OrderStatus.readyForPickup,
      OrderStatus.cancelled,
    },
    OrderStatus.readyForPickup => {OrderStatus.pickedUp},
    OrderStatus.pickedUp => {OrderStatus.delivering},
    OrderStatus.delivering => {OrderStatus.delivered},
    OrderStatus.delivered || OrderStatus.cancelled => {OrderStatus.refunded},
    OrderStatus.rejected ||
    OrderStatus.paymentFailed ||
    OrderStatus.refunded => const {},
  };

  bool canTransitionTo(OrderStatus target) =>
      allowedTransitions.contains(target);

  String get label => switch (this) {
    OrderStatus.draft => 'Brouillon',
    OrderStatus.awaitingPayment => 'En attente de paiement',
    OrderStatus.confirmed => 'Confirmée',
    OrderStatus.accepted => 'Acceptée',
    OrderStatus.preparing => 'En préparation',
    OrderStatus.readyForPickup => 'Prête',
    OrderStatus.pickedUp => 'Récupérée',
    OrderStatus.delivering => 'En livraison',
    OrderStatus.delivered => 'Livrée',
    OrderStatus.cancelled => 'Annulée',
    OrderStatus.rejected => 'Refusée',
    OrderStatus.paymentFailed => 'Paiement échoué',
    OrderStatus.refunded => 'Remboursée',
  };
}

class CheckoutTotals extends Equatable {
  const CheckoutTotals({
    required this.subtotalMinor,
    required this.discountMinor,
    required this.serviceFeeMinor,
    required this.deliveryFeeMinor,
  });

  final int subtotalMinor;
  final int discountMinor;
  final int serviceFeeMinor;
  final int deliveryFeeMinor;

  int get totalMinor =>
      subtotalMinor - discountMinor + serviceFeeMinor + deliveryFeeMinor;

  @override
  List<Object?> get props => [
    subtotalMinor,
    discountMinor,
    serviceFeeMinor,
    deliveryFeeMinor,
  ];
}

class CheckoutQuote extends Equatable {
  const CheckoutQuote({
    required this.id,
    required this.cart,
    required this.fulfillmentType,
    required this.totals,
    required this.expiresAt,
    this.address,
    this.conflicts = const [],
  });

  final String id;
  final Cart cart;
  final FulfillmentType fulfillmentType;
  final UserAddress? address;
  final CheckoutTotals totals;
  final DateTime expiresAt;
  final List<CartConflict> conflicts;

  bool get canSubmit =>
      cart.isEmpty == false &&
      conflicts.isEmpty &&
      cart.syncStatus != CartSyncStatus.conflict &&
      expiresAt.isAfter(DateTime.now().toUtc()) &&
      (fulfillmentType == FulfillmentType.pickup || address != null);

  @override
  List<Object?> get props => [
    id,
    cart,
    fulfillmentType,
    address,
    totals,
    expiresAt,
    conflicts,
  ];
}

class OrderLine extends Equatable {
  const OrderLine({
    required this.variantId,
    required this.productName,
    required this.variantName,
    required this.sku,
    required this.quantity,
    required this.unitPriceMinor,
  });

  final String variantId;
  final String productName;
  final String variantName;
  final String sku;
  final int quantity;
  final int unitPriceMinor;

  int get lineTotalMinor => unitPriceMinor * quantity;

  @override
  List<Object?> get props => [
    variantId,
    productName,
    variantName,
    sku,
    quantity,
    unitPriceMinor,
  ];
}

class OrderStatusEvent extends Equatable {
  const OrderStatusEvent({
    required this.id,
    required this.toStatus,
    required this.actorLabel,
    required this.createdAt,
    this.fromStatus,
    this.reason,
  });

  final String id;
  final OrderStatus? fromStatus;
  final OrderStatus toStatus;
  final String actorLabel;
  final DateTime createdAt;
  final String? reason;

  @override
  List<Object?> get props => [
    id,
    fromStatus,
    toStatus,
    actorLabel,
    createdAt,
    reason,
  ];
}

class PaymentAttempt extends Equatable {
  const PaymentAttempt({
    required this.id,
    required this.status,
    required this.amountMinor,
    required this.idempotencyKey,
    required this.createdAt,
    required this.updatedAt,
    this.failureReason,
  });

  final String id;
  final PaymentStatus status;
  final int amountMinor;
  final String idempotencyKey;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? failureReason;

  @override
  List<Object?> get props => [
    id,
    status,
    amountMinor,
    idempotencyKey,
    createdAt,
    updatedAt,
    failureReason,
  ];
}

class Order extends Equatable {
  const Order({
    required this.id,
    required this.publicNumber,
    required this.userId,
    required this.shopId,
    required this.shopName,
    required this.status,
    required this.fulfillmentType,
    required this.lines,
    required this.totals,
    required this.events,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
    required this.reservationExpiresAt,
    required this.idempotencyKey,
    this.addressLabel,
    this.formattedAddress,
    this.payment,
  });

  final String id;
  final String publicNumber;
  final String userId;
  final String shopId;
  final String shopName;
  final OrderStatus status;
  final FulfillmentType fulfillmentType;
  final String? addressLabel;
  final String? formattedAddress;
  final List<OrderLine> lines;
  final CheckoutTotals totals;
  final List<OrderStatusEvent> events;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime reservationExpiresAt;
  final String idempotencyKey;
  final PaymentAttempt? payment;

  int get itemCount => lines.fold(0, (total, line) => total + line.quantity);

  bool get hasActiveReservation =>
      status == OrderStatus.awaitingPayment &&
      reservationExpiresAt.isAfter(DateTime.now().toUtc());

  Order copyWith({
    OrderStatus? status,
    List<OrderStatusEvent>? events,
    int? version,
    DateTime? updatedAt,
    PaymentAttempt? payment,
  }) {
    return Order(
      id: id,
      publicNumber: publicNumber,
      userId: userId,
      shopId: shopId,
      shopName: shopName,
      status: status ?? this.status,
      fulfillmentType: fulfillmentType,
      addressLabel: addressLabel,
      formattedAddress: formattedAddress,
      lines: lines,
      totals: totals,
      events: events ?? this.events,
      version: version ?? this.version,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      reservationExpiresAt: reservationExpiresAt,
      idempotencyKey: idempotencyKey,
      payment: payment ?? this.payment,
    );
  }

  @override
  List<Object?> get props => [
    id,
    publicNumber,
    userId,
    shopId,
    shopName,
    status,
    fulfillmentType,
    addressLabel,
    formattedAddress,
    lines,
    totals,
    events,
    version,
    createdAt,
    updatedAt,
    reservationExpiresAt,
    idempotencyKey,
    payment,
  ];
}

class StockItem extends Equatable {
  const StockItem({
    required this.variantId,
    required this.productName,
    required this.variantName,
    required this.sku,
    required this.stockOnHand,
    required this.stockReserved,
  });

  final String variantId;
  final String productName;
  final String variantName;
  final String sku;
  final int stockOnHand;
  final int stockReserved;

  int get stockAvailable => stockOnHand - stockReserved;

  StockItem copyWith({int? stockOnHand, int? stockReserved}) => StockItem(
    variantId: variantId,
    productName: productName,
    variantName: variantName,
    sku: sku,
    stockOnHand: stockOnHand ?? this.stockOnHand,
    stockReserved: stockReserved ?? this.stockReserved,
  );

  @override
  List<Object?> get props => [
    variantId,
    productName,
    variantName,
    sku,
    stockOnHand,
    stockReserved,
  ];
}

class InvalidOrderTransition implements Exception {
  const InvalidOrderTransition(this.from, this.to);

  final OrderStatus from;
  final OrderStatus to;

  @override
  String toString() => 'Transition interdite : ${from.name} → ${to.name}.';
}

class OrderVersionConflict implements Exception {
  const OrderVersionConflict(this.currentVersion);

  final int currentVersion;

  @override
  String toString() =>
      'La commande a changé (version $currentVersion). Rechargez-la.';
}

class CheckoutFailure implements Exception {
  const CheckoutFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class PaymentFailure implements Exception {
  const PaymentFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
