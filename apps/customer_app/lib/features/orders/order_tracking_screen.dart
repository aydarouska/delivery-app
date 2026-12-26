import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers.dart';
import '../../services/payment_service.dart';

/// Live order screen: status timeline + map with the driver moving in realtime.
class OrderTrackingScreen extends ConsumerWidget {
  const OrderTrackingScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(orderProvider(orderId));
    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr(
            'Track order ${shortId(orderId)}',
            'تتبع الطلب ${shortId(orderId)}',
          ),
        ),
      ),
      body: AsyncValueView(
        value: order,
        onRetry: () => ref.invalidate(orderProvider(orderId)),
        data: (o) => _TrackingBody(order: o),
      ),
    );
  }
}

class _TrackingBody extends ConsumerWidget {
  const _TrackingBody({required this.order});
  final Order order;

  bool get _showDriver =>
      order.driverId != null &&
      const [
        OrderStatus.accepted,
        OrderStatus.preparing,
        OrderStatus.ready,
        OrderStatus.pickedUp,
      ].contains(order.status);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final driverLocation = _showDriver
        ? ref.watch(driverLocationProvider(order.id)).value
        : null;
    final restaurant = order.restaurant;

    return Column(
      children: [
        if (restaurant != null && order.status.isActive)
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.38,
            child: DeliveryMap(
              restaurant: restaurant.location,
              destination: order.destination,
              driver: driverLocation?.position,
              driverHeading: driverLocation?.heading,
            ),
          ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _StatusHeader(order: order),
              if (driverLocation != null)
                _EtaCard(order: order, driver: driverLocation.position),
              if (order.status == OrderStatus.pendingPayment)
                _PayNowCard(order: order),
              if (order.driver != null) _DriverCard(order: order),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: OrderTimeline(status: order.status),
                ),
              ),
              const SizedBox(height: 12),
              _OrderSummary(order: order),
              if (order.status == OrderStatus.placed ||
                  order.status == OrderStatus.pendingPayment)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                    icon: const Icon(Icons.cancel_outlined),
                    label: Text(tr('Cancel order', 'إلغاء الطلب')),
                    onPressed: () => _cancel(context, ref),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Cancel this order?', 'تلغي الطلب؟')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('No', 'لأ')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Yes, cancel it', 'أيوه، الغيه')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref
          .read(orderRepositoryProvider)
          .updateStatus(order.id, OrderStatus.cancelled);
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e), error: true);
    }
  }
}

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({required this.order});
  final Order order;

  String get _subtitle => switch (order.status) {
    OrderStatus.pendingPayment => tr(
      'Complete the payment so the restaurant gets your order',
      'كمّل الدفع عشان المطعم يستلم طلبك',
    ),
    OrderStatus.placed => tr(
      'Waiting for the restaurant to accept your order',
      'مستنيين المطعم يقبل طلبك',
    ),
    OrderStatus.accepted => tr(
      'The restaurant accepted your order and will start preparing it',
      'المطعم قبل طلبك وهيبدأ يحضّره',
    ),
    OrderStatus.preparing => tr(
      'Your food is being prepared 👨‍🍳',
      'أكلك بيتحضّر دلوقتي 👨‍🍳',
    ),
    OrderStatus.ready => tr(
      'Your order is ready and waiting for the driver',
      'طلبك جاهز والمندوب جاي ياخده',
    ),
    OrderStatus.pickedUp => tr(
      'The driver is on the way to you 🛵',
      'المندوب في الطريق ليك 🛵',
    ),
    OrderStatus.delivered => tr('Enjoy your meal! ❤️', 'بالهنا والشفا! ❤️'),
    OrderStatus.cancelled => tr('This order was cancelled', 'الطلب ده اتلغى'),
  };

  @override
  Widget build(BuildContext context) {
    final color = order.status.color(Theme.of(context).colorScheme);
    return Card(
      color: color.withValues(alpha: 0.08),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color,
          child: Icon(order.status.icon, color: Colors.white),
        ),
        title: Text(
          order.status.label,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        subtitle: Text(_subtitle),
      ),
    );
  }
}

class _EtaCard extends StatelessWidget {
  const _EtaCard({required this.order, required this.driver});
  final Order order;
  final LatLng driver;

  @override
  Widget build(BuildContext context) {
    final path = order.status == OrderStatus.pickedUp
        ? [driver, order.destination]
        : [driver, order.restaurant!.location, order.destination];
    final minutes = estimateEtaMinutes(path);
    final km = pathKm([driver, order.destination]);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: ListTile(
          leading: const Icon(Icons.timer_outlined, size: 32),
          title: Text(
            tr('Arriving in ~$minutes min', 'يوصلك خلال ~$minutes دقيقة'),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(
            tr(
              'The driver is ${km.toStringAsFixed(1)} km away',
              'المندوب على بعد ${km.toStringAsFixed(1)} كم',
            ),
          ),
        ),
      ),
    );
  }
}

class _PayNowCard extends ConsumerStatefulWidget {
  const _PayNowCard({required this.order});
  final Order order;

  @override
  ConsumerState<_PayNowCard> createState() => _PayNowCardState();
}

class _PayNowCardState extends ConsumerState<_PayNowCard> {
  bool _busy = false;

  Future<void> _pay() async {
    setState(() => _busy = true);
    try {
      await ref.read(paymentServiceProvider).pay(widget.order);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final failed = widget.order.paymentStatus == PaymentStatus.failed;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                failed
                    ? tr(
                        'Payment failed. Please try again.',
                        'الدفع فشل، جرّب تاني.',
                      )
                    : tr(
                        'If you have already paid, the status will update by itself in a few seconds.',
                        'لو دفعت فعلاً، الحالة هتتحدث لوحدها خلال ثواني.',
                      ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _busy ? null : _pay,
                icon: Icon(widget.order.paymentMethod.icon),
                label: Text(
                  tr(
                    'Pay ${formatMoney(widget.order.total)}',
                    'ادفع ${formatMoney(widget.order.total)}',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DriverCard extends StatelessWidget {
  const _DriverCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final driver = order.driver!;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.delivery_dining)),
          title: Text(
            driver.fullName,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(tr('Your driver', 'المندوب بتاعك')),
          trailing: driver.phone == null
              ? null
              : IconButton.filledTonal(
                  icon: const Icon(Icons.call),
                  onPressed: () =>
                      launchUrl(Uri(scheme: 'tel', path: driver.phone)),
                ),
        ),
      ),
    );
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              order.restaurant?.name ?? '',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Text('${item.quantity}×  '),
                    Expanded(child: Text(item.name)),
                    Text(formatMoney(item.total)),
                  ],
                ),
              ),
            const Divider(),
            _line(tr('Delivery', 'التوصيل'), formatMoney(order.deliveryFee)),
            _line(
              tr('Total', 'الإجمالي'),
              formatMoney(order.total),
              bold: true,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(order.paymentMethod.icon, size: 18),
                const SizedBox(width: 6),
                Text(order.paymentMethod.label),
                const Spacer(),
                Text(
                  order.paymentStatus.label,
                  style: TextStyle(
                    color: order.paymentStatus == PaymentStatus.paid
                        ? Colors.green
                        : Colors.grey.shade700,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.home_outlined, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text(order.deliveryAddress)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Text(
          label,
          style: TextStyle(fontWeight: bold ? FontWeight.w800 : null),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(fontWeight: bold ? FontWeight.w800 : null),
        ),
      ],
    ),
  );
}
