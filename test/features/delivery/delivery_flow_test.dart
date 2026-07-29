import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/features/cart/domain/cart_models.dart';
import 'package:nexa/features/catalog/data/catalog_database.dart';
import 'package:nexa/features/catalog/data/demo_catalog_data_source.dart';
import 'package:nexa/features/delivery/data/demo_delivery_repository.dart';
import 'package:nexa/features/delivery/domain/delivery_models.dart';
import 'package:nexa/features/orders/data/demo_order_repository.dart';
import 'package:nexa/features/orders/data/order_local_store.dart';
import 'package:nexa/features/orders/domain/order_models.dart';
import 'package:nexa/features/profile/domain/user_profile.dart';

void main() {
  late CatalogDatabase database;
  late DemoOrderRepository orders;
  late DemoDeliveryRepository delivery;
  var now = DateTime.utc(2026, 7, 30, 10);

  setUp(() {
    database = CatalogDatabase.forTesting(NativeDatabase.memory());
    orders = DemoOrderRepository(OrderLocalStore(database), clock: () => now);
    delivery = DemoDeliveryRepository(orders, clock: () => now);
  });

  tearDown(() async {
    await delivery.dispose();
    await database.close();
  });

  test('parcours e2e paiement, commerçant, récupération et PIN', () async {
    var order = await _readyDeliveryOrder(orders);
    expect(order.status, OrderStatus.readyForPickup);

    await delivery.setAvailability(true);
    await delivery.refreshOffers();
    final offers = await delivery.watchOffers().first;
    expect(offers, hasLength(1));

    var job = await delivery.acceptOffer(offers.single.id);
    expect(job.status, DeliveryJobStatus.assigned);
    job = await delivery.arriveAtPickup();
    expect(job.status, DeliveryJobStatus.atPickup);
    await expectLater(
      delivery.confirmPickup('0000'),
      throwsA(isA<DeliveryFailure>()),
    );
    job = await delivery.confirmPickup('2468');
    expect(job.status, DeliveryJobStatus.pickedUp);
    job = await delivery.startDelivery();
    expect(job.status, DeliveryJobStatus.delivering);

    await delivery.updateDeviceState(
      batteryLevel: 18,
      networkStatus: NetworkStatus.offline,
    );
    job = await delivery.recordLocation(const GeoPoint(4.055, 9.775));
    expect(job.pendingLocationCount, 1);
    await expectLater(
      delivery.confirmDelivery('1357'),
      throwsA(isA<DeliveryFailure>()),
    );

    await delivery.updateDeviceState(
      batteryLevel: 18,
      networkStatus: NetworkStatus.online,
    );
    job = await delivery.confirmDelivery('1357');
    expect(job.status, DeliveryJobStatus.delivered);
    order = await orders.getOrder(order.id);
    expect(order.status, OrderStatus.delivered);
    expect(order.events.last.actorLabel, 'Livreur');
  });

  test('une offre expirée ne peut pas être acceptée', () async {
    await _readyDeliveryOrder(orders);
    await delivery.setAvailability(true);
    await delivery.refreshOffers();
    final offer = (await delivery.watchOffers().first).single;

    now = now.add(const Duration(minutes: 3));

    await expectLater(
      delivery.acceptOffer(offer.id),
      throwsA(isA<DeliveryFailure>()),
    );
  });
}

Future<Order> _readyDeliveryOrder(DemoOrderRepository repository) async {
  final product = DemoCatalogDataSource.products.first;
  final variant = product.variants.first;
  final cart = Cart(
    shopId: product.shopId,
    shopName: DemoCatalogDataSource.shops.first.name,
    items: [
      CartItem(
        product: product,
        variant: variant,
        quantity: 1,
        priceSeenMinor: variant.priceMinor,
      ),
    ],
    version: 1,
    updatedAt: DateTime.utc(2026, 7, 30, 10),
    syncStatus: CartSyncStatus.localOnly,
  );
  const address = UserAddress(
    id: 'address-1',
    userId: 'user-1',
    label: 'Maison',
    formattedAddress: 'Bonamoussadi, Douala',
    isDefault: true,
  );
  final quote = await repository.createQuote(
    cart: cart,
    userId: 'user-1',
    fulfillmentType: FulfillmentType.delivery,
    address: address,
  );
  var order = await repository.createOrder(
    quote: quote,
    userId: 'user-1',
    idempotencyKey: 'delivery-order',
  );
  order = await repository.simulatePayment(
    orderId: order.id,
    scenario: PaymentScenario.success,
    idempotencyKey: 'delivery-payment',
  );
  for (final target in [
    OrderStatus.accepted,
    OrderStatus.preparing,
    OrderStatus.readyForPickup,
  ]) {
    order = await repository.transitionOrder(
      orderId: order.id,
      target: target,
      expectedVersion: order.version,
      actorLabel: 'Boutique',
    );
  }
  return order;
}
