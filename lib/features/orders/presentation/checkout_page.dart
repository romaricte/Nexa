import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/nexa_error_view.dart';
import '../../../core/presentation/nexa_loading_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_button.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/tokens/nexa_spacing.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/domain/user_profile.dart';
import '../application/order_providers.dart';
import '../domain/order_models.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(ref.read(checkoutProvider.notifier).initialize);
  }

  @override
  Widget build(BuildContext context) {
    final checkout = ref.watch(checkoutProvider);
    final addresses = ref.watch(addressesProvider);
    return NexaPageScaffold(
      title: 'Validation',
      body: ListView(
        children: [
          Text(
            'Mode de réception',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: NexaSpacing.sm),
          SegmentedButton<FulfillmentType>(
            segments: const [
              ButtonSegment(
                value: FulfillmentType.pickup,
                icon: Icon(Icons.storefront_outlined),
                label: Text('Retrait'),
              ),
              ButtonSegment(
                value: FulfillmentType.delivery,
                icon: Icon(Icons.delivery_dining_outlined),
                label: Text('Livraison'),
              ),
            ],
            selected: {checkout.fulfillmentType},
            onSelectionChanged: checkout.isSubmitting
                ? null
                : (selection) => ref
                      .read(checkoutProvider.notifier)
                      .selectFulfillment(selection.single),
          ),
          if (checkout.fulfillmentType == FulfillmentType.delivery) ...[
            const SizedBox(height: NexaSpacing.xl),
            Text(
              'Adresse de livraison',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: NexaSpacing.sm),
            _AddressSelector(
              addresses: addresses,
              selectedId: checkout.selectedAddressId,
              onSelected: ref.read(checkoutProvider.notifier).selectAddress,
            ),
          ],
          const SizedBox(height: NexaSpacing.xl),
          if (checkout.isQuoting)
            const SizedBox(
              height: 220,
              child: NexaLoadingView(label: 'Calcul du devis serveur…'),
            )
          else if (checkout.error != null)
            NexaErrorView(
              title: 'Devis indisponible',
              message: checkout.error.toString(),
              onRetry: ref.read(checkoutProvider.notifier).refreshQuote,
            )
          else if (checkout.quote case final quote?)
            _QuoteSummary(
              quote: quote,
              isSubmitting: checkout.isSubmitting,
              onRefresh: ref.read(checkoutProvider.notifier).refreshQuote,
              onSubmit: () => _submit(context),
            )
          else
            const NexaCard(
              child: Text(
                'Choisissez une adresse pour calculer le devis de livraison.',
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _submit(BuildContext context) async {
    try {
      final order = await ref.read(checkoutProvider.notifier).placeOrder();
      if (context.mounted) context.go('/orders/${order.id}/payment');
    } on Object catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}

class _AddressSelector extends StatelessWidget {
  const _AddressSelector({
    required this.addresses,
    required this.selectedId,
    required this.onSelected,
  });

  final AsyncValue<List<UserAddress>> addresses;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return switch (addresses) {
      AsyncData(:final value) when value.isEmpty => NexaCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ajoutez une adresse dans votre profil avant de choisir la '
              'livraison.',
            ),
            const SizedBox(height: NexaSpacing.sm),
            NexaButton(
              label: 'Gérer mes adresses',
              style: NexaButtonStyle.secondary,
              onPressed: () => context.go('/profile'),
            ),
          ],
        ),
      ),
      AsyncData(:final value) => RadioGroup<String>(
        groupValue: selectedId,
        onChanged: (id) {
          if (id != null) onSelected(id);
        },
        child: Column(
          children: [
            for (final address in value)
              Padding(
                padding: const EdgeInsets.only(bottom: NexaSpacing.sm),
                child: NexaCard(
                  onTap: () => onSelected(address.id),
                  child: RadioListTile<String>(
                    value: address.id,
                    contentPadding: EdgeInsets.zero,
                    title: Text(address.label),
                    subtitle: Text(address.formattedAddress),
                  ),
                ),
              ),
          ],
        ),
      ),
      AsyncError(:final error) => Text(error.toString()),
      _ => const LinearProgressIndicator(),
    };
  }
}

class _QuoteSummary extends StatelessWidget {
  const _QuoteSummary({
    required this.quote,
    required this.isSubmitting,
    required this.onRefresh,
    required this.onSubmit,
  });

  final CheckoutQuote quote;
  final bool isSubmitting;
  final VoidCallback onRefresh;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final totals = quote.totals;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Devis final',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'Recalculer le devis',
              onPressed: isSubmitting ? null : onRefresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: NexaSpacing.sm),
        if (quote.conflicts.isNotEmpty) ...[
          Material(
            color: Theme.of(context).colorScheme.errorContainer,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(NexaSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Prix ou stock modifié',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final conflict in quote.conflicts)
                    Text('• ${conflict.message}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: NexaSpacing.md),
        ],
        NexaCard(
          child: Column(
            children: [
              for (final item in quote.cart.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: NexaSpacing.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.quantity} × ${item.product.name} '
                          '(${item.variant.name})',
                        ),
                      ),
                      Text(item.lineTotalMinor.asXaf),
                    ],
                  ),
                ),
              const Divider(),
              _QuoteAmount(label: 'Sous-total', amount: totals.subtotalMinor),
              _QuoteAmount(
                label: 'Frais de service',
                amount: totals.serviceFeeMinor,
              ),
              _QuoteAmount(label: 'Livraison', amount: totals.deliveryFeeMinor),
              const Divider(),
              _QuoteAmount(
                label: 'Total',
                amount: totals.totalMinor,
                emphasized: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: NexaSpacing.md),
        Text(
          'Devis valable jusqu’à ${_time(quote.expiresAt)}. '
          'La confirmation réservera le stock pendant 15 minutes.',
        ),
        const SizedBox(height: NexaSpacing.lg),
        NexaButton(
          label: isSubmitting
              ? 'Création en cours…'
              : 'Continuer vers le paiement',
          icon: Icons.lock_outline,
          expand: true,
          onPressed: quote.canSubmit && !isSubmitting ? onSubmit : null,
        ),
      ],
    );
  }

  String _time(DateTime value) {
    final local = value.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}

class _QuoteAmount extends StatelessWidget {
  const _QuoteAmount({
    required this.label,
    required this.amount,
    this.emphasized = false,
  });

  final String label;
  final int amount;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = emphasized
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: NexaSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(amount.asXaf, style: style),
        ],
      ),
    );
  }
}
