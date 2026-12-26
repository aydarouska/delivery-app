import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import 'features/menu/menu_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/orders/orders_board_screen.dart';
import 'features/settings/settings_screen.dart';
import 'providers.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final authListenable = AuthListenable(client);
  ref.onDispose(authListenable.dispose);

  return GoRouter(
    initialLocation: '/orders',
    refreshListenable: authListenable,
    redirect: (context, state) {
      final signedIn = client.auth.currentUser != null;
      final atLogin = state.matchedLocation == '/login';
      if (!signedIn) return atLogin ? null : '/login';
      if (atLogin) return '/orders';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (_, _) => const AuthScreen(
          role: UserRole.restaurant,
          title: _loginTitle,
          icon: Icons.storefront_rounded,
          demoEmail: 'restaurant@demo.app',
        ),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            _DashboardShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: '/orders',
            builder: (_, _) => const OrdersBoardScreen(),
          ),
          GoRoute(path: '/menu', builder: (_, _) => const MenuScreen()),
          GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
        ],
      ),
    ],
  );
});

String _loginTitle() => tr('Restaurant Dashboard', 'لوحة تحكم المطعم');

/// Side navigation + "create your restaurant" gate for new accounts.
class _DashboardShell extends ConsumerWidget {
  const _DashboardShell({required this.location, required this.child});
  final String location;
  final Widget child;

  static const _tabs = ['/orders', '/menu', '/settings'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurant = ref.watch(myRestaurantProvider);
    return restaurant.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        body: ErrorView(
          message: friendlyError(e),
          onRetry: () => ref.invalidate(myRestaurantProvider),
        ),
      ),
      data: (r) {
        if (r == null) return const OnboardingScreen();
        final wide = MediaQuery.sizeOf(context).width >= 720;
        final index = _tabs.indexOf(location).clamp(0, 2);
        void go(int i) => context.go(_tabs[i]);

        if (!wide) {
          return Scaffold(
            body: child,
            bottomNavigationBar: NavigationBar(
              selectedIndex: index,
              onDestinationSelected: go,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.receipt_long),
                  label: tr('Orders', 'الطلبات'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.restaurant_menu),
                  label: tr('Menu', 'المنيو'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.settings),
                  label: tr('Settings', 'الإعدادات'),
                ),
              ],
            ),
          );
        }
        return Scaffold(
          body: Row(
            children: [
              NavigationRail(
                selectedIndex: index,
                onDestinationSelected: go,
                labelType: NavigationRailLabelType.all,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        child: Text(
                          r.name.characters.first,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: 80,
                        child: Text(
                          r.name,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                trailing: const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: LanguageToggleButton(),
                ),
                destinations: [
                  NavigationRailDestination(
                    icon: const Icon(Icons.receipt_long_outlined),
                    selectedIcon: const Icon(Icons.receipt_long),
                    label: Text(tr('Orders', 'الطلبات')),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.restaurant_menu_outlined),
                    selectedIcon: const Icon(Icons.restaurant_menu),
                    label: Text(tr('Menu', 'المنيو')),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.settings_outlined),
                    selectedIcon: const Icon(Icons.settings),
                    label: Text(tr('Settings', 'الإعدادات')),
                  ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: child),
            ],
          ),
        );
      },
    );
  }
}
