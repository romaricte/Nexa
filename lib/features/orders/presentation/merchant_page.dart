import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/presentation/async_value_view.dart';
import '../../../core/presentation/nexa_empty_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_button.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/components/nexa_status_badge.dart';
import '../../../design_system/tokens/nexa_spacing.dart';
import '../../catalog/domain/catalog_models.dart';
import '../application/order_providers.dart';
import '../domain/order_models.dart';
import 'orders_page.dart';

class MerchantPage extends ConsumerWidget {
  const MerchantPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(merchantOrdersProvider);
    return NexaPageScaffold(
      title: 'Espace commerçant',
      actions: [
        IconButton(
          tooltip: 'Actualiser la file',
          onPressed: () => ref.invalidate(merchantOrdersProvider),
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: ListView(
        children: [
          _QueueSummary(orders: orders),
          const SizedBox(height: NexaSpacing.lg),
          Text(
            'File en temps réel',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: NexaSpacing.sm),
          AsyncValueView(
            value: orders,
            onRetry: () => ref.invalidate(merchantOrdersProvider),
            data: (items) {
              final active = items
                  .where(
                    (order) => {
                      OrderStatus.confirmed,
                      OrderStatus.accepted,
                      OrderStatus.preparing,
                      OrderStatus.readyForPickup,
                    }.contains(order.status),
                  )
                  .toList();
              if (active.isEmpty) {
                return const SizedBox(
                  height: 220,
                  child: NexaEmptyView(
                    title: 'File vide',
                    message:
                        'Les commandes payées apparaîtront ici '
                        'automatiquement.',
                    icon: Icons.storefront_outlined,
                  ),
                );
              }
              return Column(
                children: [
                  for (final order in active) ...[
                    _MerchantOrderCard(order: order),
                    const SizedBox(height: NexaSpacing.sm),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: NexaSpacing.lg),
          Text('Stock', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: NexaSpacing.sm),
          _StockSection(stock: ref.watch(merchantStockProvider)),
        ],
      ),
    );
  }
}

class _QueueSummary extends StatelessWidget {
  const _QueueSummary({required this.orders});

  final AsyncValue<List<Order>> orders;

  @override
  Widget build(BuildContext context) {
    final value = orders.value ?? const [];
    final waiting = value
        .where((order) => order.status == OrderStatus.confirmed)
        .length;
    final preparing = value
        .where(
          (order) => {
            OrderStatus.accepted,
            OrderStatus.preparing,
          }.contains(order.status),
        )
        .length;
    return Row(
      children: [
        Expanded(
          child: _Metric(label: 'À décider', value: waiting),
        ),
        const SizedBox(width: NexaSpacing.sm),
        Expanded(
          child: _Metric(label: 'En cours', value: preparing),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return NexaCard(
      child: Column(
        children: [
          Text('$value', style: Theme.of(context).textTheme.headlineMedium),
          Text(label),
        ],
      ),
    );
  }
}

class _MerchantOrderCard extends ConsumerWidget {
  const _MerchantOrderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final action = ref.watch(orderActionProvider);
    return NexaCard(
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
          Text(
            '${order.itemCount} article(s) · ${order.totals.totalMinor.asXaf}',
          ),
          const SizedBox(height: NexaSpacing.sm),
          for (final line in order.lines)
            Text('${line.quantity} × ${line.productName}'),
          const SizedBox(height: NexaSpacing.md),
          Wrap(
            spacing: NexaSpacing.sm,
            runSpacing: NexaSpacing.sm,
            children: _actions(context, ref, action.isLoading),
          ),
        ],
      ),
    );
  }

  List<Widget> _actions(BuildContext context, WidgetRef ref, bool isLoading) {
    Future<void> transition(OrderStatus target, {String? reason}) async {
      try {
        await ref
            .read(orderActionProvider.notifier)
            .transition(
              order: order,
              target: target,
              actorLabel: 'Boutique',
              reason: reason,
            );
      } on Object catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
        }
      }
    }

    return switch (order.status) {
      OrderStatus.confirmed => [
        NexaButton(
          label: 'Accepter',
          icon: Icons.check,
          onPressed: isLoading ? null : () => transition(OrderStatus.accepted),
        ),
        NexaButton(
          label: 'Refuser',
          style: NexaButtonStyle.secondary,
          onPressed: isLoading
              ? null
              : () => transition(
                  OrderStatus.rejected,
                  reason: 'Commande refusée par la boutique',
                ),
        ),
      ],
      OrderStatus.accepted => [
        NexaButton(
          label: 'Commencer la préparation',
          icon: Icons.soup_kitchen_outlined,
          onPressed: isLoading ? null : () => transition(OrderStatus.preparing),
        ),
      ],
      OrderStatus.preparing => [
        NexaButton(
          label: 'Commande prête',
          icon: Icons.inventory_2_outlined,
          onPressed: isLoading
              ? null
              : () => transition(OrderStatus.readyForPickup),
        ),
      ],
      _ => const [],
    };
  }
}

class _StockSection extends ConsumerWidget {
  const _StockSection({required this.stock});

  final AsyncValue<List<StockItem>> stock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncValueView(
      value: stock,
      onRetry: () => ref.invalidate(merchantStockProvider),
      data: (items) => Column(
        children: [
          for (final item in items)
            NexaCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.productName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '${item.variantName} · ${item.stockReserved} réservé(s)',
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Retirer une unité',
                    onPressed: item.stockOnHand <= item.stockReserved
                        ? null
                        : () => _adjust(ref, item, item.stockOnHand - 1),
                    icon: const Icon(Icons.remove),
                  ),
                  Text('${item.stockOnHand}'),
                  IconButton(
                    tooltip: 'Ajouter une unité',
                    onPressed: () => _adjust(ref, item, item.stockOnHand + 1),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _adjust(WidgetRef ref, StockItem item, int value) {
    return ref
        .read(orderActionProvider.notifier)
        .adjustStock(variantId: item.variantId, stockOnHand: value);
  }
}
