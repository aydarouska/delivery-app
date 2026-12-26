import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/profile.dart';
import 'services/auth_repository.dart';
import 'services/order_repository.dart';
import 'services/push_repository.dart';
import 'services/restaurant_repository.dart';
import 'services/tracking_repository.dart';

final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

final authRepositoryProvider = Provider(
  (ref) => AuthRepository(ref.watch(supabaseClientProvider)),
);
final restaurantRepositoryProvider = Provider(
  (ref) => RestaurantRepository(ref.watch(supabaseClientProvider)),
);
final orderRepositoryProvider = Provider(
  (ref) => OrderRepository(ref.watch(supabaseClientProvider)),
);
final trackingRepositoryProvider = Provider(
  (ref) => TrackingRepository(ref.watch(supabaseClientProvider)),
);
final pushRepositoryProvider = Provider(
  (ref) => PushRepository(ref.watch(supabaseClientProvider)),
);

/// Emits on every sign-in / sign-out / token refresh.
final authStateProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

/// The signed-in user's profile (null when signed out).
final currentProfileProvider = FutureProvider<Profile?>((ref) async {
  ref.watch(authStateProvider);
  return ref.watch(authRepositoryProvider).fetchMyProfile();
});
