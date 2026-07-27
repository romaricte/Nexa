import 'package:flutter/material.dart';

import '../../../core/presentation/nexa_empty_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/tokens/nexa_spacing.dart';

class SearchPage extends StatelessWidget {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return NexaPageScaffold(
      title: 'Recherche',
      body: Column(
        children: [
          const TextField(
            decoration: InputDecoration(
              hintText: 'Produit ou boutique',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: NexaSpacing.lg),
          Expanded(
            child: NexaEmptyView(
              title: 'Commencez une recherche',
              message:
                  'Le catalogue sera connecté au Sprint 3. Cet écran valide '
                  'déjà les états vides du design system.',
              icon: Icons.manage_search,
              actionLabel: 'Découvrir les catégories',
              onAction: () {},
            ),
          ),
        ],
      ),
    );
  }
}
