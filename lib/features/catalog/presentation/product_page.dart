import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/presentation/async_value_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_button.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/components/nexa_status_badge.dart';
import '../../../design_system/tokens/nexa_spacing.dart';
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

  @override
  Widget build(BuildContext context) {
    final product = ref.watch(productProvider(widget.productId));
    final preferences = ref.watch(searchPreferencesProvider);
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
          onVariantSelected: (id) => setState(() => _selectedVariantId = id),
        ),
      ),
    );
  }
}

class _ProductDetails extends StatelessWidget {
  const _ProductDetails({
    required this.snapshot,
    required this.selectedVariantId,
    required this.onVariantSelected,
  });

  final CatalogSnapshot<Product> snapshot;
  final String? selectedVariantId;
  final ValueChanged<String> onVariantSelected;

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
          const SizedBox(height: NexaSpacing.md),
          SizedBox(
            width: double.infinity,
            child: NexaButton(
              label: selectedVariant == null
                  ? 'Produit indisponible'
                  : 'Ajouter au panier',
              icon: Icons.shopping_bag_outlined,
              onPressed: null,
            ),
          ),
          const SizedBox(height: NexaSpacing.sm),
          const Text(
            'Le bouton est volontairement désactivé : le panier '
            'mono-boutique sera construit au Sprint 5.',
          ),
        ],
      ),
    );
  }
}
