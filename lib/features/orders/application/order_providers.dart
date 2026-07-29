import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/supabase_provider.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/domain/auth_user.dart';
import '../../cart/application/cart_providers.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/domain/user_profile.dart';
import '../data/demo_order_repository.dart';
import '../data/order_local_store.dart';
import '../data/supabase_order_repository.dart';
import '../domain/order_models.dart';
import '../domain/order_repository.dart';

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client != null) return SupabaseOrderRepository(client);
  return DemoOrderRepository(
    OrderLocalStore(ref.watch(catalogDatabaseProvider)),
  );
}, name: 'orderRepositoryProvider');

final ordersProvider = FutureProvider<List<Order>>((ref) async {
  final user = await _requireUser(ref);
  return ref.watch(orderRepositoryProvider).getOrders(user.id);
}, name: 'ordersProvider');

final orderProvider = FutureProvider.family<Order, String>((ref, orderId) {
  return ref.watch(orderRepositoryProvider).getOrder(orderId);
}, name: 'orderProvider');

final merchantShopIdProvider = FutureProvider<String>((ref) async {
  final shops = await ref.watch(orderRepositoryProvider).getManagedShopIds();
  if (shops.isEmpty) {
    throw StateError('Aucune boutique n’est associée à ce compte.');
  }
  return shops.first;
}, name: 'merchantShopIdProvider');

final merchantOrdersProvider = StreamProvider<List<Order>>((ref) async* {
  final shopId = await ref.watch(merchantShopIdProvider.future);
  yield* ref.watch(orderRepositoryProvider).watchMerchantOrders(shopId);
}, name: 'merchantOrdersProvider');

final merchantStockProvider = FutureProvider<List<StockItem>>((ref) async {
  final shopId = await ref.watch(merchantShopIdProvider.future);
  return ref.watch(orderRepositoryProvider).getStock(shopId);
}, name: 'merchantStockProvider');

Future<AuthUser> _requireUser(Ref ref) async {
  final current = ref.read(authRepositoryProvider).currentUser;
  if (current != null) return current;
  final user = await ref.watch(authUserProvider.future);
  if (user == null) throw StateError('Une session est nécessaire.');
  return user;
}

class CheckoutState {
  const CheckoutState({
    this.fulfillmentType = FulfillmentType.pickup,
    this.selectedAddressId,
    this.quote,
    this.createdOrder,
    this.isQuoting = false,
    this.isSubmitting = false,
    this.error,
  });

  final FulfillmentType fulfillmentType;
  final String? selectedAddressId;
  final CheckoutQuote? quote;
  final Order? createdOrder;
  final bool isQuoting;
  final bool isSubmitting;
  final Object? error;

  CheckoutState copyWith({
    FulfillmentType? fulfillmentType,
    String? selectedAddressId,
    bool clearAddress = false,
    CheckoutQuote? quote,
    bool clearQuote = false,
    Order? createdOrder,
    bool? isQuoting,
    bool? isSubmitting,
    Object? error,
    bool clearError = false,
  }) {
    return CheckoutState(
      fulfillmentType: fulfillmentType ?? this.fulfillmentType,
      selectedAddressId: clearAddress
          ? null
          : selectedAddressId ?? this.selectedAddressId,
      quote: clearQuote ? null : quote ?? this.quote,
      createdOrder: createdOrder ?? this.createdOrder,
      isQuoting: isQuoting ?? this.isQuoting,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : error ?? this.error,
    );
  }
}

final checkoutProvider = NotifierProvider<CheckoutController, CheckoutState>(
  CheckoutController.new,
  name: 'checkoutProvider',
);

class CheckoutController extends Notifier<CheckoutState> {
  int _quoteVersion = 0;
  String? _idempotencyKey;
  Future<Order>? _submission;

  @override
  CheckoutState build() => const CheckoutState();

  Future<void> initialize() async {
    if (state.createdOrder != null) {
      state = const CheckoutState();
      _idempotencyKey = null;
      _submission = null;
    }
    if (state.quote != null || state.isQuoting) return;
    await refreshQuote();
  }

  Future<void> selectFulfillment(FulfillmentType type) async {
    if (type == state.fulfillmentType) return;
    state = state.copyWith(
      fulfillmentType: type,
      clearQuote: true,
      clearError: true,
    );
    if (type == FulfillmentType.delivery && state.selectedAddressId == null) {
      final addresses = await ref.read(addressesProvider.future);
      final defaults = addresses.where((address) => address.isDefault);
      if (defaults.isNotEmpty) {
        state = state.copyWith(selectedAddressId: defaults.first.id);
      } else if (addresses.isNotEmpty) {
        state = state.copyWith(selectedAddressId: addresses.first.id);
      }
    }
    await refreshQuote();
  }

  Future<void> selectAddress(String addressId) async {
    state = state.copyWith(
      selectedAddressId: addressId,
      clearQuote: true,
      clearError: true,
    );
    await refreshQuote();
  }

  Future<void> refreshQuote() async {
    final request = ++_quoteVersion;
    state = state.copyWith(isQuoting: true, clearQuote: true, clearError: true);
    try {
      final user = await _requireUser(ref);
      final cart = await ref.read(cartProvider.notifier).synchronize();
      UserAddress? address;
      if (state.fulfillmentType == FulfillmentType.delivery) {
        final addresses = await ref.read(addressesProvider.future);
        final selected = addresses.where(
          (item) => item.id == state.selectedAddressId,
        );
        if (selected.isEmpty) {
          if (request == _quoteVersion) {
            state = state.copyWith(
              isQuoting: false,
              clearQuote: true,
              clearError: true,
            );
          }
          return;
        }
        address = selected.first;
      }
      final quote = await ref
          .read(orderRepositoryProvider)
          .createQuote(
            cart: cart,
            userId: user.id,
            fulfillmentType: state.fulfillmentType,
            address: address,
          );
      if (request != _quoteVersion) return;
      state = state.copyWith(quote: quote, isQuoting: false, clearError: true);
    } on Object catch (error) {
      if (request == _quoteVersion) {
        state = state.copyWith(
          isQuoting: false,
          clearQuote: true,
          error: error,
        );
      }
    }
  }

  Future<Order> placeOrder() {
    return _submission ??= _placeOrder();
  }

  Future<Order> _placeOrder() async {
    final quote = state.quote;
    if (quote == null || !quote.canSubmit) {
      _submission = null;
      throw const CheckoutFailure(
        'Le devis doit être valide avant la confirmation.',
      );
    }
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final user = await _requireUser(ref);
      _idempotencyKey ??= _newIdempotencyKey(user.id);
      final order = await ref
          .read(orderRepositoryProvider)
          .createOrder(
            quote: quote,
            userId: user.id,
            idempotencyKey: _idempotencyKey!,
          );
      await ref.read(cartProvider.notifier).clear();
      ref
        ..invalidate(ordersProvider)
        ..invalidate(orderProvider(order.id));
      state = state.copyWith(createdOrder: order, isSubmitting: false);
      return order;
    } on Object catch (error, stackTrace) {
      state = state.copyWith(isSubmitting: false, error: error);
      _submission = null;
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  String _newIdempotencyKey(String userId) {
    return '$userId-${DateTime.now().toUtc().microsecondsSinceEpoch}';
  }
}

final orderActionProvider = AsyncNotifierProvider<OrderActionController, void>(
  OrderActionController.new,
  name: 'orderActionProvider',
);

class OrderActionController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<Order> transition({
    required Order order,
    required OrderStatus target,
    String? reason,
    String actorLabel = 'Client',
  }) async {
    state = const AsyncLoading();
    try {
      final updated = await ref
          .read(orderRepositoryProvider)
          .transitionOrder(
            orderId: order.id,
            target: target,
            expectedVersion: order.version,
            actorLabel: actorLabel,
            reason: reason,
          );
      ref
        ..invalidate(ordersProvider)
        ..invalidate(orderProvider(order.id))
        ..invalidate(merchantOrdersProvider)
        ..invalidate(merchantStockProvider);
      state = const AsyncData(null);
      return updated;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<StockItem> adjustStock({
    required String variantId,
    required int stockOnHand,
  }) async {
    state = const AsyncLoading();
    try {
      final updated = await ref
          .read(orderRepositoryProvider)
          .adjustStock(
            shopId: await ref.read(merchantShopIdProvider.future),
            variantId: variantId,
            stockOnHand: stockOnHand,
          );
      ref.invalidate(merchantStockProvider);
      state = const AsyncData(null);
      return updated;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}
