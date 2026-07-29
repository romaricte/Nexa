import 'package:equatable/equatable.dart';

enum NetworkStatus { online, offline }

enum DeliveryOfferStatus { available, accepted, expired }

enum DeliveryJobStatus { assigned, atPickup, pickedUp, delivering, delivered }

extension DeliveryJobStatusLabel on DeliveryJobStatus {
  String get label => switch (this) {
    DeliveryJobStatus.assigned => 'Mission acceptée',
    DeliveryJobStatus.atPickup => 'À la boutique',
    DeliveryJobStatus.pickedUp => 'Commande récupérée',
    DeliveryJobStatus.delivering => 'En route',
    DeliveryJobStatus.delivered => 'Livrée',
  };
}

class GeoPoint extends Equatable {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  @override
  List<Object?> get props => [latitude, longitude];
}

class CourierProfile extends Equatable {
  const CourierProfile({
    required this.id,
    required this.displayName,
    required this.isValidated,
    required this.isAvailable,
    required this.batteryLevel,
    required this.networkStatus,
  });

  final String id;
  final String displayName;
  final bool isValidated;
  final bool isAvailable;
  final int batteryLevel;
  final NetworkStatus networkStatus;

  bool get batterySaverEnabled => batteryLevel <= 20;
  bool get canReceiveOffers =>
      isValidated &&
      isAvailable &&
      networkStatus == NetworkStatus.online &&
      batteryLevel > 10;

  CourierProfile copyWith({
    bool? isAvailable,
    int? batteryLevel,
    NetworkStatus? networkStatus,
  }) => CourierProfile(
    id: id,
    displayName: displayName,
    isValidated: isValidated,
    isAvailable: isAvailable ?? this.isAvailable,
    batteryLevel: batteryLevel ?? this.batteryLevel,
    networkStatus: networkStatus ?? this.networkStatus,
  );

  @override
  List<Object?> get props => [
    id,
    displayName,
    isValidated,
    isAvailable,
    batteryLevel,
    networkStatus,
  ];
}

class DeliveryOffer extends Equatable {
  const DeliveryOffer({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.shopName,
    required this.pickupAddress,
    required this.deliveryAddress,
    required this.distanceKm,
    required this.rewardMinor,
    required this.expiresAt,
    required this.status,
  });

  final String id;
  final String orderId;
  final String orderNumber;
  final String shopName;
  final String pickupAddress;
  final String deliveryAddress;
  final double distanceKm;
  final int rewardMinor;
  final DateTime expiresAt;
  final DeliveryOfferStatus status;

  bool isExpiredAt(DateTime now) => !expiresAt.isAfter(now.toUtc());

  DeliveryOffer copyWith({DeliveryOfferStatus? status}) => DeliveryOffer(
    id: id,
    orderId: orderId,
    orderNumber: orderNumber,
    shopName: shopName,
    pickupAddress: pickupAddress,
    deliveryAddress: deliveryAddress,
    distanceKm: distanceKm,
    rewardMinor: rewardMinor,
    expiresAt: expiresAt,
    status: status ?? this.status,
  );

  @override
  List<Object?> get props => [
    id,
    orderId,
    orderNumber,
    shopName,
    pickupAddress,
    deliveryAddress,
    distanceKm,
    rewardMinor,
    expiresAt,
    status,
  ];
}

class DeliveryJob extends Equatable {
  const DeliveryJob({
    required this.id,
    required this.offer,
    required this.status,
    required this.pickupPosition,
    required this.deliveryPosition,
    required this.currentPosition,
    required this.updatedAt,
    this.pendingLocationCount = 0,
  });

  final String id;
  final DeliveryOffer offer;
  final DeliveryJobStatus status;
  final GeoPoint pickupPosition;
  final GeoPoint deliveryPosition;
  final GeoPoint currentPosition;
  final DateTime updatedAt;
  final int pendingLocationCount;

  DeliveryJob copyWith({
    DeliveryJobStatus? status,
    GeoPoint? currentPosition,
    DateTime? updatedAt,
    int? pendingLocationCount,
  }) => DeliveryJob(
    id: id,
    offer: offer,
    status: status ?? this.status,
    pickupPosition: pickupPosition,
    deliveryPosition: deliveryPosition,
    currentPosition: currentPosition ?? this.currentPosition,
    updatedAt: updatedAt ?? this.updatedAt,
    pendingLocationCount: pendingLocationCount ?? this.pendingLocationCount,
  );

  @override
  List<Object?> get props => [
    id,
    offer,
    status,
    pickupPosition,
    deliveryPosition,
    currentPosition,
    updatedAt,
    pendingLocationCount,
  ];
}

class DeliveryFailure implements Exception {
  const DeliveryFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
