import 'package:supabase_flutter/supabase_flutter.dart';

import '../../cart/domain/cart_models.dart';
import '../../profile/domain/user_profile.dart';
import '../domain/order_models.dart';
import '../domain/order_repository.dart';

class SupabaseOrderRepository implements OrderRepository {
  const SupabaseOrderRepository(this._client);

  final SupabaseClient _client;

  static const _orderColumns =
      'id,public_number,user_id,shop_id,status,fulfillment_type,'
      'address_snapshot,subtotal_minor,discount_minor,service_fee_minor,'
      'delivery_fee_minor,total_minor,version,created_at,updated_at,'
      'reservation_expires_at,idempotency_key,shops(name),'
      'order_items(variant_id,product_name,variant_name,sku,quantity,'
      'unit_price_minor),order_status_events(id,from_status,to_status,'
      'actor_label,reason,created_at),payments(id,status,amount_minor,'
      'idempotency_key,failure_reason,created_at,updated_at)';

  @override
  Future<CheckoutQuote> createQuote({
    required Cart cart,
    required String userId,
    required FulfillmentType fulfillmentType,
    UserAddress? address,
  }) async {
    final data = await _client.rpc<Map<String, dynamic>>(
      'quote_checkout',
      params: {
        'p_cart_version': cart.version,
        'p_fulfillment_type': _fulfillmentToJson(fulfillmentType),
        'p_address_id': address?.id,
      },
    );
    final conflicts = (data['conflicts'] as List<dynamic>? ?? const []).map((
      raw,
    ) {
      final item = Map<String, dynamic>.from(raw as Map);
      return CartConflict(
        type: _conflictType(item['type'] as String),
        variantId: item['variant_id'] as String,
        productName: item['product_name'] as String,
        message: item['message'] as String,
        previousPriceMinor: (item['previous_price_minor'] as num?)?.toInt(),
        currentPriceMinor: (item['current_price_minor'] as num?)?.toInt(),
        requestedQuantity: (item['requested_quantity'] as num?)?.toInt(),
        availableQuantity: (item['available_quantity'] as num?)?.toInt(),
      );
    }).toList();
    return CheckoutQuote(
      id: data['quote_id'] as String,
      cart: cart,
      fulfillmentType: fulfillmentType,
      address: address,
      totals: CheckoutTotals(
        subtotalMinor: (data['subtotal_minor'] as num).toInt(),
        discountMinor: (data['discount_minor'] as num).toInt(),
        serviceFeeMinor: (data['service_fee_minor'] as num).toInt(),
        deliveryFeeMinor: (data['delivery_fee_minor'] as num).toInt(),
      ),
      expiresAt: DateTime.parse(data['expires_at'] as String).toUtc(),
      conflicts: conflicts,
    );
  }

  @override
  Future<Order> createOrder({
    required CheckoutQuote quote,
    required String userId,
    required String idempotencyKey,
  }) async {
    final data = await _client.rpc<Map<String, dynamic>>(
      'create_order_from_cart',
      params: {
        'p_quote_id': quote.id,
        'p_cart_version': quote.cart.version,
        'p_fulfillment_type': _fulfillmentToJson(quote.fulfillmentType),
        'p_address_id': quote.address?.id,
        'p_idempotency_key': idempotencyKey,
      },
    );
    return getOrder(data['id'] as String);
  }

  @override
  Future<Order> getOrder(String orderId) async {
    final row = await _client
        .from('orders')
        .select(_orderColumns)
        .eq('id', orderId)
        .single();
    return _mapOrder(row);
  }

  @override
  Future<List<Order>> getOrders(String userId) async {
    final rows = await _client
        .from('orders')
        .select(_orderColumns)
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return rows.map(_mapOrder).toList();
  }

  @override
  Future<Order> simulatePayment({
    required String orderId,
    required PaymentScenario scenario,
    required String idempotencyKey,
  }) async {
    await _client.rpc<void>(
      'simulate_payment',
      params: {
        'p_order_id': orderId,
        'p_scenario': scenario.name,
        'p_idempotency_key': idempotencyKey,
      },
    );
    return getOrder(orderId);
  }

  @override
  Future<List<Order>> getMerchantOrders(String shopId) async {
    final rows = await _client
        .from('orders')
        .select(_orderColumns)
        .eq('shop_id', shopId)
        .order('created_at', ascending: false);
    return rows.map(_mapOrder).toList();
  }

  @override
  Future<List<String>> getManagedShopIds() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const [];
    final rows = await _client
        .from('shop_members')
        .select('shop_id')
        .eq('user_id', userId);
    return rows.map((row) => row['shop_id'] as String).toList();
  }

  @override
  Stream<List<Order>> watchMerchantOrders(String shopId) async* {
    yield await getMerchantOrders(shopId);
    await for (final _
        in _client
            .from('orders')
            .stream(primaryKey: ['id'])
            .eq('shop_id', shopId)) {
      yield await getMerchantOrders(shopId);
    }
  }

  @override
  Future<List<Order>> getReadyDeliveryOrders() async {
    final rows = await _client
        .from('orders')
        .select(_orderColumns)
        .eq('fulfillment_type', 'delivery')
        .eq('status', 'ready_for_pickup')
        .order('created_at');
    return rows.map(_mapOrder).toList();
  }

  @override
  Future<List<StockItem>> getStock(String shopId) async {
    final rows = await _client
        .from('product_variants')
        .select(
          'id,name,sku,stock_available,products!inner(name,shop_id),'
          'stock_reservations(quantity,status)',
        )
        .eq('products.shop_id', shopId)
        .eq('stock_reservations.status', 'active');
    return rows.map((row) {
      final product = row['products'] as Map<String, dynamic>;
      final reservations =
          (row['stock_reservations'] as List<dynamic>? ?? const []).fold<int>(
            0,
            (total, raw) =>
                total +
                (Map<String, dynamic>.from(raw as Map)['quantity'] as num)
                    .toInt(),
          );
      final available = (row['stock_available'] as num).toInt();
      return StockItem(
        variantId: row['id'] as String,
        productName: product['name'] as String,
        variantName: row['name'] as String,
        sku: row['sku'] as String,
        stockOnHand: available + reservations,
        stockReserved: reservations,
      );
    }).toList();
  }

  @override
  Future<StockItem> adjustStock({
    required String shopId,
    required String variantId,
    required int stockOnHand,
  }) async {
    await _client.rpc<void>(
      'adjust_stock',
      params: {
        'p_shop_id': shopId,
        'p_variant_id': variantId,
        'p_stock_on_hand': stockOnHand,
      },
    );
    return (await getStock(
      shopId,
    )).firstWhere((item) => item.variantId == variantId);
  }

  @override
  Future<Order> transitionOrder({
    required String orderId,
    required OrderStatus target,
    required int expectedVersion,
    required String actorLabel,
    String? reason,
  }) async {
    await _client.rpc<void>(
      'transition_order',
      params: {
        'p_order_id': orderId,
        'p_target_status': _statusToJson(target),
        'p_expected_version': expectedVersion,
        'p_reason': reason,
      },
    );
    return getOrder(orderId);
  }

  Order _mapOrder(Map<String, dynamic> row) {
    final address = row['address_snapshot'] as Map<String, dynamic>?;
    final shop = row['shops'] as Map<String, dynamic>?;
    final events =
        (row['order_status_events'] as List<dynamic>? ?? const []).map((raw) {
            final event = Map<String, dynamic>.from(raw as Map);
            final from = event['from_status'] as String?;
            return OrderStatusEvent(
              id: event['id'] as String,
              fromStatus: from == null ? null : _statusFromJson(from),
              toStatus: _statusFromJson(event['to_status'] as String),
              actorLabel: event['actor_label'] as String? ?? 'Système',
              reason: event['reason'] as String?,
              createdAt: DateTime.parse(event['created_at'] as String).toUtc(),
            );
          }).toList()
          ..sort((left, right) => left.createdAt.compareTo(right.createdAt));
    final payments = row['payments'] as List<dynamic>? ?? const [];
    final payment = payments.isEmpty
        ? null
        : Map<String, dynamic>.from(payments.first as Map);
    return Order(
      id: row['id'] as String,
      publicNumber: row['public_number'] as String,
      userId: row['user_id'] as String,
      shopId: row['shop_id'] as String,
      shopName: shop?['name'] as String? ?? 'Boutique',
      status: _statusFromJson(row['status'] as String),
      fulfillmentType: _fulfillmentFromJson(row['fulfillment_type'] as String),
      addressLabel: address?['label'] as String?,
      formattedAddress: address?['formatted_address'] as String?,
      lines: (row['order_items'] as List<dynamic>? ?? const []).map((raw) {
        final line = Map<String, dynamic>.from(raw as Map);
        return OrderLine(
          variantId: line['variant_id'] as String,
          productName: line['product_name'] as String,
          variantName: line['variant_name'] as String,
          sku: line['sku'] as String,
          quantity: (line['quantity'] as num).toInt(),
          unitPriceMinor: (line['unit_price_minor'] as num).toInt(),
        );
      }).toList(),
      totals: CheckoutTotals(
        subtotalMinor: (row['subtotal_minor'] as num).toInt(),
        discountMinor: (row['discount_minor'] as num).toInt(),
        serviceFeeMinor: (row['service_fee_minor'] as num).toInt(),
        deliveryFeeMinor: (row['delivery_fee_minor'] as num).toInt(),
      ),
      events: events,
      version: (row['version'] as num).toInt(),
      createdAt: DateTime.parse(row['created_at'] as String).toUtc(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toUtc(),
      reservationExpiresAt: DateTime.parse(
        row['reservation_expires_at'] as String,
      ).toUtc(),
      idempotencyKey: row['idempotency_key'] as String,
      payment: payment == null
          ? null
          : PaymentAttempt(
              id: payment['id'] as String,
              status: _paymentStatusFromJson(payment['status'] as String),
              amountMinor: (payment['amount_minor'] as num).toInt(),
              idempotencyKey: payment['idempotency_key'] as String,
              createdAt: DateTime.parse(
                payment['created_at'] as String,
              ).toUtc(),
              updatedAt: DateTime.parse(
                payment['updated_at'] as String,
              ).toUtc(),
              failureReason: payment['failure_reason'] as String?,
            ),
    );
  }

  CartConflictType _conflictType(String value) => switch (value) {
    'price_changed' => CartConflictType.priceChanged,
    'stock_reduced' => CartConflictType.stockReduced,
    _ => CartConflictType.unavailable,
  };

  String _fulfillmentToJson(FulfillmentType type) => switch (type) {
    FulfillmentType.pickup => 'pickup',
    FulfillmentType.delivery => 'delivery',
  };

  FulfillmentType _fulfillmentFromJson(String value) =>
      value == 'delivery' ? FulfillmentType.delivery : FulfillmentType.pickup;

  String _statusToJson(OrderStatus status) => switch (status) {
    OrderStatus.awaitingPayment => 'awaiting_payment',
    OrderStatus.readyForPickup => 'ready_for_pickup',
    OrderStatus.pickedUp => 'picked_up',
    OrderStatus.paymentFailed => 'payment_failed',
    _ => status.name,
  };

  OrderStatus _statusFromJson(String value) => switch (value) {
    'awaiting_payment' => OrderStatus.awaitingPayment,
    'ready_for_pickup' => OrderStatus.readyForPickup,
    'picked_up' => OrderStatus.pickedUp,
    'payment_failed' => OrderStatus.paymentFailed,
    _ => OrderStatus.values.byName(value),
  };

  PaymentStatus _paymentStatusFromJson(String value) => switch (value) {
    'succeeded' || 'captured' => PaymentStatus.captured,
    'refused' => PaymentStatus.refused,
    'expired' => PaymentStatus.expired,
    _ => PaymentStatus.pending,
  };
}
