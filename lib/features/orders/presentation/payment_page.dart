import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/async_value_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_button.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/tokens/nexa_spacing.dart';
import '../../catalog/domain/catalog_models.dart';
import '../application/order_providers.dart';
import '../domain/order_models.dart';

class PaymentPage extends ConsumerStatefulWidget {
  const PaymentPage({required this.orderId, super.key});

  final String orderId;

  @override
  ConsumerState<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends ConsumerState<PaymentPage> {
  PaymentScenario _scenario = PaymentScenario.success;
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    final order = ref.watch(orderProvider(widget.orderId));
    return NexaPageScaffold(
      title: 'Paiement simulé',
      body: AsyncValueView(
        value: order,
        onRetry: () => ref.invalidate(orderProvider(widget.orderId)),
        data: (value) {
          if (value.status != OrderStatus.awaitingPayment) {
            return _CompletedPayment(order: value);
          }
          return ListView(
            children: [
              NexaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value.publicNumber,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: NexaSpacing.xs),
                    Text(value.shopName),
                    const Divider(),
                    Row(
                      children: [
                        const Expanded(child: Text('Montant à payer')),
                        Text(
                          value.totals.totalMinor.asXaf,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: NexaSpacing.lg),
              Text(
                'Scénario de test',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: NexaSpacing.sm),
              SegmentedButton<PaymentScenario>(
                key: const Key('payment-scenario'),
                showSelectedIcon: false,
                segments: [
                  for (final scenario in PaymentScenario.values)
                    ButtonSegment(value: scenario, label: Text(scenario.label)),
                ],
                selected: {_scenario},
                onSelectionChanged: _isSubmitting
                    ? null
                    : (selection) =>
                          setState(() => _scenario = selection.single),
              ),
              const SizedBox(height: NexaSpacing.md),
              const NexaCard(
                child: Text(
                  'Aucune donnée bancaire n’est demandée. Ce simulateur '
                  'valide les états métier avant le branchement d’un '
                  'prestataire réel.',
                ),
              ),
              const SizedBox(height: NexaSpacing.xl),
              NexaButton(
                key: const Key('simulate-payment'),
                label: _isSubmitting ? 'Traitement…' : 'Lancer le paiement',
                icon: Icons.lock_outline,
                expand: true,
                onPressed: _isSubmitting ? null : () => _pay(value),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _pay(Order order) async {
    setState(() => _isSubmitting = true);
    try {
      final updated = await ref
          .read(orderRepositoryProvider)
          .simulatePayment(
            orderId: order.id,
            scenario: _scenario,
            idempotencyKey: 'payment-${order.id}',
          );
      ref
        ..invalidate(orderProvider(order.id))
        ..invalidate(ordersProvider)
        ..invalidate(merchantOrdersProvider);
      if (mounted) context.go('/orders/${updated.id}');
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}

class _CompletedPayment extends StatelessWidget {
  const _CompletedPayment({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: NexaCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              order.payment?.status == PaymentStatus.captured
                  ? Icons.check_circle_outline
                  : Icons.error_outline,
              size: 48,
            ),
            const SizedBox(height: NexaSpacing.md),
            Text(
              order.payment?.status.label ?? order.status.label,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: NexaSpacing.md),
            NexaButton(
              label: 'Voir la commande',
              onPressed: () => context.go('/orders/${order.id}'),
            ),
          ],
        ),
      ),
    );
  }
}
