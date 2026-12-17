import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/order.dart';

/// Live driver location: the driver app writes, customer & restaurant read.
class TrackingRepository {
  TrackingRepository(this._client);
  final SupabaseClient _client;

  /// Called by the driver app every few seconds while on a delivery.
  Future<void> publishLocation({
    required double lat,
    required double lng,
    double? heading,
    String? orderId,
  }) =>
      _client.from('driver_locations').upsert({
        'driver_id': _client.auth.currentUser!.id,
        'order_id': orderId,
        'lat': lat,
        'lng': lng,
        'heading': heading,
      });

  /// Live position of the driver assigned to [orderId].
  /// Emits `null` until the driver shares a location.
  Stream<DriverLocation?> watchDriverForOrder(String orderId) => _client
      .from('driver_locations')
      .stream(primaryKey: ['driver_id'])
      .eq('order_id', orderId)
      .map((rows) => rows.isEmpty ? null : DriverLocation.fromJson(rows.first));
}
