import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/async_value_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_button.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/components/nexa_status_badge.dart';
import '../../../design_system/tokens/nexa_spacing.dart';
import '../../catalog/domain/catalog_models.dart';
import '../application/order_providers.dart';
import '../domain/order_models.dart';
import 'orders_page.dart';

class OrderDetailPage extends ConsumerWidget {
  const OrderDetailPage({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(orderProvider(orderId));
    return NexaPageScaffold(
      title: 'Détail de la commande',
      body: AsyncValueView(
        value: order,
        loadingLabel: 'Chargement de la commande…',
        onRetry: () => ref.invalidate(orderProvider(orderId)),
        data: (value) => _OrderDetails(order: value),
      ),
    );
  }
}

class _OrderDetails extends ConsumerWidget {
  const _OrderDetails({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final action = ref.watch(orderActionProvider);
    final canCancel = {
      OrderStatus.awaitingPayment,
      OrderStatus.confirmed,
    }.contains(order.status);
    return ListView(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.publicNumber,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(order.shopName),
                ],
              ),
            ),
            NexaStatusBadge(
              label: order.status.label,
              tone: orderStatusTone(order.status),
            ),
          ],
        ),
        if (order.hasActiveReservation) ...[
          const SizedBox(height: NexaSpacing.md),
          Material(
            color: Theme.of(context).colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(NexaSpacing.md),
              child: Text(
                'Stock réservé jusqu’à '
                '${_dateTime(order.reservationExpiresAt)}.',
              ),
            ),
          ),
        ],
        const SizedBox(height: NexaSpacing.lg),
        NexaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Articles', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: NexaSpacing.sm),
              for (final line in order.lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: NexaSpacing.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${line.quantity} × ${line.productName} '
                          '(${line.variantName})',
                        ),
                      ),
                      Text(line.lineTotalMinor.asXaf),
                    ],
                  ),
                ),
              const Divider(),
              Row(
                children: [
                  Text('Total', style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  Text(
                    order.totals.totalMinor.asXaf,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: NexaSpacing.md),
        NexaCard(
          child: Row(
            children: [
              Icon(
                order.payment?.status == PaymentStatus.captured
                    ? Icons.verified_outlined
                    : Icons.payments_outlined,
              ),
              const SizedBox(width: NexaSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Paiement',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(order.payment?.status.label ?? 'À effectuer'),
                    if (order.payment?.failureReason case final reason?)
                      Text(reason),
                  ],
                ),
              ),
              if (order.status == OrderStatus.awaitingPayment)
                NexaButton(
                  label: 'Payer',
                  onPressed: () => context.go('/orders/${order.id}/payment'),
                ),
            ],
          ),
        ),
        const SizedBox(height: NexaSpacing.md),
        NexaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Réception', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: NexaSpacing.sm),
              Text(
                order.fulfillmentType == FulfillmentType.delivery
                    ? 'Livraison'
                    : 'Retrait en boutique',
              ),
              if (order.formattedAddress != null) ...[
                const SizedBox(height: NexaSpacing.xs),
                Text(
                  '${order.addressLabel ?? 'Adresse'} — '
                  '${order.formattedAddress}',
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: NexaSpacing.lg),
        Text('Chronologie', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: NexaSpacing.sm),
        for (var index = 0; index < order.events.length; index++)
          _TimelineEvent(
            event: order.events[index],
            isLast: index == order.events.length - 1,
          ),
        if (canCancel) ...[
          const SizedBox(height: NexaSpacing.lg),
          NexaButton(
            label: action.isLoading ? 'Annulation…' : 'Annuler la commande',
            style: NexaButtonStyle.secondary,
            expand: true,
            onPressed: action.isLoading ? null : () => _cancel(context, ref),
          ),
        ],
      ],
    );
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Annuler la commande ?'),
        content: const Text(
          'La réservation de stock sera libérée. Cette action sera ajoutée '
          'à la chronologie.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Conserver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref
          .read(orderActionProvider.notifier)
          .transition(
            order: order,
            target: OrderStatus.cancelled,
            reason: 'Annulation demandée par le client',
          );
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }
}

class _TimelineEvent extends StatelessWidget {
  const _TimelineEvent({required this.event, required this.isLast});

  final OrderStatusEvent event;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: NexaSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.toStatus.label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text('${_dateTime(event.createdAt)} · ${event.actorLabel}'),
                  if (event.reason != null) Text(event.reason!),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _dateTime(DateTime value) {
  final local = value.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/'
      '${local.year} à '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}
