import 'delivery_models.dart';

abstract interface class DeliveryRepository {
  Stream<CourierProfile> watchProfile();

  Stream<List<DeliveryOffer>> watchOffers();

  Stream<DeliveryJob?> watchActiveJob();

  Future<void> refreshOffers();

  Future<CourierProfile> setAvailability(bool isAvailable);

  Future<CourierProfile> updateDeviceState({
    required int batteryLevel,
    required NetworkStatus networkStatus,
  });

  Future<DeliveryJob> acceptOffer(String offerId);

  Future<DeliveryJob> arriveAtPickup();

  Future<DeliveryJob> confirmPickup(String pickupCode);

  Future<DeliveryJob> startDelivery();

  Future<DeliveryJob> recordLocation(GeoPoint point);

  Future<DeliveryJob> confirmDelivery(String pin);
}
