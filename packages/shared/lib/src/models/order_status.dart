import 'package:flutter/material.dart';

/// Mirrors the `order_status` enum in the database.
///
/// Lifecycle:
/// pending_payment → placed → accepted → preparing → ready → picked_up → delivered
/// (cancelled can happen before pickup)
enum OrderStatus {
  pendingPayment('pending_payment', 'في انتظار الدفع', Icons.credit_card),
  placed('placed', 'طلب جديد', Icons.receipt_long),
  accepted('accepted', 'تم قبول الطلب', Icons.thumb_up_alt_outlined),
  preparing('preparing', 'جاري التحضير', Icons.soup_kitchen_outlined),
  ready('ready', 'جاهز للاستلام', Icons.shopping_bag_outlined),
  pickedUp('picked_up', 'المندوب في الطريق', Icons.delivery_dining),
  delivered('delivered', 'تم التوصيل', Icons.check_circle_outline),
  cancelled('cancelled', 'ملغي', Icons.cancel_outlined);

  const OrderStatus(this.value, this.label, this.icon);

  final String value;
  final String label;
  final IconData icon;

  static OrderStatus fromValue(String? value) => OrderStatus.values
      .firstWhere((s) => s.value == value, orElse: () => OrderStatus.placed);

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
  cash('cash', 'كاش عند الاستلام', Icons.payments_outlined),
  stripe('stripe', 'بطاقة (Stripe)', Icons.credit_card),
  paymob('paymob', 'بطاقة / محفظة (Paymob)', Icons.account_balance_wallet);

  const PaymentMethod(this.value, this.label, this.icon);
  final String value;
  final String label;
  final IconData icon;

  static PaymentMethod fromValue(String? value) => PaymentMethod.values
      .firstWhere((m) => m.value == value, orElse: () => PaymentMethod.cash);
}

enum PaymentStatus {
  unpaid('unpaid', 'غير مدفوع'),
  paid('paid', 'مدفوع'),
  failed('failed', 'فشل الدفع'),
  refunded('refunded', 'مسترد');

  const PaymentStatus(this.value, this.label);
  final String value;
  final String label;

  static PaymentStatus fromValue(String? value) => PaymentStatus.values
      .firstWhere((s) => s.value == value, orElse: () => PaymentStatus.unpaid);
}
