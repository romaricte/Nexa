import 'package:flutter/material.dart';

import '../theme/nexa_semantic_colors.dart';

enum NexaStatusTone { neutral, success, warning, info }

class NexaStatusBadge extends StatelessWidget {
  const NexaStatusBadge({
    required this.label,
    this.tone = NexaStatusTone.neutral,
    super.key,
  });

  final String label;
  final NexaStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semanticColors;
    final (background, foreground) = switch (tone) {
      NexaStatusTone.neutral => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
      NexaStatusTone.success => (semantic.success, semantic.onSuccess),
      NexaStatusTone.warning => (semantic.warning, semantic.onWarning),
      NexaStatusTone.info => (semantic.info, semantic.onInfo),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
