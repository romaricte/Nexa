import '../../cart/domain/cart_models.dart';
import '../../profile/domain/user_profile.dart';
import 'order_models.dart';

abstract interface class OrderRepository {
  Future<CheckoutQuote> createQuote({
    required Cart cart,
    required String userId,
    required FulfillmentType fulfillmentType,
    UserAddress? address,
  });

  Future<Order> createOrder({
    required CheckoutQuote quote,
    required String userId,
    required String idempotencyKey,
  });

  Future<List<Order>> getOrders(String userId);

  Future<Order> getOrder(String orderId);

  Future<Order> simulatePayment({
    required String orderId,
    required PaymentScenario scenario,
    required String idempotencyKey,
  });

  Future<List<Order>> getMerchantOrders(String shopId);

  Stream<List<Order>> watchMerchantOrders(String shopId);

  Future<List<String>> getManagedShopIds();

  Future<List<Order>> getReadyDeliveryOrders();

  Future<List<StockItem>> getStock(String shopId);

  Future<StockItem> adjustStock({
    required String shopId,
    required String variantId,
    required int stockOnHand,
  });

  Future<Order> transitionOrder({
    required String orderId,
    required OrderStatus target,
    required int expectedVersion,
    required String actorLabel,
    String? reason,
  });
}
