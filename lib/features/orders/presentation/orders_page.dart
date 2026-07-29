import 'package:flutter/material.dart';

import '../../../core/presentation/nexa_empty_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const NexaPageScaffold(
      title: 'Commandes',
      body: NexaEmptyView(
        title: 'Aucune commande',
        message:
            'Les commandes apparaîtront ici après la mise en place du checkout.',
        icon: Icons.receipt_long_outlined,
      ),
    );
  }
}
