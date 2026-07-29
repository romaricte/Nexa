import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/presentation/async_value_view.dart';
import '../../../core/presentation/nexa_empty_view.dart';
import '../../../core/presentation/nexa_page_scaffold.dart';
import '../../../design_system/components/nexa_button.dart';
import '../../../design_system/components/nexa_card.dart';
import '../../../design_system/components/nexa_status_badge.dart';
import '../../../design_system/tokens/nexa_spacing.dart';
import '../../catalog/domain/catalog_models.dart';
import '../application/delivery_providers.dart';
import '../domain/delivery_models.dart';

class CourierPage extends ConsumerWidget {
  const CourierPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return NexaPageScaffold(
      title: 'Espace livreur',
      actions: [
        IconButton(
          tooltip: 'Actualiser les offres',
          onPressed: () async {
            await ref.read(deliveryRepositoryProvider).refreshOffers();
            ref.invalidate(deliveryOffersProvider);
          },
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: ListView(
        children: [
          _ProfilePanel(profile: ref.watch(courierProfileProvider)),
          const SizedBox(height: NexaSpacing.lg),
          AsyncValueView(
            value: ref.watch(activeDeliveryJobProvider),
            data: (job) => job == null
                ? _OffersPanel(offers: ref.watch(deliveryOffersProvider))
                : _ActiveJobPanel(job: job),
          ),
        ],
      ),
    );
  }
}

class _ProfilePanel extends ConsumerWidget {
  const _ProfilePanel({required this.profile});

  final AsyncValue<CourierProfile> profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncValueView(
      value: profile,
      data: (value) => NexaCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(child: Icon(Icons.delivery_dining)),
                const SizedBox(width: NexaSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        value.displayName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      NexaStatusBadge(
                        label: value.isValidated
                            ? 'Profil validé'
                            : 'Validation requise',
                        tone: value.isValidated
                            ? NexaStatusTone.success
                            : NexaStatusTone.warning,
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: value.isAvailable,
                  onChanged: value.batteryLevel <= 10
                      ? null
                      : (available) => _run(
                          context,
                          () => ref
                              .read(deliveryRepositoryProvider)
                              .setAvailability(available),
                        ),
                ),
              ],
            ),
            const Divider(),
            Text(
              value.isAvailable ? 'Disponible' : 'Indisponible',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: NexaSpacing.sm),
            Row(
              children: [
                Icon(
                  value.batterySaverEnabled
                      ? Icons.battery_alert
                      : Icons.battery_full,
                ),
                const SizedBox(width: NexaSpacing.xs),
                Expanded(child: Text('Batterie : ${value.batteryLevel} %')),
                NexaStatusBadge(
                  label: value.networkStatus == NetworkStatus.online
                      ? 'En ligne'
                      : 'Hors ligne',
                  tone: value.networkStatus == NetworkStatus.online
                      ? NexaStatusTone.success
                      : NexaStatusTone.warning,
                ),
              ],
            ),
            Slider(
              key: const Key('courier-battery'),
              value: value.batteryLevel.toDouble(),
              min: 5,
              max: 100,
              divisions: 19,
              label: '${value.batteryLevel} %',
              onChanged: (battery) => ref
                  .read(deliveryRepositoryProvider)
                  .updateDeviceState(
                    batteryLevel: battery.round(),
                    networkStatus: value.networkStatus,
                  ),
            ),
            SwitchListTile(
              key: const Key('courier-network'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Réseau disponible'),
              subtitle: Text(
                value.networkStatus == NetworkStatus.offline
                    ? 'Les positions seront placées en attente.'
                    : value.batterySaverEnabled
                    ? 'GPS espacé à 60 s pour préserver la batterie.'
                    : 'GPS actif toutes les 15 s pendant la mission.',
              ),
              value: value.networkStatus == NetworkStatus.online,
              onChanged: (online) => ref
                  .read(deliveryRepositoryProvider)
                  .updateDeviceState(
                    batteryLevel: value.batteryLevel,
                    networkStatus: online
                        ? NetworkStatus.online
                        : NetworkStatus.offline,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OffersPanel extends ConsumerWidget {
  const _OffersPanel({required this.offers});

  final AsyncValue<List<DeliveryOffer>> offers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Offres disponibles',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: NexaSpacing.sm),
        AsyncValueView(
          value: offers,
          onRetry: () => ref.invalidate(deliveryOffersProvider),
          data: (items) {
            if (items.isEmpty) {
              return const SizedBox(
                height: 240,
                child: NexaEmptyView(
                  title: 'Aucune offre',
                  message:
                      'Activez votre disponibilité. Les commandes prêtes '
                      'pour livraison apparaîtront ici.',
                  icon: Icons.route_outlined,
                ),
              );
            }
            return Column(
              children: [
                for (final offer in items) ...[
                  NexaCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          offer.orderNumber,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(offer.shopName),
                        const SizedBox(height: NexaSpacing.sm),
                        Text(
                          '${offer.distanceKm.toStringAsFixed(1)} km · '
                          '${offer.rewardMinor.asXaf}',
                        ),
                        Text('Vers ${offer.deliveryAddress}'),
                        const SizedBox(height: NexaSpacing.md),
                        NexaButton(
                          key: Key('accept-offer-${offer.id}'),
                          label: 'Accepter l’offre',
                          icon: Icons.check,
                          expand: true,
                          onPressed: () => _run(
                            context,
                            () => ref
                                .read(deliveryRepositoryProvider)
                                .acceptOffer(offer.id),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: NexaSpacing.sm),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ActiveJobPanel extends ConsumerWidget {
  const _ActiveJobPanel({required this.job});

  final DeliveryJob job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Mission ${job.offer.orderNumber}',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            NexaStatusBadge(label: job.status.label),
          ],
        ),
        const SizedBox(height: NexaSpacing.sm),
        NexaCard(
          child: SizedBox(
            height: 250,
            width: double.infinity,
            child: CustomPaint(
              painter: _DeliveryMapPainter(
                current: job.currentPosition,
                pickup: job.pickupPosition,
                delivery: job.deliveryPosition,
                colorScheme: Theme.of(context).colorScheme,
              ),
              child: const Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: EdgeInsets.all(NexaSpacing.sm),
                  child: NexaStatusBadge(
                    label: 'Position simulée',
                    tone: NexaStatusTone.info,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (job.pendingLocationCount > 0) ...[
          const SizedBox(height: NexaSpacing.sm),
          NexaCard(
            child: Text(
              '${job.pendingLocationCount} position(s) en attente de réseau.',
            ),
          ),
        ],
        const SizedBox(height: NexaSpacing.sm),
        NexaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Récupération',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(job.offer.pickupAddress),
              const SizedBox(height: NexaSpacing.sm),
              Text('Livraison', style: Theme.of(context).textTheme.titleMedium),
              Text(job.offer.deliveryAddress),
            ],
          ),
        ),
        const SizedBox(height: NexaSpacing.md),
        NexaButton(
          label: _actionLabel(job.status),
          icon: _actionIcon(job.status),
          expand: true,
          onPressed: job.status == DeliveryJobStatus.delivered
              ? null
              : () => _nextAction(context, ref),
        ),
        if (job.status == DeliveryJobStatus.delivering) ...[
          const SizedBox(height: NexaSpacing.sm),
          NexaButton(
            label: 'Simuler un déplacement',
            icon: Icons.my_location,
            style: NexaButtonStyle.secondary,
            expand: true,
            onPressed: () => _move(ref),
          ),
        ],
      ],
    );
  }

  String _actionLabel(DeliveryJobStatus status) => switch (status) {
    DeliveryJobStatus.assigned => 'Je suis à la boutique',
    DeliveryJobStatus.atPickup => 'Valider la récupération',
    DeliveryJobStatus.pickedUp => 'Démarrer la livraison',
    DeliveryJobStatus.delivering => 'Saisir le PIN client',
    DeliveryJobStatus.delivered => 'Livraison terminée',
  };

  IconData _actionIcon(DeliveryJobStatus status) => switch (status) {
    DeliveryJobStatus.assigned => Icons.storefront_outlined,
    DeliveryJobStatus.atPickup => Icons.pin_outlined,
    DeliveryJobStatus.pickedUp => Icons.route_outlined,
    DeliveryJobStatus.delivering => Icons.password_outlined,
    DeliveryJobStatus.delivered => Icons.check_circle_outline,
  };

  Future<void> _nextAction(BuildContext context, WidgetRef ref) async {
    final repository = ref.read(deliveryRepositoryProvider);
    try {
      switch (job.status) {
        case DeliveryJobStatus.assigned:
          await repository.arriveAtPickup();
        case DeliveryJobStatus.atPickup:
          final code = await _askCode(
            context,
            title: 'Code de récupération',
            hint: 'Code démo : 2468',
          );
          if (code != null) await repository.confirmPickup(code);
        case DeliveryJobStatus.pickedUp:
          await repository.startDelivery();
        case DeliveryJobStatus.delivering:
          final pin = await _askCode(
            context,
            title: 'PIN de livraison',
            hint: 'PIN démo : 1357',
          );
          if (pin != null) await repository.confirmDelivery(pin);
        case DeliveryJobStatus.delivered:
          break;
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _move(WidgetRef ref) {
    final current = job.currentPosition;
    final destination = job.deliveryPosition;
    return ref
        .read(deliveryRepositoryProvider)
        .recordLocation(
          GeoPoint(
            current.latitude + (destination.latitude - current.latitude) * .35,
            current.longitude +
                (destination.longitude - current.longitude) * .35,
          ),
        );
  }
}

class _DeliveryMapPainter extends CustomPainter {
  const _DeliveryMapPainter({
    required this.current,
    required this.pickup,
    required this.delivery,
    required this.colorScheme,
  });

  final GeoPoint current;
  final GeoPoint pickup;
  final GeoPoint delivery;
  final ColorScheme colorScheme;

  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()..color = colorScheme.surfaceContainerHighest;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      background,
    );
    final road = Paint()
      ..color = colorScheme.outlineVariant
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    final start = Offset(size.width * .18, size.height * .72);
    final shop = Offset(size.width * .44, size.height * .38);
    final customer = Offset(size.width * .82, size.height * .24);
    canvas
      ..drawLine(start, shop, road)
      ..drawLine(shop, customer, road);

    final progress = _progress(current, pickup, delivery);
    final position = progress <= .45
        ? Offset.lerp(start, shop, progress / .45)!
        : Offset.lerp(shop, customer, (progress - .45) / .55)!;
    canvas
      ..drawCircle(shop, 10, Paint()..color = colorScheme.secondary)
      ..drawCircle(customer, 10, Paint()..color = colorScheme.tertiary)
      ..drawCircle(position, 12, Paint()..color = colorScheme.primary)
      ..drawCircle(position, 5, Paint()..color = colorScheme.onPrimary);
  }

  double _progress(GeoPoint point, GeoPoint pickup, GeoPoint delivery) {
    final total =
        (delivery.latitude - pickup.latitude).abs() +
        (delivery.longitude - pickup.longitude).abs();
    final remaining =
        (delivery.latitude - point.latitude).abs() +
        (delivery.longitude - point.longitude).abs();
    if (total == 0) return 1;
    return (1 - remaining / (total * 2)).clamp(0, 1);
  }

  @override
  bool shouldRepaint(covariant _DeliveryMapPainter oldDelegate) =>
      current != oldDelegate.current || colorScheme != oldDelegate.colorScheme;
}

Future<String?> _askCode(
  BuildContext context, {
  required String title,
  required String hint,
}) async {
  final controller = TextEditingController();
  try {
    return await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          key: const Key('delivery-code'),
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Valider'),
          ),
        ],
      ),
    );
  } finally {
    controller.dispose();
  }
}

Future<void> _run(
  BuildContext context,
  Future<Object?> Function() action,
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
