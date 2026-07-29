import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/presentation/adaptive_navigation_scaffold.dart';
import '../../core/presentation/nexa_error_view.dart';
import '../../features/auth/application/auth_providers.dart';
import '../../features/auth/presentation/forgot_password_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/register_page.dart';
import '../../features/cart/presentation/cart_page.dart';
import '../../features/catalog/presentation/product_page.dart';
import '../../features/catalog/presentation/shop_page.dart';
import '../../features/delivery/presentation/courier_page.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/orders/presentation/checkout_page.dart';
import '../../features/orders/presentation/merchant_page.dart';
import '../../features/orders/presentation/order_detail_page.dart';
import '../../features/orders/presentation/orders_page.dart';
import '../../features/orders/presentation/payment_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/search/presentation/search_page.dart';
import '../config/app_config.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const search = '/search';
  static const cart = '/cart';
  static const checkout = '/checkout';
  static const orders = '/orders';
  static const merchant = '/merchant';
  static const courier = '/courier';
  static const profile = '/profile';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const shop = '/shops/:shopId';
  static const product = '/products/:productId';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final config = ref.watch(appConfigProvider);
  final authNotifier = ref.watch(authRouteNotifierProvider);
  return GoRouter(
    initialLocation: AppRoutes.home,
    debugLogDiagnostics: config.enableVerboseLogs,
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final path = state.uri.path;
      final isAuthenticated = authNotifier.currentUser != null;
      final isProtected =
          path == AppRoutes.checkout ||
          path == AppRoutes.profile ||
          path == AppRoutes.orders ||
          path == AppRoutes.merchant ||
          path == AppRoutes.courier ||
          path.startsWith('${AppRoutes.orders}/');
      final isAuthenticationRoute =
          path == AppRoutes.login || path == AppRoutes.register;

      if (!isAuthenticated && isProtected) {
        return Uri(
          path: AppRoutes.login,
          queryParameters: {'from': state.uri.toString()},
        ).toString();
      }

      if (isAuthenticated && isAuthenticationRoute) {
        final from = state.uri.queryParameters['from'];
        return from?.startsWith('/') == true ? from : AppRoutes.profile;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) =>
            LoginPage(redirectPath: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: AppRoutes.checkout,
        name: 'checkout',
        builder: (context, state) => const CheckoutPage(),
      ),
      GoRoute(
        path: AppRoutes.merchant,
        name: 'merchant',
        builder: (context, state) => const MerchantPage(),
      ),
      GoRoute(
        path: AppRoutes.courier,
        name: 'courier',
        builder: (context, state) => const CourierPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AdaptiveNavigationScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: 'home',
                builder: (context, state) => const HomePage(),
                routes: [
                  GoRoute(
                    path: 'shops/:shopId',
                    name: 'shop',
                    builder: (context, state) =>
                        ShopPage(shopId: state.pathParameters['shopId']!),
                  ),
                  GoRoute(
                    path: 'products/:productId',
                    name: 'product',
                    builder: (context, state) => ProductPage(
                      productId: state.pathParameters['productId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.search,
                name: 'search',
                builder: (context, state) => const SearchPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.cart,
                name: 'cart',
                builder: (context, state) => const CartPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.orders,
                name: 'orders',
                builder: (context, state) => const OrdersPage(),
                routes: [
                  GoRoute(
                    path: ':orderId',
                    name: 'order-detail',
                    builder: (context, state) => OrderDetailPage(
                      orderId: state.pathParameters['orderId']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'payment',
                        name: 'payment',
                        builder: (context, state) => PaymentPage(
                          orderId: state.pathParameters['orderId']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                name: 'profile',
                builder: (context, state) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => const Scaffold(
      body: NexaErrorView(
        title: 'Page introuvable',
        message: 'Cette destination Nexa n’existe pas.',
      ),
    ),
  );
}, name: 'appRouterProvider');
