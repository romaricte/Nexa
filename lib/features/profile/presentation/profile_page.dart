import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/config/app_config.dart';
import '../../../app/theme/theme_controller.dart';
import '../../../core/presentation/nexa_error_view.dart';
import '../../../core/presentation/nexa_loading_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_button.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/components/nexa_status_badge.dart';
import '../../../design_system/tokens/nexa_spacing.dart';
import '../../auth/application/auth_providers.dart';
import '../application/profile_providers.dart';
import '../domain/user_profile.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(authUserProvider);
    final profile = ref.watch(profileProvider);
    final addresses = ref.watch(addressesProvider);
    final action = ref.watch(profileControllerProvider);
    final config = ref.watch(appConfigProvider);

    return NexaPageScaffold(
      title: 'Profil',
      actions: [
        IconButton(
          tooltip: 'Se déconnecter',
          onPressed: action.isLoading
              ? null
              : () => _runAction(
                  context,
                  ref.read(authControllerProvider.notifier).signOut,
                ),
          icon: const Icon(Icons.logout),
        ),
        const SizedBox(width: NexaSpacing.xs),
      ],
      body: switch (authUser) {
        AsyncData(:final value) when value != null => RefreshIndicator(
          onRefresh: () async {
            ref
              ..invalidate(profileProvider)
              ..invalidate(addressesProvider);
            await Future.wait([
              ref.read(profileProvider.future),
              ref.read(addressesProvider.future),
            ]);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              switch (profile) {
                AsyncData(:final value) => _ProfileHeader(
                  profile: value,
                  isBusy: action.isLoading,
                  onEdit: () => _showEditProfile(context, ref, value),
                  onAvatar: () => _pickAvatar(context, ref),
                ),
                AsyncError(:final error) => NexaErrorView(
                  message: error.toString(),
                  onRetry: () => ref.invalidate(profileProvider),
                ),
                _ => const SizedBox(
                  height: 220,
                  child: NexaLoadingView(label: 'Chargement du profil…'),
                ),
              },
              const SizedBox(height: NexaSpacing.md),
              _AddressesCard(
                addresses: addresses,
                isBusy: action.isLoading,
                onAdd: () => _showAddAddress(context, ref),
                onDelete: (address) => _deleteAddress(context, ref, address),
              ),
              const SizedBox(height: NexaSpacing.md),
              const _AppearanceCard(),
              const SizedBox(height: NexaSpacing.md),
              NexaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mode de données',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: NexaSpacing.sm),
                    NexaStatusBadge(
                      label: config.hasSupabaseConfig
                          ? 'Supabase connecté'
                          : 'Démonstration locale',
                      tone: config.hasSupabaseConfig
                          ? NexaStatusTone.success
                          : NexaStatusTone.info,
                    ),
                    const SizedBox(height: NexaSpacing.sm),
                    Text('Environnement : ${config.label}'),
                  ],
                ),
              ),
              const SizedBox(height: NexaSpacing.md),
              NexaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Espaces professionnels',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: NexaSpacing.sm),
                    const Text(
                      'Testez les parcours commerçant et livreur dans '
                      'l’environnement de démonstration.',
                    ),
                    const SizedBox(height: NexaSpacing.md),
                    Wrap(
                      spacing: NexaSpacing.sm,
                      runSpacing: NexaSpacing.sm,
                      children: [
                        NexaButton(
                          label: 'Espace commerçant',
                          icon: Icons.storefront_outlined,
                          onPressed: () => context.go('/merchant'),
                        ),
                        NexaButton(
                          label: 'Espace livreur',
                          icon: Icons.delivery_dining_outlined,
                          style: NexaButtonStyle.secondary,
                          onPressed: () => context.go('/courier'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        AsyncError(:final error) => NexaErrorView(message: error.toString()),
        _ => const NexaLoadingView(label: 'Vérification de la session…'),
      },
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.profile,
    required this.isBusy,
    required this.onEdit,
    required this.onAvatar,
  });

  final UserProfile profile;
  final bool isBusy;
  final VoidCallback onEdit;
  final VoidCallback onAvatar;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = profile.avatarUrl;
    final canLoadAvatar =
        avatarUrl != null &&
        (avatarUrl.startsWith('https://') || avatarUrl.startsWith('http://'));

    return NexaCard(
      child: Column(
        children: [
          CircleAvatar(
            radius: 42,
            backgroundImage: canLoadAvatar ? NetworkImage(avatarUrl) : null,
            child: canLoadAvatar
                ? null
                : Text(
                    profile.displayName.characters.first.toUpperCase(),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
          ),
          const SizedBox(height: NexaSpacing.md),
          Text(
            profile.displayName,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          Text(profile.email, textAlign: TextAlign.center),
          if (profile.phone != null) Text(profile.phone!),
          const SizedBox(height: NexaSpacing.lg),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: NexaSpacing.sm,
            runSpacing: NexaSpacing.sm,
            children: [
              NexaButton(
                label: 'Modifier',
                icon: Icons.edit_outlined,
                style: NexaButtonStyle.secondary,
                onPressed: isBusy ? null : onEdit,
              ),
              NexaButton(
                label: 'Changer la photo',
                icon: Icons.add_a_photo_outlined,
                onPressed: isBusy ? null : onAvatar,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddressesCard extends StatelessWidget {
  const _AddressesCard({
    required this.addresses,
    required this.isBusy,
    required this.onAdd,
    required this.onDelete,
  });

  final AsyncValue<List<UserAddress>> addresses;
  final bool isBusy;
  final VoidCallback onAdd;
  final ValueChanged<UserAddress> onDelete;

  @override
  Widget build(BuildContext context) {
    return NexaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Adresses',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: 'Ajouter une adresse',
                onPressed: isBusy ? null : onAdd,
                icon: const Icon(Icons.add_location_alt_outlined),
              ),
            ],
          ),
          const SizedBox(height: NexaSpacing.sm),
          switch (addresses) {
            AsyncData(:final value) when value.isEmpty => const Text(
              'Aucune adresse enregistrée.',
            ),
            AsyncData(:final value) => Column(
              children: [
                for (final address in value)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      address.isDefault
                          ? Icons.home
                          : Icons.location_on_outlined,
                    ),
                    title: Row(
                      children: [
                        Flexible(child: Text(address.label)),
                        if (address.isDefault) ...[
                          const SizedBox(width: NexaSpacing.xs),
                          const NexaStatusBadge(label: 'Par défaut'),
                        ],
                      ],
                    ),
                    subtitle: Text(address.formattedAddress),
                    trailing: IconButton(
                      tooltip: 'Supprimer ${address.label}',
                      onPressed: isBusy ? null : () => onDelete(address),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
              ],
            ),
            AsyncError(:final error) => Text(
              error.toString(),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            _ => const LinearProgressIndicator(),
          },
        ],
      ),
    );
  }
}

class _AppearanceCard extends ConsumerWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeControllerProvider);
    return NexaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Apparence', style: Theme.of(context).textTheme.titleLarge),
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
              final controller = ref.read(themeControllerProvider.notifier);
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
    );
  }
}

Future<void> _showEditProfile(
  BuildContext context,
  WidgetRef ref,
  UserProfile profile,
) async {
  final nameController = TextEditingController(text: profile.displayName);
  final phoneController = TextEditingController(text: profile.phone);
  try {
    final result = await showDialog<(String, String?)>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifier le profil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nom affiché'),
            ),
            const SizedBox(height: NexaSpacing.md),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Téléphone'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.length >= 2) {
                Navigator.pop(context, (name, phoneController.text.trim()));
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    if (result == null || !context.mounted) {
      return;
    }
    await _runAction(
      context,
      () => ref
          .read(profileControllerProvider.notifier)
          .updateProfile(displayName: result.$1, phone: result.$2),
    );
  } finally {
    nameController.dispose();
    phoneController.dispose();
  }
}

Future<void> _showAddAddress(BuildContext context, WidgetRef ref) async {
  final labelController = TextEditingController();
  final addressController = TextEditingController();
  var isDefault = false;
  try {
    final result = await showDialog<(String, String, bool)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Ajouter une adresse'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nom',
                  hintText: 'Maison, bureau…',
                ),
              ),
              const SizedBox(height: NexaSpacing.md),
              TextField(
                controller: addressController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Adresse complète',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Adresse par défaut'),
                value: isDefault,
                onChanged: (value) => setState(() => isDefault = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                final label = labelController.text.trim();
                final address = addressController.text.trim();
                if (label.isNotEmpty && address.length >= 5) {
                  Navigator.pop(context, (label, address, isDefault));
                }
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
    if (result == null || !context.mounted) {
      return;
    }
    await _runAction(
      context,
      () => ref
          .read(profileControllerProvider.notifier)
          .addAddress(
            label: result.$1,
            formattedAddress: result.$2,
            isDefault: result.$3,
          ),
    );
  } finally {
    labelController.dispose();
    addressController.dispose();
  }
}

Future<void> _deleteAddress(
  BuildContext context,
  WidgetRef ref,
  UserAddress address,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Supprimer cette adresse ?'),
      content: Text('${address.label} — ${address.formattedAddress}'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Supprimer'),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) {
    await _runAction(
      context,
      () => ref
          .read(profileControllerProvider.notifier)
          .deleteAddress(address.id),
    );
  }
}

Future<void> _pickAvatar(BuildContext context, WidgetRef ref) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choisir dans la photothèque'),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Prendre une photo'),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) {
    return;
  }

  final image = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1200,
    imageQuality: 82,
    requestFullMetadata: false,
  );
  if (image == null || !context.mounted) {
    return;
  }
  final bytes = await image.readAsBytes();
  if (bytes.lengthInBytes > 5 * 1024 * 1024) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La photo dépasse la limite de 5 Mo.')),
      );
    }
    return;
  }
  final extension = _extensionOf(image.name);
  if (!context.mounted) {
    return;
  }
  await _runAction(
    context,
    () => ref
        .read(profileControllerProvider.notifier)
        .uploadAvatar(bytes: Uint8List.fromList(bytes), extension: extension),
  );
}

String _extensionOf(String fileName) {
  final extension = fileName.split('.').last.toLowerCase();
  return extension == 'png' ? 'png' : 'jpg';
}

Future<void> _runAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } on Object catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}
