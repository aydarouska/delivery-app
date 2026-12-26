import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../providers.dart';

/// Shows an alert when an order arrives in any branch. Its button opens the
/// orders board of that branch.
void listenForNewOrders(BuildContext context, WidgetRef ref) {
  ref.listen(newOrdersProvider, (previous, next) {
    final before = previous?.value?.map((o) => o.id).toSet();
    final now = next.value;
    if (before == null || now == null) return;
    final fresh = now.where((o) => !before.contains(o.id)).firstOrNull;
    if (fresh == null) return;

    SystemSound.play(SystemSoundType.alert);
    final id = shortId(fresh.id);
    final branch = fresh.restaurant?.name ?? '';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 8),
          persist: false,
          content: Text(
            tr('🔔 New order $id • $branch', '🔔 وصل طلب جديد $id • $branch'),
          ),
          action: SnackBarAction(
            label: tr('View', 'افتحه'),
            onPressed: () {
              ref
                  .read(selectedBranchProvider.notifier)
                  .select(fresh.restaurantId);
              context.go('/orders');
            },
          ),
        ),
      );
  });
}

/// Restaurant avatar at the top of the side bar. Opens the branch list when
/// the account manages more than one branch.
class BranchRailHeader extends ConsumerWidget {
  const BranchRailHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branch = ref.watch(myRestaurantProvider);
    if (branch == null) return const SizedBox.shrink();
    final canSwitch = (ref.watch(myRestaurantsProvider).value?.length ?? 0) > 1;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: canSwitch ? () => showBranchPicker(context) : null,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              _NewOrdersBadge(
                child: CircleAvatar(
                  radius: 24,
                  child: Text(
                    branch.name.characters.first,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: 84,
                child: Text(
                  branch.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              if (canSwitch)
                Text(
                  tr('Switch', 'تغيير'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Current branch name as an app bar title, for narrow screens.
class BranchButton extends ConsumerWidget {
  const BranchButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branch = ref.watch(myRestaurantProvider);
    if (branch == null) return const SizedBox.shrink();
    final canSwitch = (ref.watch(myRestaurantsProvider).value?.length ?? 0) > 1;
    if (!canSwitch) return Text(branch.name);
    return TextButton.icon(
      onPressed: () => showBranchPicker(context),
      iconAlignment: IconAlignment.end,
      icon: const _NewOrdersBadge(child: Icon(Icons.expand_more)),
      label: Text(branch.name, overflow: TextOverflow.ellipsis),
    );
  }
}

/// Number of orders waiting to be accepted across all branches.
class _NewOrdersBadge extends ConsumerWidget {
  const _NewOrdersBadge({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(newOrdersProvider).value?.length ?? 0;
    return Badge(
      isLabelVisible: count > 0,
      label: Text('$count'),
      child: child,
    );
  }
}

Future<void> showBranchPicker(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const _BranchPickerDialog(),
);

class _BranchPickerDialog extends ConsumerWidget {
  const _BranchPickerDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branches = ref.watch(myRestaurantsProvider).value ?? const [];
    final current = ref.watch(myRestaurantProvider);
    final newOrders = ref.watch(newOrdersProvider).value ?? const [];
    int waiting(Restaurant r) =>
        newOrders.where((o) => o.restaurantId == r.id).length;

    // Branches with waiting orders come first.
    final sorted = [
      ...branches.where((b) => waiting(b) > 0),
      ...branches.where((b) => waiting(b) == 0),
    ];

    return AlertDialog(
      title: Text(tr('Choose a branch', 'اختار الفرع')),
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      content: SizedBox(
        width: 420,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final branch in sorted)
              ListTile(
                selected: branch.id == current?.id,
                leading: const Icon(Icons.storefront),
                title: Text(branch.name),
                subtitle: Text(branch.address),
                trailing: waiting(branch) > 0
                    ? Badge(
                        label: Text(
                          tr(
                            '${waiting(branch)} new',
                            '${waiting(branch)} جديد',
                          ),
                        ),
                      )
                    : null,
                onTap: () {
                  ref.read(selectedBranchProvider.notifier).select(branch.id);
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    );
  }
}
