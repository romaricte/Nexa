import 'package:flutter/material.dart';

import '../../design_system/components/nexa_button.dart';
import '../../design_system/tokens/nexa_spacing.dart';

class NexaErrorView extends StatelessWidget {
  const NexaErrorView({
    this.title = 'Impossible de continuer',
    this.message = 'Une erreur est survenue. Réessayez dans un instant.',
    this.onRetry,
    this.diagnosticId,
    super.key,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String? diagnosticId;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      label: '$title. $message',
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: NexaSpacing.pagePadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: NexaSpacing.md),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: NexaSpacing.xs),
                Text(message, textAlign: TextAlign.center),
                if (diagnosticId != null) ...[
                  const SizedBox(height: NexaSpacing.xs),
                  Text(
                    'Référence : $diagnosticId',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                if (onRetry != null) ...[
                  const SizedBox(height: NexaSpacing.lg),
                  NexaButton(
                    label: 'Réessayer',
                    icon: Icons.refresh,
                    onPressed: onRetry,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
