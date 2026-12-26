import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../providers.dart';
import '../cart/cart_bar.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => ref.read(restaurantSearchProvider.notifier).set(value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final restaurants = ref.watch(restaurantsProvider);
    final profile = ref.watch(currentProfileProvider).value;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(restaurantsProvider.future),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tr('Hi', 'أهلاً')} ${profile?.fullName.split(' ').first ?? ''} 👋',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(
                          'What would you like to eat today?',
                          'عايز تاكل إيه النهارده؟',
                        ),
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        onChanged: _onSearch,
                        decoration: InputDecoration(
                          hintText: tr(
                            'Search for a restaurant or cuisine',
                            'دوّر على مطعم أو نوع أكل',
                          ),
                          prefixIcon: const Icon(Icons.search),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              restaurants.when(
                loading: () => const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => SliverFillRemaining(
                  child: ErrorView(
                    message: friendlyError(e),
                    onRetry: () => ref.invalidate(restaurantsProvider),
                  ),
                ),
                data: (list) => list.isEmpty
                    ? SliverFillRemaining(
                        child: EmptyState(
                          icon: Icons.search_off,
                          title: tr(
                            'No restaurants match your search',
                            'مفيش مطاعم بالاسم ده',
                          ),
                        ),
                      )
                    : SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        sliver: SliverList.separated(
                          itemCount: list.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) => _RestaurantCard(list[i]),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
      bottomSheet: const CartBar(),
    );
  }
}

class _RestaurantCard extends StatelessWidget {
  const _RestaurantCard(this.restaurant);
  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/restaurant/${r.id}'),
        child: Opacity(
          opacity: r.isOpen ? 1 : 0.5,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                NetImage(url: r.imageUrl, width: 84, height: 84),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              r.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (!r.isOpen)
                            Chip(
                              label: Text(tr('Closed', 'مقفول')),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        r.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        children: [
                          _Meta(
                            Icons.star_rounded,
                            r.rating.toStringAsFixed(1),
                            color: Colors.amber,
                          ),
                          _Meta(
                            Icons.schedule,
                            tr('${r.etaMinutes} min', '${r.etaMinutes} دقيقة'),
                          ),
                          _Meta(
                            Icons.delivery_dining,
                            formatMoney(r.deliveryFee),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.icon, this.text, {this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: color ?? Colors.grey.shade600),
      const SizedBox(width: 3),
      Text(text, style: const TextStyle(fontSize: 12)),
    ],
  );
}
