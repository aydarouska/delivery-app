import 'package:latlong2/latlong.dart';

import '../utils/json.dart';
import 'order_status.dart';
import 'profile.dart';

class OrderItem {
  const OrderItem({
    required this.id,
    required this.menuItemId,
    required this.name,
    required this.unitPrice,
    required this.quantity,
  });

  final String id;
  final String? menuItemId;
  final String name;
  final double unitPrice;
  final int quantity;

  double get total => unitPrice * quantity;

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
        id: json['id'] as String,
        menuItemId: json['menu_item_id'] as String?,
        name: (json['name'] as String?) ?? '',
        unitPrice: toDouble(json['unit_price']),
        quantity: toInt(json['quantity'], 1),
      );
}

/// Restaurant fields embedded in an order (for drivers and tracking).
class OrderRestaurant {
  const OrderRestaurant({
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
  });

  final String name;
  final String address;
  final double lat;
  final double lng;

  LatLng get location => LatLng(lat, lng);

  static OrderRestaurant? fromJson(Map<String, dynamic>? json) => json == null
      ? null
      : OrderRestaurant(
          name: (json['name'] as String?) ?? '',
          address: (json['address'] as String?) ?? '',
          lat: toDouble(json['lat']),
          lng: toDouble(json['lng']),
        );
}

class Order {
  const Order({
    required this.id,
    required this.customerId,
    required this.restaurantId,
    required this.status,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.deliveryAddress,
    required this.deliveryLat,
    required this.deliveryLng,
    required this.createdAt,
    required this.updatedAt,
    this.driverId,
    this.notes,
    this.items = const [],
    this.restaurant,
    this.customer,
    this.driver,
  });

  final String id;
  final String customerId;
  final String restaurantId;
  final String? driverId;
  final OrderStatus status;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final String deliveryAddress;
  final double deliveryLat;
  final double deliveryLng;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<OrderItem> items;
  final OrderRestaurant? restaurant;
  final ContactInfo? customer;
  final ContactInfo? driver;

  LatLng get destination => LatLng(deliveryLat, deliveryLng);

  int get itemCount => items.fold(0, (sum, i) => sum + i.quantity);

  /// Columns + embedded relations used everywhere orders are fetched.
  static const selectQuery = '*, '
      'order_items(*), '
      'restaurant:restaurants(name, address, lat, lng), '
      'customer:profiles!orders_customer_id_fkey(full_name, phone), '
      'driver:profiles!orders_driver_id_fkey(full_name, phone)';

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id'] as String,
        customerId: json['customer_id'] as String,
        restaurantId: json['restaurant_id'] as String,
        driverId: json['driver_id'] as String?,
        status: OrderStatus.fromValue(json['status'] as String?),
        subtotal: toDouble(json['subtotal']),
        deliveryFee: toDouble(json['delivery_fee']),
        total: toDouble(json['total']),
        paymentMethod:
            PaymentMethod.fromValue(json['payment_method'] as String?),
        paymentStatus:
            PaymentStatus.fromValue(json['payment_status'] as String?),
        deliveryAddress: (json['delivery_address'] as String?) ?? '',
        deliveryLat: toDouble(json['delivery_lat']),
        deliveryLng: toDouble(json['delivery_lng']),
        notes: json['notes'] as String?,
        createdAt: toDate(json['created_at']),
        updatedAt: toDate(json['updated_at']),
        items: asMapList(json['order_items']).map(OrderItem.fromJson).toList(),
        restaurant: OrderRestaurant.fromJson(asMap(json['restaurant'])),
        customer: ContactInfo.fromJson(asMap(json['customer'])),
        driver: ContactInfo.fromJson(asMap(json['driver'])),
      );
}

class DriverLocation {
  const DriverLocation({
    required this.driverId,
    required this.lat,
    required this.lng,
    required this.updatedAt,
    this.orderId,
    this.heading,
  });

  final String driverId;
  final String? orderId;
  final double lat;
  final double lng;
  final double? heading;
  final DateTime updatedAt;

  LatLng get position => LatLng(lat, lng);

  factory DriverLocation.fromJson(Map<String, dynamic> json) => DriverLocation(
        driverId: json['driver_id'] as String,
        orderId: json['order_id'] as String?,
        lat: toDouble(json['lat']),
        lng: toDouble(json['lng']),
        heading: toDoubleOrNull(json['heading']),
        updatedAt: toDate(json['updated_at']),
      );
}
