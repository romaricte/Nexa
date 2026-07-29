import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/delivery_models.dart';
import '../domain/delivery_repository.dart';

class SupabaseDeliveryRepository implements DeliveryRepository {
  const SupabaseDeliveryRepository(this._client);

  final SupabaseClient _client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const DeliveryFailure('Une session est nécessaire.');
    return id;
  }

  @override
  Stream<CourierProfile> watchProfile() async* {
    yield await _fetchProfile();
    await for (final _
        in _client
            .from('courier_profiles')
            .stream(primaryKey: ['user_id'])
            .eq('user_id', _userId)) {
      yield await _fetchProfile();
    }
  }

  @override
  Stream<List<DeliveryOffer>> watchOffers() async* {
    yield await _fetchOffers();
    await for (final _
        in _client
            .from('delivery_offers')
            .stream(primaryKey: ['id'])
            .eq('courier_id', _userId)) {
      yield await _fetchOffers();
    }
  }

  @override
  Stream<DeliveryJob?> watchActiveJob() async* {
    yield await _fetchLatestJob();
    await for (final _
        in _client
            .from('delivery_jobs')
            .stream(primaryKey: ['id'])
            .eq('courier_id', _userId)) {
      yield await _fetchLatestJob();
    }
  }

  @override
  Future<void> refreshOffers() async {
    await _client.rpc<void>('expire_delivery_offers');
  }

  @override
  Future<CourierProfile> setAvailability(bool isAvailable) async {
    final current = await _fetchProfile();
    await _updateState(
      isAvailable: isAvailable,
      batteryLevel: current.batteryLevel,
      networkStatus: current.networkStatus,
    );
    return _fetchProfile();
  }

  @override
  Future<CourierProfile> updateDeviceState({
    required int batteryLevel,
    required NetworkStatus networkStatus,
  }) async {
    final current = await _fetchProfile();
    await _updateState(
      isAvailable: batteryLevel <= 10 ? false : current.isAvailable,
      batteryLevel: batteryLevel,
      networkStatus: networkStatus,
    );
    return _fetchProfile();
  }

  @override
  Future<DeliveryJob> acceptOffer(String offerId) async {
    await _client.rpc<void>(
      'accept_delivery_offer',
      params: {'p_offer_id': offerId},
    );
    return (await _fetchLatestJob())!;
  }

  @override
  Future<DeliveryJob> arriveAtPickup() => _advance(action: 'arrive_at_pickup');

  @override
  Future<DeliveryJob> confirmPickup(String pickupCode) =>
      _advance(action: 'confirm_pickup', code: pickupCode);

  @override
  Future<DeliveryJob> startDelivery() => _advance(action: 'start_delivery');

  @override
  Future<DeliveryJob> confirmDelivery(String pin) =>
      _advance(action: 'confirm_delivery', code: pin);

  @override
  Future<DeliveryJob> recordLocation(GeoPoint point) async {
    final job = await _fetchLatestJob();
    if (job == null || job.status == DeliveryJobStatus.delivered) {
      throw const DeliveryFailure('Aucune mission active.');
    }
    final profile = await _fetchProfile();
    await _client.from('courier_locations').insert({
      'courier_id': _userId,
      'job_id': job.id,
      'latitude': point.latitude,
      'longitude': point.longitude,
      'battery_level': profile.batteryLevel,
    });
    return job.copyWith(
      currentPosition: point,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  Future<void> _updateState({
    required bool isAvailable,
    required int batteryLevel,
    required NetworkStatus networkStatus,
  }) {
    return _client.rpc<void>(
      'update_courier_state',
      params: {
        'p_is_available': isAvailable,
        'p_battery_level': batteryLevel,
        'p_network_status': networkStatus.name,
      },
    );
  }

  Future<DeliveryJob> _advance({required String action, String? code}) async {
    final job = await _fetchLatestJob();
    if (job == null) throw const DeliveryFailure('Aucune mission active.');
    await _client.rpc<void>(
      'advance_delivery_job',
      params: {'p_job_id': job.id, 'p_action': action, 'p_code': code},
    );
    return (await _fetchLatestJob())!;
  }

  Future<CourierProfile> _fetchProfile() async {
    final row = await _client
        .from('courier_profiles')
        .select(
          'user_id,validation_status,is_available,battery_level,'
          'network_status,profiles(display_name)',
        )
        .eq('user_id', _userId)
        .single();
    final profile = row['profiles'] as Map<String, dynamic>?;
    return CourierProfile(
      id: row['user_id'] as String,
      displayName: profile?['display_name'] as String? ?? 'Livreur',
      isValidated: row['validation_status'] == 'validated',
      isAvailable: row['is_available'] as bool,
      batteryLevel: (row['battery_level'] as num).toInt(),
      networkStatus: row['network_status'] == 'online'
          ? NetworkStatus.online
          : NetworkStatus.offline,
    );
  }

  Future<List<DeliveryOffer>> _fetchOffers() async {
    final rows = await _client
        .from('delivery_offers')
        .select(
          'id,order_id,status,distance_km,reward_minor,expires_at,'
          'orders!inner(public_number,address_snapshot,shops(name))',
        )
        .eq('courier_id', _userId)
        .eq('status', 'available')
        .gt('expires_at', DateTime.now().toUtc().toIso8601String())
        .order('expires_at');
    return rows.map(_mapOffer).toList();
  }

  Future<DeliveryJob?> _fetchLatestJob() async {
    final rows = await _client
        .from('delivery_jobs')
        .select(
          'id,status,updated_at,delivery_offers(id,order_id,status,'
          'distance_km,reward_minor,expires_at,orders!inner(public_number,'
          'address_snapshot,shops(name)))',
        )
        .eq('courier_id', _userId)
        .order('created_at', ascending: false)
        .limit(1);
    if (rows.isEmpty) return null;
    final row = rows.first;
    final offer = _mapOffer(
      Map<String, dynamic>.from(row['delivery_offers'] as Map),
    );
    final locations = await _client
        .from('courier_locations')
        .select('latitude,longitude,recorded_at')
        .eq('job_id', row['id'] as String)
        .order('recorded_at', ascending: false)
        .limit(1);
    final current = locations.isEmpty
        ? const GeoPoint(4.0468, 9.7580)
        : GeoPoint(
            (locations.first['latitude'] as num).toDouble(),
            (locations.first['longitude'] as num).toDouble(),
          );
    return DeliveryJob(
      id: row['id'] as String,
      offer: offer,
      status: _jobStatus(row['status'] as String),
      pickupPosition: const GeoPoint(4.0511, 9.7679),
      deliveryPosition: const GeoPoint(4.0616, 9.7861),
      currentPosition: current,
      updatedAt: DateTime.parse(row['updated_at'] as String).toUtc(),
    );
  }

  DeliveryOffer _mapOffer(Map<String, dynamic> row) {
    final order = Map<String, dynamic>.from(row['orders'] as Map);
    final shop = order['shops'] as Map<String, dynamic>?;
    final address = order['address_snapshot'] as Map<String, dynamic>?;
    return DeliveryOffer(
      id: row['id'] as String,
      orderId: row['order_id'] as String,
      orderNumber: order['public_number'] as String,
      shopName: shop?['name'] as String? ?? 'Boutique',
      pickupAddress: '${shop?['name'] ?? 'Boutique'}, Douala',
      deliveryAddress:
          address?['formatted_address'] as String? ?? 'Adresse client',
      distanceKm: (row['distance_km'] as num).toDouble(),
      rewardMinor: (row['reward_minor'] as num).toInt(),
      expiresAt: DateTime.parse(row['expires_at'] as String).toUtc(),
      status: _offerStatus(row['status'] as String),
    );
  }

  DeliveryOfferStatus _offerStatus(String value) => switch (value) {
    'accepted' => DeliveryOfferStatus.accepted,
    'expired' => DeliveryOfferStatus.expired,
    _ => DeliveryOfferStatus.available,
  };

  DeliveryJobStatus _jobStatus(String value) => switch (value) {
    'at_pickup' => DeliveryJobStatus.atPickup,
    'picked_up' => DeliveryJobStatus.pickedUp,
    'delivering' => DeliveryJobStatus.delivering,
    'delivered' => DeliveryJobStatus.delivered,
    _ => DeliveryJobStatus.assigned,
  };
}
