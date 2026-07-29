import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/supabase_provider.dart';
import '../../orders/application/order_providers.dart';
import '../data/demo_delivery_repository.dart';
import '../data/supabase_delivery_repository.dart';
import '../domain/delivery_models.dart';
import '../domain/delivery_repository.dart';

final deliveryRepositoryProvider = Provider<DeliveryRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client != null) return SupabaseDeliveryRepository(client);
  final repository = DemoDeliveryRepository(ref.watch(orderRepositoryProvider));
  ref.onDispose(repository.dispose);
  return repository;
}, name: 'deliveryRepositoryProvider');

final courierProfileProvider = StreamProvider<CourierProfile>((ref) {
  return ref.watch(deliveryRepositoryProvider).watchProfile();
}, name: 'courierProfileProvider');

final deliveryOffersProvider = StreamProvider<List<DeliveryOffer>>((ref) {
  final repository = ref.watch(deliveryRepositoryProvider);
  repository.refreshOffers();
  return repository.watchOffers();
}, name: 'deliveryOffersProvider');

final activeDeliveryJobProvider = StreamProvider<DeliveryJob?>((ref) {
  return ref.watch(deliveryRepositoryProvider).watchActiveJob();
}, name: 'activeDeliveryJobProvider');
