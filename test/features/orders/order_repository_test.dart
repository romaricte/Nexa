import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/features/cart/domain/cart_models.dart';
import 'package:nexa/features/catalog/data/catalog_database.dart';
import 'package:nexa/features/catalog/data/demo_catalog_data_source.dart';
import 'package:nexa/features/orders/data/demo_order_repository.dart';
import 'package:nexa/features/orders/data/order_local_store.dart';
import 'package:nexa/features/orders/domain/order_models.dart';

void main() {
  late CatalogDatabase database;
  late DemoOrderRepository repository;
  var now = DateTime.utc(2026, 7, 29, 10);

  setUp(() {
    database = CatalogDatabase.forTesting(NativeDatabase.memory());
    repository = DemoOrderRepository(
      OrderLocalStore(database),
      clock: () => now,
    );
  });

  tearDown(() => database.close());

  test('une clé rejouée retourne exactement la même commande', () async {
    final quote = await repository.createQuote(
      cart: _cart(quantity: 2),
      userId: 'user-1',
      fulfillmentType: FulfillmentType.pickup,
    );

    final first = await repository.createOrder(
      quote: quote,
      userId: 'user-1',
      idempotencyKey: 'stable-key',
    );
    final replay = await repository.createOrder(
      quote: quote,
      userId: 'user-1',
      idempotencyKey: 'stable-key',
    );

    expect(replay, first);
    expect(await repository.getOrders('user-1'), hasLength(1));
    expect(first.status, OrderStatus.awaitingPayment);
    expect(first.events.single.fromStatus, OrderStatus.draft);
  });

  test('la réservation empêche le surstock puis expire', () async {
    final fullStockCart = _cart(quantity: 34);
    final firstQuote = await repository.createQuote(
      cart: fullStockCart,
      userId: 'user-1',
      fulfillmentType: FulfillmentType.pickup,
    );
    await repository.createOrder(
      quote: firstQuote,
      userId: 'user-1',
      idempotencyKey: 'first',
    );

    final secondQuote = await repository.createQuote(
      cart: _cart(),
      userId: 'user-1',
      fulfillmentType: FulfillmentType.pickup,
    );
    await expectLater(
      repository.createOrder(
        quote: secondQuote,
        userId: 'user-1',
        idempotencyKey: 'second',
      ),
      throwsA(isA<CheckoutFailure>()),
    );

    now = now.add(const Duration(minutes: 16));
    final renewedQuote = await repository.createQuote(
      cart: _cart(),
      userId: 'user-1',
      fulfillmentType: FulfillmentType.pickup,
    );
    final order = await repository.createOrder(
      quote: renewedQuote,
      userId: 'user-1',
      idempotencyKey: 'second',
    );
    expect(order.reservationExpiresAt, now.add(const Duration(minutes: 15)));
  });

  test('la machine à états refuse transition et version invalides', () async {
    final quote = await repository.createQuote(
      cart: _cart(),
      userId: 'user-1',
      fulfillmentType: FulfillmentType.pickup,
    );
    final order = await repository.createOrder(
      quote: quote,
      userId: 'user-1',
      idempotencyKey: 'transition',
    );

    await expectLater(
      repository.transitionOrder(
        orderId: order.id,
        target: OrderStatus.delivered,
        expectedVersion: order.version,
        actorLabel: 'Client',
      ),
      throwsA(isA<InvalidOrderTransition>()),
    );
    await expectLater(
      repository.transitionOrder(
        orderId: order.id,
        target: OrderStatus.cancelled,
        expectedVersion: 99,
        actorLabel: 'Client',
      ),
      throwsA(isA<OrderVersionConflict>()),
    );

    final cancelled = await repository.transitionOrder(
      orderId: order.id,
      target: OrderStatus.cancelled,
      expectedVersion: order.version,
      actorLabel: 'Client',
    );
    expect(cancelled.status, OrderStatus.cancelled);
    expect(cancelled.version, order.version + 1);
    expect(cancelled.events, hasLength(2));
  });

  test('le paiement simulé couvre succès, refus et expiration', () async {
    Future<Order> create(String key) async {
      final quote = await repository.createQuote(
        cart: _cart(),
        userId: 'user-1',
        fulfillmentType: FulfillmentType.pickup,
      );
      return repository.createOrder(
        quote: quote,
        userId: 'user-1',
        idempotencyKey: key,
      );
    }

    final successful = await create('payment-success');
    final paid = await repository.simulatePayment(
      orderId: successful.id,
      scenario: PaymentScenario.success,
      idempotencyKey: 'attempt-success',
    );
    expect(paid.status, OrderStatus.confirmed);
    expect(paid.payment?.status, PaymentStatus.captured);

    final replay = await repository.simulatePayment(
      orderId: successful.id,
      scenario: PaymentScenario.refused,
      idempotencyKey: 'attempt-success',
    );
    expect(replay, paid);

    final refused = await create('payment-refused');
    final failed = await repository.simulatePayment(
      orderId: refused.id,
      scenario: PaymentScenario.refused,
      idempotencyKey: 'attempt-refused',
    );
    expect(failed.status, OrderStatus.paymentFailed);
    expect(failed.payment?.status, PaymentStatus.refused);

    final expired = await create('payment-expired');
    final timedOut = await repository.simulatePayment(
      orderId: expired.id,
      scenario: PaymentScenario.expired,
      idempotencyKey: 'attempt-expired',
    );
    expect(timedOut.status, OrderStatus.paymentFailed);
    expect(timedOut.payment?.status, PaymentStatus.expired);
  });

  test('le commerçant traite la file et protège le stock réservé', () async {
    final quote = await repository.createQuote(
      cart: _cart(quantity: 2),
      userId: 'user-1',
      fulfillmentType: FulfillmentType.pickup,
    );
    var order = await repository.createOrder(
      quote: quote,
      userId: 'user-1',
      idempotencyKey: 'merchant-flow',
    );
    order = await repository.simulatePayment(
      orderId: order.id,
      scenario: PaymentScenario.success,
      idempotencyKey: 'merchant-payment',
    );

    final queue = await repository.getMerchantOrders(order.shopId);
    expect(queue.single.status, OrderStatus.confirmed);

    order = await repository.transitionOrder(
      orderId: order.id,
      target: OrderStatus.accepted,
      expectedVersion: order.version,
      actorLabel: 'Boutique',
    );
    order = await repository.transitionOrder(
      orderId: order.id,
      target: OrderStatus.preparing,
      expectedVersion: order.version,
      actorLabel: 'Boutique',
    );
    order = await repository.transitionOrder(
      orderId: order.id,
      target: OrderStatus.readyForPickup,
      expectedVersion: order.version,
      actorLabel: 'Boutique',
    );
    expect(order.status, OrderStatus.readyForPickup);

    final stock = await repository.getStock(order.shopId);
    final item = stock.firstWhere(
      (item) => item.variantId == order.lines.first.variantId,
    );
    expect(item.stockOnHand, 32);
    expect(item.stockAvailable, 32);
    await expectLater(
      repository.adjustStock(
        shopId: order.shopId,
        variantId: item.variantId,
        stockOnHand: -1,
      ),
      throwsA(isA<CheckoutFailure>()),
    );
  });
}

Cart _cart({int quantity = 1}) {
  final product = DemoCatalogDataSource.products.first;
  final variant = product.variants.first;
  return Cart(
    shopId: product.shopId,
    shopName: DemoCatalogDataSource.shops.first.name,
    items: [
      CartItem(
        product: product,
        variant: variant,
        quantity: quantity,
        priceSeenMinor: variant.priceMinor,
      ),
    ],
    version: 1,
    updatedAt: DateTime.utc(2026, 7, 29, 10),
    syncStatus: CartSyncStatus.localOnly,
  );
}
