import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

/// Every branch the signed-in user manages (empty → onboarding).
final myRestaurantsProvider = FutureProvider<List<Restaurant>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(restaurantRepositoryProvider).fetchMyRestaurants();
});

/// Id of the branch picked in the dashboard; null means the first one.
class SelectedBranch extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String restaurantId) => state = restaurantId;
}

final selectedBranchProvider = NotifierProvider<SelectedBranch, String?>(
  SelectedBranch.new,
);

/// The branch shown on every dashboard screen.
final myRestaurantProvider = Provider<Restaurant?>((ref) {
  final branches = ref.watch(myRestaurantsProvider).value ?? const [];
  final selected = ref.watch(selectedBranchProvider);
  for (final branch in branches) {
    if (branch.id == selected) return branch;
  }
  return branches.firstOrNull;
});

/// Orders waiting to be accepted in any branch (alerts and branch badges).
final newOrdersProvider = StreamProvider<List<Order>>((ref) {
  // Joined ids, so an unrelated branch edit doesn't reopen the stream.
  final ids = ref.watch(
    myRestaurantsProvider.select(
      (branches) => (branches.value ?? const []).map((b) => b.id).join(','),
    ),
  );
  if (ids.isEmpty) return Stream.value(const []);
  return ref.watch(orderRepositoryProvider).watchNewOrders(ids.split(','));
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
