import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/async_value_view.dart';
import '../../../core/presentation/nexa_empty_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/components/nexa_status_badge.dart';
import '../../../design_system/tokens/nexa_spacing.dart';
import '../../catalog/domain/catalog_models.dart';
import '../application/order_providers.dart';
import '../domain/order_models.dart';

class OrdersPage extends ConsumerWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);
    return NexaPageScaffold(
      title: 'Commandes',
      actions: [
        IconButton(
          tooltip: 'Actualiser les commandes',
          onPressed: () => ref.invalidate(ordersProvider),
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: AsyncValueView(
        value: orders,
        loadingLabel: 'Chargement des commandes…',
        onRetry: () => ref.invalidate(ordersProvider),
        data: (items) {
          if (items.isEmpty) {
            return NexaEmptyView(
              title: 'Aucune commande',
              message:
                  'Vos commandes apparaîtront ici après la validation '
                  'd’un panier.',
              icon: Icons.receipt_long_outlined,
              actionLabel: 'Voir mon panier',
              onAction: () => context.go('/cart'),
            );
          }
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: NexaSpacing.sm),
            itemBuilder: (context, index) => _OrderCard(order: items[index]),
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    return NexaCard(
      onTap: () => context.go('/orders/${order.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.publicNumber,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              NexaStatusBadge(
                label: order.status.label,
                tone: orderStatusTone(order.status),
              ),
            ],
          ),
          const SizedBox(height: NexaSpacing.xs),
          Text(order.shopName),
          const SizedBox(height: NexaSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${order.itemCount} article'
                  '${order.itemCount > 1 ? 's' : ''}',
                ),
              ),
              Text(
                order.totals.totalMinor.asXaf,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

NexaStatusTone orderStatusTone(OrderStatus status) => switch (status) {
  OrderStatus.delivered ||
  OrderStatus.readyForPickup ||
  OrderStatus.confirmed => NexaStatusTone.success,
  OrderStatus.cancelled ||
  OrderStatus.rejected ||
  OrderStatus.paymentFailed => NexaStatusTone.warning,
  OrderStatus.awaitingPayment => NexaStatusTone.info,
  _ => NexaStatusTone.neutral,
};
