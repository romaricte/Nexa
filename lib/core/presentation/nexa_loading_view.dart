import 'package:flutter/material.dart';

import '../../design_system/tokens/nexa_spacing.dart';

class NexaLoadingView extends StatelessWidget {
  const NexaLoadingView({this.label = 'Chargement…', super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      label: label,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: NexaSpacing.md),
            Text(label),
          ],
        ),
      ),
    );
  }
}
