import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

/// The restaurant owned by the signed-in user (null → onboarding).
final myRestaurantProvider = FutureProvider<Restaurant?>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(restaurantRepositoryProvider).fetchMyRestaurant();
});

final restaurantOrdersProvider = StreamProvider.autoDispose
    .family<List<Order>, String>(
      (ref, restaurantId) => ref
          .watch(orderRepositoryProvider)
          .watchRestaurantOrders(restaurantId),
    );

final dashboardMenuProvider = StreamProvider.autoDispose
    .family<List<MenuItem>, String>(
      (ref, restaurantId) =>
          ref.watch(restaurantRepositoryProvider).watchMenu(restaurantId),
    );

final driverLocationProvider = StreamProvider.autoDispose
    .family<DriverLocation?, String>(
      (ref, orderId) =>
          ref.watch(trackingRepositoryProvider).watchDriverForOrder(orderId),
    );
