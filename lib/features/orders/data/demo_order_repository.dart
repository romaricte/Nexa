import '../../cart/domain/cart_models.dart';
import '../../profile/domain/user_profile.dart';
import '../domain/order_models.dart';
import '../domain/order_repository.dart';
import 'order_local_store.dart';

class DemoOrderRepository implements OrderRepository {
  DemoOrderRepository(this._local, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final OrderLocalStore _local;
  final DateTime Function() _clock;
  var _sequence = 0;

  @override
  Future<CheckoutQuote> createQuote({
    required Cart cart,
    required String userId,
    required FulfillmentType fulfillmentType,
    UserAddress? address,
  }) async {
    if (cart.isEmpty) {
      throw const CheckoutFailure('Le panier est vide.');
    }
    if (fulfillmentType == FulfillmentType.delivery && address == null) {
      throw const CheckoutFailure('Choisissez une adresse pour la livraison.');
    }
    final now = _clock().toUtc();
    final cartTotals = cart.totals;
    return CheckoutQuote(
      id: _newToken('quote'),
      cart: cart,
      fulfillmentType: fulfillmentType,
      address: address,
      totals: CheckoutTotals(
        subtotalMinor: cartTotals.subtotalMinor,
        discountMinor: cartTotals.discountMinor,
        serviceFeeMinor: cartTotals.serviceFeeMinor,
        deliveryFeeMinor: fulfillmentType == FulfillmentType.delivery
            ? 1500
            : 0,
      ),
      expiresAt: now.add(const Duration(minutes: 5)),
      conflicts: cart.conflicts,
    );
  }

  @override
  Future<Order> createOrder({
    required CheckoutQuote quote,
    required String userId,
    required String idempotencyKey,
  }) async {
    final orders = await _local.readOrders();
    final replay = orders.where(
      (order) =>
          order.userId == userId && order.idempotencyKey == idempotencyKey,
    );
    if (replay.isNotEmpty) return replay.first;

    final now = _clock().toUtc();
    if (!quote.expiresAt.isAfter(now)) {
      throw const CheckoutFailure(
        'Le devis a expiré. Demandez une nouvelle estimation.',
      );
    }
    if (quote.conflicts.isNotEmpty) {
      throw const CheckoutFailure(
        'Le panier contient des changements à confirmer.',
      );
    }

    for (final item in quote.cart.items) {
      final alreadyReserved = orders
          .where(
            (order) =>
                order.reservationExpiresAt.isAfter(now) &&
                order.status == OrderStatus.awaitingPayment,
          )
          .expand((order) => order.lines)
          .where((line) => line.variantId == item.variant.id)
          .fold(0, (total, line) => total + line.quantity);
      final available = item.variant.stockAvailable - alreadyReserved;
      if (item.quantity > available) {
        throw CheckoutFailure(
          'Stock insuffisant pour ${item.product.name} : '
          '$available disponible(s).',
        );
      }
    }

    final id = _newToken('order');
    final event = OrderStatusEvent(
      id: _newToken('event'),
      fromStatus: OrderStatus.draft,
      toStatus: OrderStatus.awaitingPayment,
      actorLabel: 'Client',
      createdAt: now,
    );
    final order = Order(
      id: id,
      publicNumber: _publicNumber(now, _sequence),
      userId: userId,
      shopId: quote.cart.shopId!,
      shopName: quote.cart.shopName ?? 'Boutique',
      status: OrderStatus.awaitingPayment,
      fulfillmentType: quote.fulfillmentType,
      addressLabel: quote.address?.label,
      formattedAddress: quote.address?.formattedAddress,
      lines: [
        for (final item in quote.cart.items)
          OrderLine(
            variantId: item.variant.id,
            productName: item.product.name,
            variantName: item.variant.name,
            sku: item.variant.sku,
            quantity: item.quantity,
            unitPriceMinor: item.variant.priceMinor,
          ),
      ],
      totals: quote.totals,
      events: [event],
      version: 1,
      createdAt: now,
      updatedAt: now,
      reservationExpiresAt: now.add(const Duration(minutes: 15)),
      idempotencyKey: idempotencyKey,
    );
    await _local.writeOrders([order, ...orders]);
    return order;
  }

  @override
  Future<Order> getOrder(String orderId) async {
    return (await _local.readOrders()).firstWhere(
      (order) => order.id == orderId,
    );
  }

  @override
  Future<List<Order>> getOrders(String userId) async {
    final orders =
        (await _local.readOrders())
            .where((order) => order.userId == userId)
            .toList()
          ..sort((left, right) => right.createdAt.compareTo(left.createdAt));
    return orders;
  }

  @override
  Future<Order> transitionOrder({
    required String orderId,
    required OrderStatus target,
    required int expectedVersion,
    required String actorLabel,
    String? reason,
  }) async {
    final orders = await _local.readOrders();
    final index = orders.indexWhere((order) => order.id == orderId);
    if (index == -1) {
      throw StateError('Commande introuvable.');
    }
    final current = orders[index];
    if (current.version != expectedVersion) {
      throw OrderVersionConflict(current.version);
    }
    if (!current.status.canTransitionTo(target)) {
      throw InvalidOrderTransition(current.status, target);
    }
    final now = _clock().toUtc();
    final event = OrderStatusEvent(
      id: _newToken('event'),
      fromStatus: current.status,
      toStatus: target,
      actorLabel: actorLabel,
      createdAt: now,
      reason: reason,
    );
    final updated = current.copyWith(
      status: target,
      events: [...current.events, event],
      version: current.version + 1,
      updatedAt: now,
    );
    orders[index] = updated;
    await _local.writeOrders(orders);
    return updated;
  }

  String _newToken(String prefix) {
    _sequence++;
    return 'demo-$prefix-${_clock().toUtc().microsecondsSinceEpoch}-$_sequence';
  }

  String _publicNumber(DateTime now, int sequence) {
    final value = (now.microsecondsSinceEpoch + sequence)
        .toRadixString(36)
        .toUpperCase();
    final suffix = value.length <= 6
        ? value.padLeft(6, '0')
        : value.substring(value.length - 6);
    return 'NX-$suffix';
  }
}
