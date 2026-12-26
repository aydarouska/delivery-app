import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

import '../../providers.dart';
import '../cart/cart_bar.dart';
import '../cart/cart_controller.dart';

class RestaurantScreen extends ConsumerWidget {
  const RestaurantScreen({super.key, required this.restaurantId});
  final String restaurantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurant = ref.watch(restaurantProvider(restaurantId));
    return Scaffold(
      body: AsyncValueView(
        value: restaurant,
        onRetry: () => ref.invalidate(restaurantProvider(restaurantId)),
        data: (r) => _RestaurantBody(restaurant: r),
      ),
      bottomSheet: const CartBar(),
    );
  }
}

class _RestaurantBody extends ConsumerWidget {
  const _RestaurantBody({required this.restaurant});
  final Restaurant restaurant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menu = ref.watch(menuProvider(restaurant.id));
    final r = restaurant;
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 180,
          flexibleSpace: FlexibleSpaceBar(
            title: Text(r.name),
            background: NetImage(url: r.imageUrl, radius: 0),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.description),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 16),
                    const SizedBox(width: 4),
                    Expanded(child: Text(r.address)),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(
                      avatar: const Icon(
                        Icons.star_rounded,
                        color: Colors.amber,
                      ),
                      label: Text(r.rating.toStringAsFixed(1)),
                    ),
                    Chip(
                      avatar: const Icon(Icons.schedule),
                      label: Text(
                        tr('${r.etaMinutes} min', '${r.etaMinutes} دقيقة'),
                      ),
                    ),
                    Chip(
                      avatar: const Icon(Icons.delivery_dining),
                      label: Text(
                        tr(
                          'Delivery ${formatMoney(r.deliveryFee)}',
                          'توصيل ${formatMoney(r.deliveryFee)}',
                        ),
                      ),
                    ),
                    if (r.minOrder > 0)
                      Chip(
                        label: Text(
                          tr(
                            'Minimum order ${formatMoney(r.minOrder)}',
                            'أقل طلب ${formatMoney(r.minOrder)}',
                          ),
                        ),
                      ),
                  ],
                ),
                if (!r.isOpen) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: ListTile(
                      leading: const Icon(Icons.lock_clock),
                      title: Text(
                        tr(
                          'The restaurant is closed right now. You can still browse the menu.',
                          'المطعم مقفول دلوقتي، تقدر تتفرج على المنيو بس.',
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        ...menu.when(
          loading: () => [
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
          ],
          error: (e, _) => [
            SliverToBoxAdapter(child: ErrorView(message: friendlyError(e))),
          ],
          data: (items) => _menuSlivers(items),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 110)),
      ],
    );
  }

  List<Widget> _menuSlivers(List<MenuItem> items) {
    final byCategory = <String, List<MenuItem>>{};
    for (final item in items) {
      byCategory.putIfAbsent(item.category, () => []).add(item);
    }
    return [
      for (final entry in byCategory.entries) ...[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              entry.key,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        SliverList.list(
          children: [
            for (final item in entry.value)
              _MenuItemTile(restaurant: restaurant, item: item),
          ],
        ),
      ],
    ];
  }
}

class _MenuItemTile extends ConsumerWidget {
  const _MenuItemTile({required this.restaurant, required this.item});
  final Restaurant restaurant;
  final MenuItem item;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final cart = ref.read(cartProvider.notifier);
    if (cart.add(restaurant, item)) return;
    final replace = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Start a new cart?', 'تبدأ سلة جديدة؟')),
        content: Text(
          tr(
            'Your cart has items from another restaurant. If you continue, it will be cleared.',
            'السلة فيها أكل من مطعم تاني. لو كمّلت، هتتمسح وتبدأ من المطعم ده.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('No', 'لأ')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Yes, start new', 'أيوه، ابدأ جديدة')),
          ),
        ],
      ),
    );
    if (replace == true) cart.startNewCart(restaurant, item);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qty = ref.watch(cartProvider.select((c) => c.quantityOf(item.id)));
    final canOrder = restaurant.isOpen && item.isAvailable;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (item.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.description,
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      item.isAvailable
                          ? formatMoney(item.price)
                          : tr('Currently unavailable', 'غير متاح حالياً'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: item.isAvailable
                            ? Theme.of(context).colorScheme.primary
                            : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                children: [
                  NetImage(
                    url: item.imageUrl,
                    width: 72,
                    height: 72,
                    icon: Icons.lunch_dining,
                  ),
                  const SizedBox(height: 6),
                  if (qty == 0)
                    FilledButton.tonal(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(72, 34),
                      ),
                      onPressed: canOrder ? () => _add(context, ref) : null,
                      child: Text(tr('Add', 'أضف')),
                    )
                  else
                    _QtyStepper(
                      qty: qty,
                      onAdd: () => _add(context, ref),
                      onRemove: () =>
                          ref.read(cartProvider.notifier).decrement(item.id),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({
    required this.qty,
    required this.onAdd,
    required this.onRemove,
  });
  final int qty;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.remove, size: 18),
            onPressed: onRemove,
          ),
          Text('$qty', style: const TextStyle(fontWeight: FontWeight.w800)),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add, size: 18),
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}
