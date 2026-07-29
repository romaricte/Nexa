import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/presentation/async_value_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_button.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/components/nexa_status_badge.dart';
import '../../../design_system/tokens/nexa_spacing.dart';
import '../../cart/application/cart_providers.dart';
import '../../cart/domain/cart_models.dart';
import '../../search/application/search_providers.dart';
import '../application/catalog_providers.dart';
import '../domain/catalog_models.dart';
import 'catalog_artwork.dart';

class ProductPage extends ConsumerStatefulWidget {
  const ProductPage({required this.productId, super.key});

  final String productId;

  @override
  ConsumerState<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends ConsumerState<ProductPage> {
  String? _selectedVariantId;
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final product = ref.watch(productProvider(widget.productId));
    final preferences = ref.watch(searchPreferencesProvider);
    final cart = ref.watch(cartProvider);
    final isFavorite = preferences.value?.isFavorite(widget.productId) ?? false;
    return NexaPageScaffold(
      title: 'Détail du produit',
      actions: [
        IconButton(
          tooltip: isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
          onPressed: preferences.isLoading
              ? null
              : () => ref
                    .read(searchPreferencesProvider.notifier)
                    .toggleFavorite(widget.productId),
          icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
        ),
      ],
      body: AsyncValueView(
        value: product,
        onRetry: () => ref.invalidate(productProvider(widget.productId)),
        data: (snapshot) => _ProductDetails(
          snapshot: snapshot,
          selectedVariantId: _selectedVariantId,
          quantity: _quantity,
          isAdding: cart.isLoading,
          onVariantSelected: (id) => setState(() {
            _selectedVariantId = id;
            _quantity = 1;
          }),
          onQuantityChanged: (quantity) => setState(() => _quantity = quantity),
          onAdd: (variant) =>
              _addToCart(context, snapshot.data, variant, _quantity),
        ),
      ),
    );
  }

  Future<void> _addToCart(
    BuildContext context,
    Product product,
    ProductVariant variant,
    int quantity, {
    bool replaceDifferentShop = false,
  }) async {
    try {
      await ref
          .read(cartProvider.notifier)
          .addItem(
            product: product,
            variant: variant,
            quantity: quantity,
            replaceDifferentShop: replaceDifferentShop,
          );
    } on CartShopConflict catch (conflict) {
      if (!context.mounted) return;
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Changer de boutique ?'),
          content: Text(
            'Votre panier contient des produits de '
            '${conflict.currentShopName}. Pour ajouter un produit de '
            '${conflict.requestedShopName}, il faut vider le panier actuel.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Conserver mon panier'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Vider et remplacer'),
            ),
          ],
        ),
      );
      if (replace == true && context.mounted) {
        await _addToCart(
          context,
          product,
          variant,
          quantity,
          replaceDifferentShop: true,
        );
      }
    } on CartQuantityFailure catch (failure) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }
}

class _ProductDetails extends StatelessWidget {
  const _ProductDetails({
    required this.snapshot,
    required this.selectedVariantId,
    required this.quantity,
    required this.isAdding,
    required this.onVariantSelected,
    required this.onQuantityChanged,
    required this.onAdd,
  });

  final CatalogSnapshot<Product> snapshot;
  final String? selectedVariantId;
  final int quantity;
  final bool isAdding;
  final ValueChanged<String> onVariantSelected;
  final ValueChanged<int> onQuantityChanged;
  final ValueChanged<ProductVariant> onAdd;

  @override
  Widget build(BuildContext context) {
    final product = snapshot.data;
    final available = product.availableVariants.toList();
    final selected = available.where(
      (variant) => variant.id == selectedVariantId,
    );
    final selectedVariant = selected.isEmpty
        ? (available.isEmpty ? null : available.first)
        : selected.first;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CatalogArtwork(
            icon: Icons.inventory_2_outlined,
            imageUrl: product.imageUrl,
            height: 260,
          ),
          const SizedBox(height: NexaSpacing.lg),
          Wrap(
            spacing: NexaSpacing.sm,
            runSpacing: NexaSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                product.name,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              NexaStatusBadge(
                label: product.isAvailable ? 'En stock' : 'Indisponible',
                tone: product.isAvailable
                    ? NexaStatusTone.success
                    : NexaStatusTone.warning,
              ),
              if (snapshot.isStale)
                const NexaStatusBadge(
                  label: 'Donnée hors-ligne',
                  tone: NexaStatusTone.warning,
                ),
            ],
          ),
          const SizedBox(height: NexaSpacing.sm),
          Text(product.description),
          const SizedBox(height: NexaSpacing.xl),
          Text(
            'Choisir une variante',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: NexaSpacing.sm),
          ...product.variants.map(
            (variant) => Padding(
              padding: const EdgeInsets.only(bottom: NexaSpacing.sm),
              child: NexaCard(
                onTap: variant.isAvailable
                    ? () => onVariantSelected(variant.id)
                    : null,
                child: RadioGroup<String>(
                  groupValue: selectedVariant?.id,
                  onChanged: (id) {
                    if (id != null) onVariantSelected(id);
                  },
                  child: RadioListTile<String>(
                    value: variant.id,
                    enabled: variant.isAvailable,
                    contentPadding: EdgeInsets.zero,
                    title: Text(variant.name),
                    subtitle: Text(
                      variant.isAvailable
                          ? '${variant.stockAvailable} disponible(s)'
                          : 'Rupture de stock',
                    ),
                    secondary: Text(
                      variant.priceMinor.asXaf,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (selectedVariant != null) ...[
            const SizedBox(height: NexaSpacing.md),
            Row(
              children: [
                Text(
                  'Quantité',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Retirer une unité',
                  onPressed: quantity > 1
                      ? () => onQuantityChanged(quantity - 1)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '$quantity',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  tooltip: 'Ajouter une unité',
                  onPressed: quantity < selectedVariant.stockAvailable
                      ? () => onQuantityChanged(quantity + 1)
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ],
          const SizedBox(height: NexaSpacing.md),
          SizedBox(
            width: double.infinity,
            child: NexaButton(
              label: selectedVariant == null
                  ? 'Produit indisponible'
                  : isAdding
                  ? 'Ajout en cours…'
                  : 'Ajouter au panier',
              icon: Icons.shopping_bag_outlined,
              onPressed: selectedVariant == null || isAdding
                  ? null
                  : () => onAdd(selectedVariant),
            ),
          ),
        ],
      ),
    );
  }
}
