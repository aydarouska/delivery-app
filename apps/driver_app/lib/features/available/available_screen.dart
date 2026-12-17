import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../providers.dart';

/// Orders that restaurants accepted and no driver has claimed yet.
class AvailableScreen extends ConsumerWidget {
  const AvailableScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final available = ref.watch(availableDeliveriesProvider);
    final active = ref.watch(activeDeliveryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('طلبات متاحة')),
      body: Column(
        children: [
          if (active != null) _ActiveBanner(order: active),
          Expanded(
            child: AsyncValueView(
              value: available,
              onRetry: () => ref.invalidate(availableDeliveriesProvider),
              data: (list) => list.isEmpty
                  ? const EmptyState(
                      icon: Icons.hourglass_empty,
                      title: 'مفيش طلبات متاحة دلوقتي',
                      subtitle: 'أول ما مطعم يقبل طلب، هيظهرلك هنا على طول',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _AvailableCard(
                        order: list[i],
                        disabled: active != null,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveBanner extends StatelessWidget {
  const _ActiveBanner({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primaryContainer,
      child: ListTile(
        leading: const Icon(Icons.delivery_dining, size: 32),
        title: const Text('عندك توصيلة جارية',
            style: TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('${order.restaurant?.name ?? ''} • ${order.status.label}'),
        trailing: const Icon(Icons.chevron_left),
        onTap: () => context.push('/delivery/${order.id}'),
      ),
    );
  }
}

class _AvailableCard extends ConsumerStatefulWidget {
  const _AvailableCard({required this.order, required this.disabled});
  final Order order;
  final bool disabled;

  @override
  ConsumerState<_AvailableCard> createState() => _AvailableCardState();
}

class _AvailableCardState extends ConsumerState<_AvailableCard> {
  bool _busy = false;

  Future<void> _accept() async {
    setState(() => _busy = true);
    try {
      await ref.read(orderRepositoryProvider).acceptDelivery(widget.order.id);
      if (mounted) context.push('/delivery/${widget.order.id}');
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final r = o.restaurant;
    final km = r == null
        ? null
        : Geolocator.distanceBetween(r.lat, r.lng, o.deliveryLat, o.deliveryLng) /
            1000;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                StatusChip(status: o.status),
                const Spacer(),
                Text('أجرتك ${formatMoney(o.deliveryFee)}',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.primary)),
              ],
            ),
            const SizedBox(height: 12),
            _Stop(
              icon: Icons.storefront,
              color: Colors.deepOrange,
              title: r?.name ?? '',
              subtitle: r?.address ?? '',
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 11),
              child: Container(width: 2, height: 16, color: Colors.grey.shade300),
            ),
            _Stop(
              icon: Icons.home_rounded,
              color: Colors.green,
              title: o.customer?.fullName ?? 'العميل',
              subtitle: o.deliveryAddress,
            ),
            const Divider(height: 24),
            Row(
              children: [
                if (km != null) ...[
                  const Icon(Icons.route, size: 18),
                  const SizedBox(width: 4),
                  Text('${km.toStringAsFixed(1)} كم'),
                  const SizedBox(width: 16),
                ],
                const Icon(Icons.shopping_bag_outlined, size: 18),
                const SizedBox(width: 4),
                Text('${o.itemCount} صنف'),
                const SizedBox(width: 16),
                Icon(o.paymentMethod.icon, size: 18),
                const SizedBox(width: 4),
                Text(o.paymentStatus == PaymentStatus.paid
                    ? 'مدفوع'
                    : 'حصّل ${formatMoney(o.total)}'),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: (_busy || widget.disabled) ? null : _accept,
              child: _busy
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(widget.disabled ? 'خلّص التوصيلة الحالية الأول' : 'اقبل التوصيلة'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(subtitle, style: TextStyle(color: Colors.grey.shade600)),
              ],
            ),
          ),
        ],
      );
}
