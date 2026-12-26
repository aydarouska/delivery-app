import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../providers.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deliveries = ref.watch(myDeliveriesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr('My deliveries', 'توصيلاتي'))),
      body: AsyncValueView(
        value: deliveries,
        data: (list) {
          final delivered = list
              .where((o) => o.status == OrderStatus.delivered)
              .toList();
          final earnings = delivered.fold<double>(
            0,
            (s, o) => s + o.deliveryFee,
          );
          final now = DateTime.now();
          final today = delivered.where(
            (o) =>
                o.updatedAt.year == now.year &&
                o.updatedAt.month == now.month &&
                o.updatedAt.day == now.day,
          );
          final todayEarnings = today.fold<double>(
            0,
            (s, o) => s + o.deliveryFee,
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Stat(
                      tr('Earned today', 'أرباح النهارده'),
                      formatMoney(todayEarnings),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Stat(
                      tr('Total earned', 'إجمالي الأرباح'),
                      formatMoney(earnings),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Stat(
                      tr('Deliveries', 'توصيلات'),
                      '${delivered.length}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (list.isEmpty)
                EmptyState(
                  icon: Icons.history,
                  title: tr('No deliveries yet', 'لسه معملتش توصيلات'),
                ),
              for (final o in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      onTap: o.status.isActive
                          ? () => context.push('/delivery/${o.id}')
                          : null,
                      title: Text(
                        o.restaurant?.name ?? '',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${shortId(o.id)} • ${formatDateTime(o.createdAt)}',
                            ),
                            const SizedBox(height: 6),
                            StatusChip(status: o.status),
                          ],
                        ),
                      ),
                      trailing: Text(
                        formatMoney(o.deliveryFee),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
          const SizedBox(height: 4),
          FittedBox(
            child: Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    ),
  );
}
