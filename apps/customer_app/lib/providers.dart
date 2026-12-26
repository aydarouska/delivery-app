import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

final restaurantSearchProvider = NotifierProvider<RestaurantSearch, String>(
  RestaurantSearch.new,
);

class RestaurantSearch extends Notifier<String> {
  @override
  String build() => '';
  void set(String value) => state = value;
}

final restaurantsProvider = FutureProvider<List<Restaurant>>((ref) {
  final search = ref.watch(restaurantSearchProvider);
  return ref
      .watch(restaurantRepositoryProvider)
      .fetchRestaurants(search: search);
});

final restaurantProvider = FutureProvider.autoDispose
    .family<Restaurant, String>(
      (ref, id) => ref.watch(restaurantRepositoryProvider).fetchRestaurant(id),
    );

final menuProvider = StreamProvider.autoDispose.family<List<MenuItem>, String>(
  (ref, restaurantId) =>
      ref.watch(restaurantRepositoryProvider).watchMenu(restaurantId),
);

final myOrdersProvider = StreamProvider.autoDispose<List<Order>>(
  (ref) => ref.watch(orderRepositoryProvider).watchMyOrders(),
);

final orderProvider = StreamProvider.autoDispose.family<Order, String>(
  (ref, id) => ref.watch(orderRepositoryProvider).watchOrder(id),
);

final driverLocationProvider = StreamProvider.autoDispose
    .family<DriverLocation?, String>(
      (ref, orderId) =>
          ref.watch(trackingRepositoryProvider).watchDriverForOrder(orderId),
    );
