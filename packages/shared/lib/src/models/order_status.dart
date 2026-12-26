import 'package:flutter/material.dart';

import '../l10n/app_language.dart';

/// Mirrors the `order_status` enum in the database.
///
/// Lifecycle:
/// pending_payment → placed → accepted → preparing → ready → picked_up → delivered
/// (cancelled can happen before pickup)
enum OrderStatus {
  pendingPayment(
    'pending_payment',
    'Awaiting payment',
    'في انتظار الدفع',
    Icons.credit_card,
  ),
  placed('placed', 'New order', 'طلب جديد', Icons.receipt_long),
  accepted(
    'accepted',
    'Order accepted',
    'تم قبول الطلب',
    Icons.thumb_up_alt_outlined,
  ),
  preparing(
    'preparing',
    'Preparing',
    'جاري التحضير',
    Icons.soup_kitchen_outlined,
  ),
  ready(
    'ready',
    'Ready for pickup',
    'جاهز للاستلام',
    Icons.shopping_bag_outlined,
  ),
  pickedUp(
    'picked_up',
    'Driver on the way',
    'المندوب في الطريق',
    Icons.delivery_dining,
  ),
  delivered('delivered', 'Delivered', 'تم التوصيل', Icons.check_circle_outline),
  cancelled('cancelled', 'Cancelled', 'ملغي', Icons.cancel_outlined);

  const OrderStatus(this.value, this._en, this._ar, this.icon);

  final String value;
  final String _en;
  final String _ar;
  String get label => tr(_en, _ar);
  final IconData icon;

  static OrderStatus fromValue(String? value) => OrderStatus.values.firstWhere(
    (s) => s.value == value,
    orElse: () => OrderStatus.placed,
  );

  /// The happy path shown in timelines.
  static const timeline = [
    placed,
    accepted,
    preparing,
    ready,
    pickedUp,
    delivered,
  ];

  bool get isActive => this != delivered && this != cancelled;

  /// Orders a driver may claim (restaurant has accepted, no driver yet).
  bool get isClaimableByDriver =>
      this == accepted || this == preparing || this == ready;

  Color color(ColorScheme scheme) => switch (this) {
    pendingPayment => Colors.grey,
    placed => Colors.blue,
    accepted => Colors.indigo,
    preparing => Colors.orange,
    ready => Colors.teal,
    pickedUp => Colors.purple,
    delivered => Colors.green,
    cancelled => scheme.error,
  };
}

enum PaymentMethod {
  cash('cash', 'Cash on delivery', 'كاش عند الاستلام', Icons.payments_outlined),
  stripe('stripe', 'Card (Stripe)', 'بطاقة (Stripe)', Icons.credit_card),
  paymob(
    'paymob',
    'Card / wallet (Paymob)',
    'بطاقة / محفظة (Paymob)',
    Icons.account_balance_wallet,
  );

  const PaymentMethod(this.value, this._en, this._ar, this.icon);
  final String value;
  final String _en;
  final String _ar;
  String get label => tr(_en, _ar);
  final IconData icon;

  static PaymentMethod fromValue(String? value) => PaymentMethod.values
      .firstWhere((m) => m.value == value, orElse: () => PaymentMethod.cash);
}

enum PaymentStatus {
  unpaid('unpaid', 'Unpaid', 'غير مدفوع'),
  paid('paid', 'Paid', 'مدفوع'),
  failed('failed', 'Payment failed', 'فشل الدفع'),
  refunded('refunded', 'Refunded', 'مسترد');

  const PaymentStatus(this.value, this._en, this._ar);
  final String value;
  final String _en;
  final String _ar;
  String get label => tr(_en, _ar);

  static PaymentStatus fromValue(String? value) => PaymentStatus.values
      .firstWhere((s) => s.value == value, orElse: () => PaymentStatus.unpaid);
}
