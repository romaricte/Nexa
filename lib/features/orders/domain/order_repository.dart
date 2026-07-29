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

  Future<Order> transitionOrder({
    required String orderId,
    required OrderStatus target,
    required int expectedVersion,
    required String actorLabel,
    String? reason,
  });
}
