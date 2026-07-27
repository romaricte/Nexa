import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/config/app_config.dart';
import '../../../app/theme/theme_controller.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/tokens/nexa_spacing.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeControllerProvider);
    final config = ref.watch(appConfigProvider);

    return NexaPageScaffold(
      title: 'Profil',
      body: ListView(
        children: [
          NexaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Apparence',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: NexaSpacing.md),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.settings_suggest_outlined),
                      label: Text('Système'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_outlined),
                      label: Text('Clair'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_outlined),
                      label: Text('Sombre'),
                    ),
                  ],
                  selected: {themeMode},
                  onSelectionChanged: (selection) {
                    final controller = ref.read(
                      themeControllerProvider.notifier,
                    );
                    switch (selection.single) {
                      case ThemeMode.system:
                        controller.useSystemTheme();
                      case ThemeMode.light:
                        controller.useLightTheme();
                      case ThemeMode.dark:
                        controller.useDarkTheme();
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: NexaSpacing.md),
          NexaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Configuration',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: NexaSpacing.sm),
                Text('Environnement : ${config.label}'),
                Text('API : ${config.apiBaseUrl}'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
