import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/order.dart';
import '../models/order_status.dart';

/// One line in the cart sent to `place_order`. Prices are NOT sent:
/// the database computes them from the menu so they can't be tampered with.
class OrderLine {
  const OrderLine({required this.menuItemId, required this.quantity});
  final String menuItemId;
  final int quantity;

  Map<String, dynamic> toJson() => {
    'menu_item_id': menuItemId,
    'quantity': quantity,
  };
}

class OrderRepository {
  OrderRepository(this._client);
  final SupabaseClient _client;

  String get _uid => _client.auth.currentUser!.id;

  // ---------- Commands (all validated server-side) ----------

  Future<Order> placeOrder({
    required String restaurantId,
    required List<OrderLine> lines,
    required String deliveryAddress,
    required double lat,
    required double lng,
    required PaymentMethod paymentMethod,
    String? notes,
  }) async {
    final row = await _client.rpc(
      'place_order',
      params: {
        'p_restaurant_id': restaurantId,
        'p_items': lines.map((l) => l.toJson()).toList(),
        'p_delivery_address': deliveryAddress,
        'p_delivery_lat': lat,
        'p_delivery_lng': lng,
        'p_payment_method': paymentMethod.value,
        'p_notes': notes,
      },
    );
    return Order.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<void> updateStatus(String orderId, OrderStatus status) => _client.rpc(
    'update_order_status',
    params: {'p_order_id': orderId, 'p_status': status.value},
  );

  Future<void> acceptDelivery(String orderId) =>
      _client.rpc('accept_delivery', params: {'p_order_id': orderId});

  // ---------- Queries ----------

  Future<Order> fetchOrder(String orderId) async {
    final row = await _client
        .from('orders')
        .select(Order.selectQuery)
        .eq('id', orderId)
        .single();
    return Order.fromJson(row);
  }

  Future<List<Order>> _fetchWhere(
    String column,
    Object value, {
    int limit = 100,
  }) async {
    final rows = await _client
        .from('orders')
        .select(Order.selectQuery)
        .eq(column, value)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(Order.fromJson).toList();
  }

  // ---------- Realtime ----------
  //
  // Realtime gives us the changed row only (no joins). We use it as a
  // "something changed" signal and re-fetch the full order with its items,
  // restaurant and contacts. RLS applies to both, so users only see their rows.

  /// A single order, live (customer tracking screen).
  Stream<Order> watchOrder(String orderId) => _client
      .from('orders')
      .stream(primaryKey: ['id'])
      .eq('id', orderId)
      .asyncMap((_) => fetchOrder(orderId));

  /// The signed-in customer's orders, newest first.
  Stream<List<Order>> watchMyOrders() => _client
      .from('orders')
      .stream(primaryKey: ['id'])
      .eq('customer_id', _uid)
      .asyncMap((_) => _fetchWhere('customer_id', _uid));

  /// Restaurant dashboard: every order of the restaurant except unpaid ones.
  Stream<List<Order>> watchRestaurantOrders(String restaurantId) => _client
      .from('orders')
      .stream(primaryKey: ['id'])
      .eq('restaurant_id', restaurantId)
      .asyncMap((_) => _fetchWhere('restaurant_id', restaurantId, limit: 200))
      .map(
        (orders) => orders
            .where((o) => o.status != OrderStatus.pendingPayment)
            .toList(),
      );

  /// Dashboard: orders of all given branches still waiting to be accepted.
  Stream<List<Order>> watchNewOrders(List<String> restaurantIds) => _client
      .from('orders')
      .stream(primaryKey: ['id'])
      .inFilter('restaurant_id', restaurantIds)
      .asyncMap((_) async {
        final rows = await _client
            .from('orders')
            .select(Order.selectQuery)
            .inFilter('restaurant_id', restaurantIds)
            .eq('status', OrderStatus.placed.value)
            .order('created_at', ascending: false);
        return rows.map(Order.fromJson).toList();
      });

  /// Driver: orders accepted by a restaurant that no driver has claimed yet.
  Stream<List<Order>> watchAvailableDeliveries() => _client
      .from('orders')
      .stream(primaryKey: ['id'])
      .inFilter('status', ['accepted', 'preparing', 'ready'])
      .asyncMap((_) async {
        final rows = await _client
            .from('orders')
            .select(Order.selectQuery)
            .isFilter('driver_id', null)
            .inFilter('status', ['accepted', 'preparing', 'ready'])
            .order('created_at');
        return rows.map(Order.fromJson).toList();
      });

  /// Driver: their own deliveries (active first, then history).
  Stream<List<Order>> watchMyDeliveries() => _client
      .from('orders')
      .stream(primaryKey: ['id'])
      .eq('driver_id', _uid)
      .asyncMap((_) => _fetchWhere('driver_id', _uid));
}
