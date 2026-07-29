import 'dart:convert';

import '../../catalog/data/catalog_database.dart';
import '../domain/order_models.dart';

class OrderLocalStore {
  const OrderLocalStore(this._database);

  final CatalogDatabase _database;

  static const _ordersKey = 'orders:local:v1';

  Future<List<Order>> readOrders() async {
    final entry = await _database.readEntry(_ordersKey);
    if (entry == null) return const [];
    try {
      return (jsonDecode(entry.payload) as List<dynamic>)
          .map((item) => _orderFromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } on Object {
      return const [];
    }
  }

  Future<void> writeOrders(List<Order> orders) {
    final now = DateTime.now().toUtc();
    return _database.writeEntry(
      cacheKey: _ordersKey,
      payload: jsonEncode(orders.map(_orderToJson).toList()),
      cachedAt: now,
    );
  }

  Map<String, dynamic> _orderToJson(Order order) => {
    'id': order.id,
    'publicNumber': order.publicNumber,
    'userId': order.userId,
    'shopId': order.shopId,
    'shopName': order.shopName,
    'status': order.status.name,
    'fulfillmentType': order.fulfillmentType.name,
    'addressLabel': order.addressLabel,
    'formattedAddress': order.formattedAddress,
    'lines': [
      for (final line in order.lines)
        {
          'variantId': line.variantId,
          'productName': line.productName,
          'variantName': line.variantName,
          'sku': line.sku,
          'quantity': line.quantity,
          'unitPriceMinor': line.unitPriceMinor,
        },
    ],
    'totals': {
      'subtotalMinor': order.totals.subtotalMinor,
      'discountMinor': order.totals.discountMinor,
      'serviceFeeMinor': order.totals.serviceFeeMinor,
      'deliveryFeeMinor': order.totals.deliveryFeeMinor,
    },
    'events': [
      for (final event in order.events)
        {
          'id': event.id,
          'fromStatus': event.fromStatus?.name,
          'toStatus': event.toStatus.name,
          'actorLabel': event.actorLabel,
          'createdAt': event.createdAt.toUtc().toIso8601String(),
          'reason': event.reason,
        },
    ],
    'version': order.version,
    'createdAt': order.createdAt.toUtc().toIso8601String(),
    'updatedAt': order.updatedAt.toUtc().toIso8601String(),
    'reservationExpiresAt': order.reservationExpiresAt
        .toUtc()
        .toIso8601String(),
    'idempotencyKey': order.idempotencyKey,
    'payment': switch (order.payment) {
      final payment? => {
        'id': payment.id,
        'status': payment.status.name,
        'amountMinor': payment.amountMinor,
        'idempotencyKey': payment.idempotencyKey,
        'createdAt': payment.createdAt.toUtc().toIso8601String(),
        'updatedAt': payment.updatedAt.toUtc().toIso8601String(),
        'failureReason': payment.failureReason,
      },
      null => null,
    },
  };

  Order _orderFromJson(Map<String, dynamic> json) {
    final totals = Map<String, dynamic>.from(json['totals'] as Map);
    final payment = json['payment'] == null
        ? null
        : Map<String, dynamic>.from(json['payment'] as Map);
    return Order(
      id: json['id'] as String,
      publicNumber: json['publicNumber'] as String,
      userId: json['userId'] as String,
      shopId: json['shopId'] as String,
      shopName: json['shopName'] as String,
      status: OrderStatus.values.byName(json['status'] as String),
      fulfillmentType: FulfillmentType.values.byName(
        json['fulfillmentType'] as String,
      ),
      addressLabel: json['addressLabel'] as String?,
      formattedAddress: json['formattedAddress'] as String?,
      lines: (json['lines'] as List<dynamic>).map((raw) {
        final line = Map<String, dynamic>.from(raw as Map);
        return OrderLine(
          variantId: line['variantId'] as String,
          productName: line['productName'] as String,
          variantName: line['variantName'] as String,
          sku: line['sku'] as String,
          quantity: line['quantity'] as int,
          unitPriceMinor: line['unitPriceMinor'] as int,
        );
      }).toList(),
      totals: CheckoutTotals(
        subtotalMinor: totals['subtotalMinor'] as int,
        discountMinor: totals['discountMinor'] as int,
        serviceFeeMinor: totals['serviceFeeMinor'] as int,
        deliveryFeeMinor: totals['deliveryFeeMinor'] as int,
      ),
      events: (json['events'] as List<dynamic>).map((raw) {
        final event = Map<String, dynamic>.from(raw as Map);
        final from = event['fromStatus'] as String?;
        return OrderStatusEvent(
          id: event['id'] as String,
          fromStatus: from == null ? null : OrderStatus.values.byName(from),
          toStatus: OrderStatus.values.byName(event['toStatus'] as String),
          actorLabel: event['actorLabel'] as String,
          createdAt: DateTime.parse(event['createdAt'] as String).toUtc(),
          reason: event['reason'] as String?,
        );
      }).toList(),
      version: json['version'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
      reservationExpiresAt: DateTime.parse(
        json['reservationExpiresAt'] as String,
      ).toUtc(),
      idempotencyKey: json['idempotencyKey'] as String,
      payment: payment == null
          ? null
          : PaymentAttempt(
              id: payment['id'] as String,
              status: PaymentStatus.values.byName(payment['status'] as String),
              amountMinor: payment['amountMinor'] as int,
              idempotencyKey: payment['idempotencyKey'] as String,
              createdAt: DateTime.parse(payment['createdAt'] as String).toUtc(),
              updatedAt: DateTime.parse(payment['updatedAt'] as String).toUtc(),
              failureReason: payment['failureReason'] as String?,
            ),
    );
  }
}
