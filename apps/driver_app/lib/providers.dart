import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

final availableDeliveriesProvider = StreamProvider.autoDispose<List<Order>>(
  (ref) => ref.watch(orderRepositoryProvider).watchAvailableDeliveries(),
);

final myDeliveriesProvider = StreamProvider.autoDispose<List<Order>>(
  (ref) => ref.watch(orderRepositoryProvider).watchMyDeliveries(),
);

/// The delivery in progress, if any.
final activeDeliveryProvider = Provider.autoDispose<Order?>((ref) {
  final mine = ref.watch(myDeliveriesProvider).value ?? const [];
  for (final o in mine) {
    if (o.status.isActive) return o;
  }
  return null;
});

final deliveryProvider = StreamProvider.autoDispose.family<Order, String>(
  (ref, id) => ref.watch(orderRepositoryProvider).watchOrder(id),
);
