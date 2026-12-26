import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

import '../../providers.dart';
import '../settings/restaurant_form.dart';

/// Shown to a restaurant account that hasn't created its restaurant yet.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Register your restaurant', 'سجّل مطعمك')),
        actions: [
          const LanguageSwitch(),
          TextButton(
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
            child: Text(tr('Sign out', 'خروج')),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      tr('Welcome! 👋', 'أهلاً بيك! 👋'),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr(
                        'Add your restaurant details so customers can find it in the app.',
                        'اكتب بيانات مطعمك عشان يظهر للعملاء في التطبيق.',
                      ),
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 20),
                    RestaurantForm(
                      submitLabel: tr('Create restaurant', 'إنشاء المطعم'),
                      onSubmit: (d) async {
                        await ref
                            .read(restaurantRepositoryProvider)
                            .createMyRestaurant(
                              name: d.name,
                              description: d.description,
                              cuisine: d.cuisine,
                              address: d.address,
                              lat: d.location.latitude,
                              lng: d.location.longitude,
                              deliveryFee: d.deliveryFee,
                              minOrder: d.minOrder,
                              etaMinutes: d.etaMinutes,
                            );
                        ref.invalidate(myRestaurantsProvider);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
