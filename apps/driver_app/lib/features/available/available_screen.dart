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
      appBar: AppBar(title: Text(tr('Available orders', 'طلبات متاحة'))),
      body: Column(
        children: [
          if (active != null) _ActiveBanner(order: active),
          Expanded(
            child: AsyncValueView(
              value: available,
              onRetry: () => ref.invalidate(availableDeliveriesProvider),
              data: (list) => list.isEmpty
                  ? EmptyState(
                      icon: Icons.hourglass_empty,
                      title: tr(
                        'No orders available right now',
                        'مفيش طلبات متاحة دلوقتي',
                      ),
                      subtitle: tr(
                        'As soon as a restaurant accepts an order, it will appear here',
                        'أول ما مطعم يقبل طلب، هيظهرلك هنا على طول',
                      ),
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
        title: Text(
          tr('You have an active delivery', 'عندك توصيلة جارية'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '${order.restaurant?.name ?? ''} • ${order.status.label}',
        ),
        trailing: const Icon(Icons.chevron_right),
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
        : Geolocator.distanceBetween(
                r.lat,
                r.lng,
                o.deliveryLat,
                o.deliveryLng,
              ) /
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
                Text(
                  tr(
                    'You earn ${formatMoney(o.deliveryFee)}',
                    'أجرتك ${formatMoney(o.deliveryFee)}',
                  ),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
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
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  width: 2,
                  height: 16,
                  color: Colors.grey.shade300,
                ),
              ),
            ),
            _Stop(
              icon: Icons.home_rounded,
              color: Colors.green,
              title: o.customer?.fullName ?? tr('Customer', 'العميل'),
              subtitle: o.deliveryAddress,
            ),
            const Divider(height: 24),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                if (km != null)
                  _Fact(
                    Icons.route,
                    tr(
                      '${km.toStringAsFixed(1)} km',
                      '${km.toStringAsFixed(1)} كم',
                    ),
                  ),
                _Fact(
                  Icons.shopping_bag_outlined,
                  tr(
                    o.itemCount == 1 ? '1 item' : '${o.itemCount} items',
                    '${o.itemCount} صنف',
                  ),
                ),
                _Fact(
                  o.paymentMethod.icon,
                  o.paymentStatus == PaymentStatus.paid
                      ? tr('Paid', 'مدفوع')
                      : tr(
                          'Collect ${formatMoney(o.total)}',
                          'حصّل ${formatMoney(o.total)}',
                        ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: (_busy || widget.disabled) ? null : _accept,
              child: _busy
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      widget.disabled
                          ? tr(
                              'Finish your current delivery first',
                              'خلّص التوصيلة الحالية الأول',
                            )
                          : tr('Accept delivery', 'اقبل التوصيلة'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small icon + text pair. Pairs wrap to a new line on narrow phones.
class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [Icon(icon, size: 18), const SizedBox(width: 4), Text(text)],
  );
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
