import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers.dart';
import '../../services/location_tracker.dart';

/// The driver's live delivery: map, contact buttons and the next status step.
/// GPS is published to Supabase for the whole delivery.
class ActiveDeliveryScreen extends ConsumerStatefulWidget {
  const ActiveDeliveryScreen({super.key, required this.orderId});
  final String orderId;

  @override
  ConsumerState<ActiveDeliveryScreen> createState() =>
      _ActiveDeliveryScreenState();
}

class _ActiveDeliveryScreenState extends ConsumerState<ActiveDeliveryScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await ref.read(locationTrackerProvider).start(widget.orderId);
      } catch (e) {
        if (mounted) showSnack(context, '$e', error: true);
      }
    });
  }

  Future<void> _advance(Order order, OrderStatus next) async {
    setState(() => _busy = true);
    try {
      await ref.read(orderRepositoryProvider).updateStatus(order.id, next);
      if (next == OrderStatus.delivered) {
        ref.read(locationTrackerProvider).stop();
        if (mounted) {
          showSnack(
            context,
            tr('Great job! Delivery completed 🎉', 'عاش! التوصيلة خلصت 🎉'),
          );
          context.go('/');
        }
      }
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openNavigation(LatLng target) {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${target.latitude},${target.longitude}&travelmode=driving',
    );
    launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _simulate(Order order) {
    final tracker = ref.read(locationTrackerProvider);
    final r = order.restaurant!;
    final start =
        tracker.position ??
        LatLng(r.lat + 0.012, r.lng - 0.012); // ~1.5 km away
    final route = order.status == OrderStatus.pickedUp
        ? [start, order.destination]
        : [start, r.location, order.destination];
    tracker.simulate(order.id, route);
    showSnack(
      context,
      tr(
        'Route simulation started on the map',
        'بدأت محاكاة الحركة على الخريطة',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = ref.watch(deliveryProvider(widget.orderId));
    final tracker = ref.watch(locationTrackerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr(
            'Delivery ${shortId(widget.orderId)}',
            'توصيلة ${shortId(widget.orderId)}',
          ),
        ),
        actions: [
          order.maybeWhen(
            data: (o) => o.status.isActive
                ? IconButton(
                    tooltip: tr(
                      'Simulate the route (demo)',
                      'محاكاة الحركة (للتجربة)',
                    ),
                    icon: Icon(
                      tracker.isSimulating
                          ? Icons.pause_circle
                          : Icons.play_circle_outline,
                    ),
                    onPressed: () =>
                        tracker.isSimulating ? tracker.stop() : _simulate(o),
                  )
                : const SizedBox.shrink(),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: AsyncValueView(
        value: order,
        data: (o) {
          final r = o.restaurant!;
          final goingToRestaurant = o.status != OrderStatus.pickedUp;
          return Column(
            children: [
              Expanded(
                child: DeliveryMap(
                  restaurant: r.location,
                  destination: o.destination,
                  driver: tracker.position,
                  driverHeading: tracker.heading,
                  followDriver: tracker.position != null,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  boxShadow: const [
                    BoxShadow(blurRadius: 12, color: Colors.black12),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          StatusChip(status: o.status),
                          const Spacer(),
                          if (tracker.isTracking)
                            Row(
                              children: [
                                const Icon(
                                  Icons.gps_fixed,
                                  size: 16,
                                  color: Colors.green,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  tr('Sharing your location', 'موقعك بيتشارك'),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          goingToRestaurant
                              ? Icons.storefront
                              : Icons.home_rounded,
                          color: goingToRestaurant
                              ? Colors.deepOrange
                              : Colors.green,
                        ),
                        title: Text(
                          goingToRestaurant
                              ? tr(
                                  'Pick up from: ${r.name}',
                                  'استلم من: ${r.name}',
                                )
                              : tr('Deliver to: ', 'سلّم لـ: ') +
                                    (o.customer?.fullName ??
                                        tr('Customer', 'العميل')),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          goingToRestaurant ? r.address : o.deliveryAddress,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton.filledTonal(
                              tooltip: tr('Open navigation', 'افتح الملاحة'),
                              icon: const Icon(Icons.navigation),
                              onPressed: () => _openNavigation(
                                goingToRestaurant ? r.location : o.destination,
                              ),
                            ),
                            if (o.customer?.phone != null)
                              IconButton.filledTonal(
                                tooltip: tr('Call the customer', 'كلّم العميل'),
                                icon: const Icon(Icons.call),
                                onPressed: () => launchUrl(
                                  Uri(scheme: 'tel', path: o.customer!.phone),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (o.notes != null && o.notes!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text('📝 ${o.notes}'),
                        ),
                      if (o.paymentStatus != PaymentStatus.paid)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            tr(
                              'Collect ${formatMoney(o.total)} in cash from the customer',
                              'حصّل من العميل ${formatMoney(o.total)} كاش',
                            ),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      _ActionButton(order: o, busy: _busy, onAdvance: _advance),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.order,
    required this.busy,
    required this.onAdvance,
  });

  final Order order;
  final bool busy;
  final void Function(Order, OrderStatus) onAdvance;

  @override
  Widget build(BuildContext context) {
    if (busy) {
      return const Center(child: CircularProgressIndicator());
    }
    return switch (order.status) {
      OrderStatus.accepted || OrderStatus.preparing => FilledButton(
        onPressed: null,
        child: Text(
          tr('Waiting for the restaurant...', 'مستني المطعم يجهز الطلب...'),
        ),
      ),
      OrderStatus.ready => FilledButton.icon(
        onPressed: () => onAdvance(order, OrderStatus.pickedUp),
        icon: const Icon(Icons.shopping_bag),
        label: Text(tr('I picked up the order', 'استلمت الطلب من المطعم')),
      ),
      OrderStatus.pickedUp => FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: Colors.green),
        onPressed: () => onAdvance(order, OrderStatus.delivered),
        icon: const Icon(Icons.check_circle),
        label: Text(tr('Delivered to the customer', 'تم التوصيل للعميل')),
      ),
      OrderStatus.delivered => FilledButton(
        onPressed: null,
        child: Text(tr('Delivery completed ✅', 'التوصيلة خلصت ✅')),
      ),
      _ => FilledButton(onPressed: null, child: Text(order.status.label)),
    };
  }
}
