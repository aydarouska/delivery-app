import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../providers.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(myOrdersProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr('My orders', 'طلباتي'))),
      body: AsyncValueView(
        value: orders,
        onRetry: () => ref.invalidate(myOrdersProvider),
        data: (list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_outlined,
              title: tr('No orders yet', 'لسه معملتش طلبات'),
              subtitle: tr(
                'Pick a restaurant and place your first order',
                'اختار مطعم واطلب أول طلب ليك',
              ),
            );
          }
          final active = list.where((o) => o.status.isActive).toList();
          final past = list.where((o) => !o.status.isActive).toList();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (active.isNotEmpty) ...[
                _Header(tr('Active orders', 'طلبات جارية')),
                for (final o in active) _OrderCard(o),
              ],
              if (past.isNotEmpty) ...[
                _Header(tr('Past orders', 'طلبات سابقة')),
                for (final o in past) _OrderCard(o),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    ),
  );
}

class _OrderCard extends StatelessWidget {
  const _OrderCard(this.order);
  final Order order;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          onTap: () => context.push('/order/${order.id}'),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          title: Text(
            order.restaurant?.name ?? tr('Order', 'طلب'),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${shortId(order.id)} • '
                  '${tr(order.itemCount == 1 ? '1 item' : '${order.itemCount} items', '${order.itemCount} صنف')} • '
                  '${timeAgo(order.createdAt)}',
                ),
                const SizedBox(height: 6),
                StatusChip(status: order.status),
              ],
            ),
          ),
          trailing: Text(
            formatMoney(order.total),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}
