import 'package:flutter/material.dart';

import '../tokens/nexa_radii.dart';
import '../tokens/nexa_spacing.dart';

class NexaCard extends StatelessWidget {
  const NexaCard({
    required this.child,
    this.padding = NexaSpacing.cardPadding,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: NexaRadii.largeBorder,
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
