import 'dart:async';

import '../../orders/domain/order_models.dart';
import '../../orders/domain/order_repository.dart';
import '../domain/delivery_models.dart';
import '../domain/delivery_repository.dart';

class DemoDeliveryRepository implements DeliveryRepository {
  DemoDeliveryRepository(this._orders, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final OrderRepository _orders;
  final DateTime Function() _clock;
  final _profileChanged = StreamController<CourierProfile>.broadcast();
  final _offersChanged = StreamController<List<DeliveryOffer>>.broadcast();
  final _jobChanged = StreamController<DeliveryJob?>.broadcast();

  CourierProfile _profile = const CourierProfile(
    id: 'demo-courier',
    displayName: 'Junior',
    isValidated: true,
    isAvailable: false,
    batteryLevel: 82,
    networkStatus: NetworkStatus.online,
  );
  List<DeliveryOffer> _offers = const [];
  DeliveryJob? _job;

  @override
  Stream<CourierProfile> watchProfile() async* {
    yield _profile;
    yield* _profileChanged.stream;
  }

  @override
  Stream<List<DeliveryOffer>> watchOffers() async* {
    yield _activeOffers();
    yield* _offersChanged.stream;
  }

  @override
  Stream<DeliveryJob?> watchActiveJob() async* {
    yield _job;
    yield* _jobChanged.stream;
  }

  @override
  Future<void> refreshOffers() async {
    final now = _clock().toUtc();
    final readyOrders = await _orders.getReadyDeliveryOrders();
    final existingOrderIds = _offers.map((offer) => offer.orderId).toSet();
    final additions = [
      for (final order in readyOrders)
        if (!existingOrderIds.contains(order.id) &&
            _job?.offer.orderId != order.id)
          DeliveryOffer(
            id: 'offer-${order.id}',
            orderId: order.id,
            orderNumber: order.publicNumber,
            shopName: order.shopName,
            pickupAddress: '${order.shopName}, Douala',
            deliveryAddress: order.formattedAddress ?? 'Adresse client, Douala',
            distanceKm: 4.2,
            rewardMinor: 1800,
            expiresAt: now.add(const Duration(minutes: 2)),
            status: DeliveryOfferStatus.available,
          ),
    ];
    _offers = [
      for (final offer in _offers)
        if (offer.status != DeliveryOfferStatus.available ||
            !offer.isExpiredAt(now))
          offer
        else
          offer.copyWith(status: DeliveryOfferStatus.expired),
      ...additions,
    ];
    _offersChanged.add(_activeOffers());
  }

  @override
  Future<CourierProfile> setAvailability(bool isAvailable) async {
    if (isAvailable && !_profile.isValidated) {
      throw const DeliveryFailure('Le profil livreur doit être validé.');
    }
    _profile = _profile.copyWith(isAvailable: isAvailable);
    _profileChanged.add(_profile);
    if (isAvailable) await refreshOffers();
    return _profile;
  }

  @override
  Future<CourierProfile> updateDeviceState({
    required int batteryLevel,
    required NetworkStatus networkStatus,
  }) async {
    if (batteryLevel < 0 || batteryLevel > 100) {
      throw const DeliveryFailure('Niveau de batterie invalide.');
    }
    _profile = _profile.copyWith(
      batteryLevel: batteryLevel,
      networkStatus: networkStatus,
      isAvailable: batteryLevel <= 10 ? false : null,
    );
    if (networkStatus == NetworkStatus.online && _job != null) {
      _job = _job!.copyWith(pendingLocationCount: 0);
      _jobChanged.add(_job);
    }
    _profileChanged.add(_profile);
    return _profile;
  }

  @override
  Future<DeliveryJob> acceptOffer(String offerId) async {
    if (!_profile.canReceiveOffers) {
      throw const DeliveryFailure(
        'Activez votre disponibilité, le réseau et une batterie suffisante.',
      );
    }
    if (_job != null && _job!.status != DeliveryJobStatus.delivered) {
      throw const DeliveryFailure('Une mission est déjà active.');
    }
    final index = _offers.indexWhere((offer) => offer.id == offerId);
    if (index == -1) throw const DeliveryFailure('Offre introuvable.');
    final offer = _offers[index];
    if (offer.isExpiredAt(_clock()) ||
        offer.status != DeliveryOfferStatus.available) {
      throw const DeliveryFailure('Cette offre a expiré.');
    }
    final accepted = offer.copyWith(status: DeliveryOfferStatus.accepted);
    _offers[index] = accepted;
    _job = DeliveryJob(
      id: 'job-${offer.orderId}',
      offer: accepted,
      status: DeliveryJobStatus.assigned,
      pickupPosition: const GeoPoint(4.0511, 9.7679),
      deliveryPosition: const GeoPoint(4.0616, 9.7861),
      currentPosition: const GeoPoint(4.0468, 9.7580),
      updatedAt: _clock().toUtc(),
    );
    _offersChanged.add(_activeOffers());
    _jobChanged.add(_job);
    return _job!;
  }

  @override
  Future<DeliveryJob> arriveAtPickup() async {
    final job = _requireJob(DeliveryJobStatus.assigned);
    return _updateJob(
      job.copyWith(
        status: DeliveryJobStatus.atPickup,
        currentPosition: job.pickupPosition,
      ),
    );
  }

  @override
  Future<DeliveryJob> confirmPickup(String pickupCode) async {
    final job = _requireJob(DeliveryJobStatus.atPickup);
    if (pickupCode.trim() != '2468') {
      throw const DeliveryFailure('Code de récupération incorrect.');
    }
    final order = await _orders.getOrder(job.offer.orderId);
    await _orders.transitionOrder(
      orderId: order.id,
      target: OrderStatus.pickedUp,
      expectedVersion: order.version,
      actorLabel: 'Livreur',
      reason: 'Récupération validée par code',
    );
    return _updateJob(job.copyWith(status: DeliveryJobStatus.pickedUp));
  }

  @override
  Future<DeliveryJob> startDelivery() async {
    final job = _requireJob(DeliveryJobStatus.pickedUp);
    final order = await _orders.getOrder(job.offer.orderId);
    await _orders.transitionOrder(
      orderId: order.id,
      target: OrderStatus.delivering,
      expectedVersion: order.version,
      actorLabel: 'Livreur',
    );
    return _updateJob(job.copyWith(status: DeliveryJobStatus.delivering));
  }

  @override
  Future<DeliveryJob> recordLocation(GeoPoint point) async {
    final job = _job;
    if (job == null || job.status == DeliveryJobStatus.delivered) {
      throw const DeliveryFailure('Aucune mission active.');
    }
    final pending = _profile.networkStatus == NetworkStatus.offline
        ? job.pendingLocationCount + 1
        : 0;
    return _updateJob(
      job.copyWith(currentPosition: point, pendingLocationCount: pending),
    );
  }

  @override
  Future<DeliveryJob> confirmDelivery(String pin) async {
    final job = _requireJob(DeliveryJobStatus.delivering);
    if (pin.trim() != '1357') {
      throw const DeliveryFailure('PIN de livraison incorrect.');
    }
    if (_profile.networkStatus == NetworkStatus.offline) {
      throw const DeliveryFailure(
        'Reconnectez-vous pour confirmer la livraison.',
      );
    }
    final order = await _orders.getOrder(job.offer.orderId);
    await _orders.transitionOrder(
      orderId: order.id,
      target: OrderStatus.delivered,
      expectedVersion: order.version,
      actorLabel: 'Livreur',
      reason: 'PIN client validé',
    );
    return _updateJob(
      job.copyWith(
        status: DeliveryJobStatus.delivered,
        currentPosition: job.deliveryPosition,
      ),
    );
  }

  List<DeliveryOffer> _activeOffers() {
    final now = _clock().toUtc();
    return _offers
        .where(
          (offer) =>
              offer.status == DeliveryOfferStatus.available &&
              !offer.isExpiredAt(now),
        )
        .toList();
  }

  DeliveryJob _requireJob(DeliveryJobStatus expected) {
    final job = _job;
    if (job == null) throw const DeliveryFailure('Aucune mission active.');
    if (job.status != expected) {
      throw DeliveryFailure(
        'Action impossible depuis l’état ${job.status.label}.',
      );
    }
    return job;
  }

  DeliveryJob _updateJob(DeliveryJob job) {
    _job = job.copyWith(updatedAt: _clock().toUtc());
    _jobChanged.add(_job);
    return _job!;
  }

  Future<void> dispose() async {
    await Future.wait([
      _profileChanged.close(),
      _offersChanged.close(),
      _jobChanged.close(),
    ]);
  }
}
