import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

import '../../providers.dart';

/// Kanban board of live orders. New orders appear instantly via Realtime.
class OrdersBoardScreen extends ConsumerWidget {
  const OrdersBoardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurant = ref.watch(myRestaurantProvider).value;
    if (restaurant == null) return const SizedBox.shrink();
    final ordersProvider = restaurantOrdersProvider(restaurant.id);

    // Alert when a brand-new order arrives.
    ref.listen(ordersProvider, (previous, next) {
      final before = previous?.value?.map((o) => o.id).toSet();
      final now = next.value;
      if (before == null || now == null) return;
      final fresh = now.where(
        (o) => o.status == OrderStatus.placed && !before.contains(o.id),
      );
      if (fresh.isNotEmpty) {
        SystemSound.play(SystemSoundType.alert);
        showSnack(
          context,
          tr(
            '🔔 New order ${shortId(fresh.first.id)}',
            '🔔 وصل طلب جديد ${shortId(fresh.first.id)}',
          ),
        );
      }
    });

    final orders = ref.watch(ordersProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Orders', 'الطلبات')),
        actions: [
          _OpenSwitch(restaurant: restaurant),
          const SizedBox(width: 12),
        ],
      ),
      body: AsyncValueView(
        value: orders,
        onRetry: () => ref.invalidate(ordersProvider),
        data: (list) => Column(
          children: [
            _StatsRow(orders: list),
            Expanded(child: _Board(orders: list)),
          ],
        ),
      ),
    );
  }
}

class _OpenSwitch extends ConsumerWidget {
  const _OpenSwitch({required this.restaurant});
  final Restaurant restaurant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Text(
          restaurant.isOpen ? tr('Open', 'مفتوح') : tr('Closed', 'مقفول'),
          style: TextStyle(
            color: restaurant.isOpen ? Colors.green : Colors.grey,
            fontWeight: FontWeight.w700,
          ),
        ),
        Switch(
          value: restaurant.isOpen,
          onChanged: (v) async {
            await ref
                .read(restaurantRepositoryProvider)
                .setOpen(restaurant.id, v);
            ref.invalidate(myRestaurantProvider);
          },
        ),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.orders});
  final List<Order> orders;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = orders.where(
      (o) =>
          o.createdAt.year == now.year &&
          o.createdAt.month == now.month &&
          o.createdAt.day == now.day,
    );
    final delivered = today.where((o) => o.status == OrderStatus.delivered);
    final revenue = delivered.fold<double>(0, (s, o) => s + o.subtotal);
    final active = orders.where((o) => o.status.isActive).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          _StatCard(
            Icons.today,
            tr('Orders today', 'طلبات النهارده'),
            '${today.length}',
          ),
          _StatCard(
            Icons.pending_actions,
            tr('Active orders', 'طلبات جارية'),
            '$active',
          ),
          _StatCard(
            Icons.check_circle,
            tr('Delivered today', 'اتوصلت النهارده'),
            '${delivered.length}',
          ),
          _StatCard(
            Icons.payments,
            tr('Sales today', 'مبيعات النهارده'),
            formatMoney(revenue),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 200,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                child: Icon(icon, color: scheme.onPrimaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.orders});
  final List<Order> orders;

  @override
  Widget build(BuildContext context) {
    List<Order> by(Set<OrderStatus> s) =>
        orders.where((o) => s.contains(o.status)).toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final columns = [
      (tr('New', 'جديدة'), Colors.blue, by({OrderStatus.placed})),
      (
        tr('In the kitchen', 'في المطبخ'),
        Colors.orange,
        by({OrderStatus.accepted, OrderStatus.preparing}),
      ),
      (
        tr('Ready for pickup', 'جاهزة للاستلام'),
        Colors.teal,
        by({OrderStatus.ready}),
      ),
      (
        tr('With the driver', 'مع المندوب'),
        Colors.purple,
        by({OrderStatus.pickedUp}),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1100;
        final children = [
          for (final (title, color, list) in columns)
            _Column(
              title: title,
              color: color,
              orders: list,
              width: wide ? null : 300,
            ),
        ];
        if (wide) {
          return Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [for (final c in children) Expanded(child: c)],
            ),
          );
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        );
      },
    );
  }
}

class _Column extends StatelessWidget {
  const _Column({
    required this.title,
    required this.color,
    required this.orders,
    this.width,
  });

  final String title;
  final Color color;
  final List<Order> orders;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      margin: const EdgeInsets.all(6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              CircleAvatar(
                radius: 12,
                backgroundColor: color,
                child: Text(
                  '${orders.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: MediaQuery.sizeOf(context).height - 260,
            child: orders.isEmpty
                ? Center(
                    child: Text(
                      tr('No orders', 'مفيش طلبات'),
                      style: TextStyle(color: Colors.grey.shade500),
                    ),
                  )
                : ListView.separated(
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => _OrderCard(order: orders[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends ConsumerStatefulWidget {
  const _OrderCard({required this.order});
  final Order order;

  @override
  ConsumerState<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends ConsumerState<_OrderCard> {
  bool _busy = false;

  Future<void> _move(OrderStatus status) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(orderRepositoryProvider)
          .updateStatus(widget.order.id, status);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Reject this order?', 'ترفض الطلب؟')),
        content: Text(
          tr(
            'The customer will see that the order was cancelled.',
            'العميل هيتبلغ إن الطلب اتلغى.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Back', 'رجوع')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Reject', 'رفض')),
          ),
        ],
      ),
    );
    if (ok == true) await _move(OrderStatus.cancelled);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  shortId(o.id),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text(
                  timeAgo(o.createdAt),
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${o.customer?.fullName ?? tr('Customer', 'عميل')} • ${o.customer?.phone ?? ''}',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
            const Divider(height: 16),
            for (final item in o.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('${item.quantity}× ${item.name}'),
              ),
            if (o.notes != null && o.notes!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '📝 ${o.notes}',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  formatMoney(o.total),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: Icon(o.paymentMethod.icon, size: 16),
                  label: Text(
                    o.paymentStatus == PaymentStatus.paid
                        ? tr('Paid', 'مدفوع')
                        : tr('Cash', 'كاش'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            if (o.driver != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    const Icon(Icons.delivery_dining, size: 18),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        tr(
                          'Driver: ${o.driver!.fullName}',
                          'المندوب: ${o.driver!.fullName}',
                        ),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => showDialog(
                        context: context,
                        builder: (_) => _TrackDriverDialog(order: o),
                      ),
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: Text(tr('Track', 'تتبع')),
                    ),
                  ],
                ),
              )
            else if (o.status == OrderStatus.ready ||
                o.status == OrderStatus.preparing ||
                o.status == OrderStatus.accepted)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  tr(
                    'Waiting for a driver to accept...',
                    'مستني مندوب يقبل الطلب...',
                  ),
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ),
            const SizedBox(height: 8),
            ..._actions(o),
          ],
        ),
      ),
    );
  }

  List<Widget> _actions(Order o) {
    if (_busy) {
      return const [
        Center(
          child: Padding(
            padding: EdgeInsets.all(8),
            child: CircularProgressIndicator(),
          ),
        ),
      ];
    }
    final small = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(40),
    );
    return switch (o.status) {
      OrderStatus.placed => [
        Row(
          children: [
            Expanded(
              child: FilledButton(
                style: small,
                onPressed: () => _move(OrderStatus.accepted),
                child: Text(tr('Accept', 'قبول')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(40),
                ),
                onPressed: _reject,
                child: Text(tr('Reject', 'رفض')),
              ),
            ),
          ],
        ),
      ],
      OrderStatus.accepted => [
        FilledButton.tonal(
          style: small,
          onPressed: () => _move(OrderStatus.preparing),
          child: Text(tr('Start preparing', 'ابدأ التحضير')),
        ),
      ],
      OrderStatus.preparing => [
        FilledButton(
          style: small,
          onPressed: () => _move(OrderStatus.ready),
          child: Text(tr('Order ready', 'الطلب جاهز')),
        ),
      ],
      _ => const [],
    };
  }
}

/// Live map of the driver for an order (restaurant side).
class _TrackDriverDialog extends ConsumerWidget {
  const _TrackDriverDialog({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = ref.watch(driverLocationProvider(order.id)).value;
    return Dialog(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 640,
        height: 520,
        child: Column(
          children: [
            ListTile(
              title: Text(
                '${tr('Track', 'تتبع')} ${shortId(order.id)} • ${order.driver?.fullName ?? ''}',
              ),
              subtitle: Text(
                location == null
                    ? tr(
                        'The driver has not shared a location yet',
                        'المندوب لسه مشاركش موقعه',
                      )
                    : tr(
                        'Last update ${timeAgo(location.updatedAt)}',
                        'آخر تحديث ${timeAgo(location.updatedAt)}',
                      ),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            Expanded(
              child: DeliveryMap(
                restaurant: order.restaurant!.location,
                destination: order.destination,
                driver: location?.position,
                driverHeading: location?.heading,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
