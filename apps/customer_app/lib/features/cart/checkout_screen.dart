import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../services/payment_service.dart';
import 'cart_controller.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _address = TextEditingController();
  final _notes = TextEditingController();
  LatLng? _location;
  PaymentMethod _method = PaymentMethod.cash;
  bool _placing = false;
  bool _locating = false;

  @override
  void dispose() {
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw tr('Turn on GPS first', 'شغّل الـ GPS الأول');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw tr(
          'We need location permission to find your address',
          'محتاجين إذن الموقع عشان نحدد عنوانك',
        );
      }
      final pos = await Geolocator.getCurrentPosition();
      setState(() => _location = LatLng(pos.latitude, pos.longitude));
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _placeOrder() async {
    final cart = ref.read(cartProvider);
    if (_address.text.trim().isEmpty || _location == null) {
      showSnack(
        context,
        tr(
          'Enter your address and mark your location on the map',
          'اكتب العنوان وحدد مكانك على الخريطة',
        ),
        error: true,
      );
      return;
    }
    setState(() => _placing = true);
    try {
      final order = await ref
          .read(orderRepositoryProvider)
          .placeOrder(
            restaurantId: cart.restaurant!.id,
            lines: cart.toOrderLines(),
            deliveryAddress: _address.text.trim(),
            lat: _location!.latitude,
            lng: _location!.longitude,
            paymentMethod: _method,
            notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          );
      ref.read(cartProvider.notifier).clear();

      if (_method != PaymentMethod.cash) {
        // Order stays "pending_payment" until the provider's webhook confirms.
        final result = await ref.read(paymentServiceProvider).pay(order);
        if (mounted && result == PaymentResult.cancelled) {
          showSnack(
            context,
            tr(
              'Payment cancelled. You can finish paying from the order page.',
              'الدفع اتلغى. تقدر تكمّل الدفع من صفحة الطلب.',
            ),
          );
        }
      }
      if (mounted) context.go('/order/${order.id}');
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    if (cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('Cart', 'السلة'))),
        body: EmptyState(
          icon: Icons.shopping_basket_outlined,
          title: tr('Your cart is empty', 'السلة فاضية'),
        ),
      );
    }
    _location ??= cart.restaurant?.location;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr(
            'Cart • ${cart.restaurant!.name}',
            'السلة • ${cart.restaurant!.name}',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Section(
            title: tr('Your order', 'طلبك'),
            child: Column(
              children: [
                for (final line in cart.lines.values)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(line.item.name),
                    subtitle: Text(formatMoney(line.item.price)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => ref
                              .read(cartProvider.notifier)
                              .decrement(line.item.id),
                        ),
                        Text(
                          '${line.quantity}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () => ref
                              .read(cartProvider.notifier)
                              .add(cart.restaurant!, line.item),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          _Section(
            title: tr('Delivery address', 'عنوان التوصيل'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _address,
                  decoration: InputDecoration(
                    hintText: tr(
                      'Street, building, floor, apartment',
                      'الشارع، رقم العمارة، الدور، الشقة',
                    ),
                    prefixIcon: const Icon(Icons.home_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                LocationPickerMap(
                  selected: _location,
                  onChanged: (p) => setState(() => _location = p),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr(
                          'Tap the map to mark your exact location',
                          'اضغط على الخريطة لتحديد مكانك بالظبط',
                        ),
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _locating ? null : _useMyLocation,
                      icon: const Icon(Icons.my_location, size: 18),
                      label: Text(tr('My location', 'موقعي الحالي')),
                    ),
                  ],
                ),
                TextField(
                  controller: _notes,
                  decoration: InputDecoration(
                    hintText: tr(
                      'Notes for the restaurant or driver (optional)',
                      'ملاحظات للمطعم أو المندوب (اختياري)',
                    ),
                    prefixIcon: const Icon(Icons.sticky_note_2_outlined),
                  ),
                ),
              ],
            ),
          ),
          _Section(
            title: tr('Payment method', 'طريقة الدفع'),
            child: Column(
              children: [
                for (final m in PaymentMethod.values)
                  if (m != PaymentMethod.stripe || AppConfig.isStripeConfigured)
                    _PaymentOption(
                      method: m,
                      selected: _method == m,
                      onTap: () => setState(() => _method = m),
                    ),
              ],
            ),
          ),
          _Section(
            title: tr('Summary', 'الحساب'),
            child: Column(
              children: [
                _Row(tr('Subtotal', 'المجموع'), formatMoney(cart.subtotal)),
                _Row(tr('Delivery', 'التوصيل'), formatMoney(cart.deliveryFee)),
                const Divider(),
                _Row(
                  tr('Total', 'الإجمالي'),
                  formatMoney(cart.total),
                  bold: true,
                ),
              ],
            ),
          ),
          if (!cart.meetsMinimum)
            Text(
              tr(
                "This restaurant's minimum order is ${formatMoney(cart.restaurant!.minOrder)}",
                'أقل طلب من المطعم ده ${formatMoney(cart.restaurant!.minOrder)}',
              ),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 80),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: (_placing || !cart.meetsMinimum) ? null : _placeOrder,
            child: _placing
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _method == PaymentMethod.cash
                        ? tr(
                            'Place order • ${formatMoney(cart.total)}',
                            'أكّد الطلب • ${formatMoney(cart.total)}',
                          )
                        : tr(
                            'Pay ${formatMoney(cart.total)}',
                            'ادفع ${formatMoney(cart.total)}',
                          ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    ),
  );
}

class _PaymentOption extends StatelessWidget {
  const _PaymentOption({
    required this.method,
    required this.selected,
    required this.onTap,
  });
  final PaymentMethod method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? scheme.primary : Colors.grey.shade300,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(method.icon, color: selected ? scheme.primary : null),
              const SizedBox(width: 12),
              Expanded(child: Text(method.label)),
              Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                color: selected ? scheme.primary : Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      fontSize: bold ? 16 : 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: style),
          const Spacer(),
          Text(value, style: style),
        ],
      ),
    );
  }
}
