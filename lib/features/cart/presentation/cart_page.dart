import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/async_value_view.dart';
import '../../../core/presentation/nexa_empty_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_button.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/components/nexa_status_badge.dart';
import '../../../design_system/tokens/nexa_spacing.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../catalog/presentation/catalog_artwork.dart';
import '../application/cart_providers.dart';
import '../domain/cart_models.dart';

class CartPage extends ConsumerWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    return NexaPageScaffold(
      title: 'Panier',
      actions: [
        if (cart.value?.isEmpty == false)
          IconButton(
            tooltip: 'Synchroniser le panier',
            onPressed: cart.isLoading
                ? null
                : ref.read(cartProvider.notifier).synchronize,
            icon: const Icon(Icons.sync),
          ),
        if (cart.value?.isEmpty == false)
          IconButton(
            tooltip: 'Vider le panier',
            onPressed: cart.isLoading
                ? null
                : () => _confirmClear(context, ref),
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
      ],
      body: AsyncValueView(
        value: cart,
        loadingLabel: 'Chargement du panier…',
        onRetry: () => ref.invalidate(cartProvider),
        data: (value) => _CartContent(cart: value),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vider le panier ?'),
        content: const Text('Tous les produits seront retirés du panier.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Conserver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Vider'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(cartProvider.notifier).clear();
    }
  }
}

class _CartContent extends ConsumerWidget {
  const _CartContent({required this.cart});

  final Cart cart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (cart.isEmpty) {
      return NexaEmptyView(
        title: 'Votre panier est vide',
        message:
            'Ajoutez une variante depuis une fiche produit pour commencer.',
        icon: Icons.shopping_bag_outlined,
        actionLabel: 'Découvrir les boutiques',
        onAction: () => context.go('/'),
      );
    }

    return ListView(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cart.shopName ?? 'Boutique',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text(
                    '${cart.itemCount} article${cart.itemCount > 1 ? 's' : ''}',
                  ),
                ],
              ),
            ),
            _SyncBadge(status: cart.syncStatus),
          ],
        ),
        if (cart.conflicts.isNotEmpty) ...[
          const SizedBox(height: NexaSpacing.md),
          _ConflictPanel(conflicts: cart.conflicts),
        ],
        const SizedBox(height: NexaSpacing.lg),
        for (final item in cart.items) ...[
          _CartItemCard(item: item),
          const SizedBox(height: NexaSpacing.sm),
        ],
        const SizedBox(height: NexaSpacing.md),
        _CartTotalsCard(cart: cart),
        const SizedBox(height: NexaSpacing.lg),
        NexaButton(
          label: 'Continuer vers le checkout',
          icon: Icons.arrow_forward,
          expand: true,
          onPressed:
              cart.conflicts.isEmpty &&
                  cart.syncStatus != CartSyncStatus.conflict
              ? () => context.go('/checkout')
              : null,
        ),
        if (cart.conflicts.isNotEmpty ||
            cart.syncStatus == CartSyncStatus.conflict) ...[
          const SizedBox(height: NexaSpacing.sm),
          const Text(
            'Synchronisez ou ajustez les quantités avant de continuer.',
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

class _CartItemCard extends ConsumerWidget {
  const _CartItemCard({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(cartProvider).isLoading;
    return NexaCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: CatalogArtwork(
              icon: Icons.inventory_2_outlined,
              imageUrl: item.product.imageUrl,
              height: 84,
            ),
          ),
          const SizedBox(width: NexaSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(item.variant.name),
                const SizedBox(height: NexaSpacing.sm),
                Text(
                  item.lineTotalMinor.asXaf,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
          ),
          Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Retirer une unité',
                    onPressed: busy
                        ? null
                        : () => ref
                              .read(cartProvider.notifier)
                              .setQuantity(item.variant.id, item.quantity - 1),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    '${item.quantity}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  IconButton(
                    tooltip: 'Ajouter une unité',
                    onPressed:
                        busy || item.quantity >= item.variant.stockAvailable
                        ? null
                        : () => ref
                              .read(cartProvider.notifier)
                              .setQuantity(item.variant.id, item.quantity + 1),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () => ref
                          .read(cartProvider.notifier)
                          .removeItem(item.variant.id),
                child: const Text('Retirer'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CartTotalsCard extends StatelessWidget {
  const _CartTotalsCard({required this.cart});

  final Cart cart;

  @override
  Widget build(BuildContext context) {
    final totals = cart.totals;
    return NexaCard(
      child: Column(
        children: [
          _AmountRow(label: 'Sous-total', amount: totals.subtotalMinor),
          const SizedBox(height: NexaSpacing.sm),
          _AmountRow(
            label: 'Frais de service estimés',
            amount: totals.serviceFeeMinor,
          ),
          const Divider(height: NexaSpacing.xl),
          _AmountRow(
            label: 'Total prévisionnel',
            amount: totals.estimatedTotalMinor,
            emphasized: true,
          ),
          const SizedBox(height: NexaSpacing.sm),
          const Text(
            'Les frais de livraison et les disponibilités seront validés '
            'au checkout.',
          ),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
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
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(amount.asXaf, style: style),
      ],
    );
  }
}

class _ConflictPanel extends StatelessWidget {
  const _ConflictPanel({required this.conflicts});

  final List<CartConflict> conflicts;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(NexaSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Le panier doit être vérifié',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: NexaSpacing.xs),
            for (final conflict in conflicts) Text('• ${conflict.message}'),
          ],
        ),
      ),
    );
  }
}

class _SyncBadge extends StatelessWidget {
  const _SyncBadge({required this.status});

  final CartSyncStatus status;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      CartSyncStatus.synced => const NexaStatusBadge(
        label: 'Synchronisé',
        tone: NexaStatusTone.success,
      ),
      CartSyncStatus.pending => const NexaStatusBadge(
        label: 'À synchroniser',
        tone: NexaStatusTone.warning,
      ),
      CartSyncStatus.conflict => const NexaStatusBadge(
        label: 'Conflit',
        tone: NexaStatusTone.warning,
      ),
      CartSyncStatus.localOnly => const NexaStatusBadge(
        label: 'Enregistré localement',
        tone: NexaStatusTone.info,
      ),
    };
  }
}
