import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  group('Order.fromJson', () {
    final json = {
      'id': 'a1b2c3d4-0000-0000-0000-000000000000',
      'customer_id': 'c1',
      'restaurant_id': 'r1',
      'driver_id': null,
      'status': 'picked_up',
      'subtotal': 260, // PostgREST may send numerics as int
      'delivery_fee': '20.00', // ...or as string
      'total': 280.0,
      'payment_method': 'paymob',
      'payment_status': 'paid',
      'delivery_address': 'الزمالك',
      'delivery_lat': 30.06,
      'delivery_lng': 31.22,
      'notes': null,
      'created_at': '2026-11-30T10:00:00Z',
      'updated_at': '2026-11-30T10:05:00Z',
      'order_items': [
        {
          'id': 'i1',
          'menu_item_id': 'm1',
          'name': 'كفتة',
          'unit_price': 130,
          'quantity': 2,
        },
      ],
      'restaurant': {
        'name': 'بيت المشويات',
        'address': 'x',
        'lat': 30.05,
        'lng': 31.21,
      },
      'customer': {'full_name': 'أحمد', 'phone': '010'},
      'driver': null,
    };

    test('parses scalars, enums and numeric formats', () {
      final o = Order.fromJson(json);
      expect(o.status, OrderStatus.pickedUp);
      expect(o.paymentMethod, PaymentMethod.paymob);
      expect(o.paymentStatus, PaymentStatus.paid);
      expect(o.subtotal, 260);
      expect(o.deliveryFee, 20);
      expect(o.total, 280);
      expect(o.driver, isNull);
    });

    test('parses embedded relations', () {
      final o = Order.fromJson(json);
      expect(o.items.single.total, 260);
      expect(o.itemCount, 2);
      expect(o.restaurant!.name, 'بيت المشويات');
      expect(o.customer!.fullName, 'أحمد');
    });
  });

  group('OrderStatus', () {
    test('round-trips database values', () {
      for (final s in OrderStatus.values) {
        expect(OrderStatus.fromValue(s.value), s);
      }
    });

    test('only accepted/preparing/ready are claimable by drivers', () {
      final claimable = OrderStatus.values.where((s) => s.isClaimableByDriver);
      expect(claimable, [
        OrderStatus.accepted,
        OrderStatus.preparing,
        OrderStatus.ready,
      ]);
    });

    test('delivered and cancelled are not active', () {
      expect(OrderStatus.delivered.isActive, isFalse);
      expect(OrderStatus.cancelled.isActive, isFalse);
      expect(OrderStatus.placed.isActive, isTrue);
    });
  });

  group('geo', () {
    test('ETA grows with distance and is at least one minute', () {
      const a = LatLng(30.0444, 31.2357);
      const near = LatLng(30.0450, 31.2360);
      const far = LatLng(30.0911, 31.3226); // ~10 km
      expect(estimateEtaMinutes([a, near]), 1);
      final eta = estimateEtaMinutes([a, far]);
      expect(eta, inInclusiveRange(25, 45));
    });
  });

  test('shortId', () {
    expect(shortId('a1b2c3d4-0000'), '#A1B2C3');
  });
}
