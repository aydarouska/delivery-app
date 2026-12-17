import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

import '../../providers.dart';
import 'restaurant_form.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurant = ref.watch(myRestaurantProvider).value;
    if (restaurant == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(
        title: const Text('إعدادات المطعم'),
        actions: [
          TextButton.icon(
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('تسجيل خروج'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: RestaurantForm(
                  key: ValueKey(restaurant.id),
                  initial: restaurant,
                  submitLabel: 'حفظ التعديلات',
                  onSubmit: (d) async {
                    await ref.read(restaurantRepositoryProvider).updateRestaurant(
                          Restaurant(
                            id: restaurant.id,
                            ownerId: restaurant.ownerId,
                            name: d.name,
                            description: d.description,
                            cuisine: d.cuisine,
                            imageUrl: d.imageUrl,
                            address: d.address,
                            lat: d.location.latitude,
                            lng: d.location.longitude,
                            deliveryFee: d.deliveryFee,
                            minOrder: d.minOrder,
                            etaMinutes: d.etaMinutes,
                            isOpen: restaurant.isOpen,
                            rating: restaurant.rating,
                          ),
                        );
                    ref.invalidate(myRestaurantProvider);
                    if (context.mounted) showSnack(context, 'اتحفظت التعديلات ✅');
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
