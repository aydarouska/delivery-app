import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

import '../../providers.dart';

class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurant = ref.watch(myRestaurantProvider).value;
    if (restaurant == null) return const SizedBox.shrink();
    final menu = ref.watch(dashboardMenuProvider(restaurant.id));

    return Scaffold(
      appBar: AppBar(title: Text(tr('Menu', 'المنيو'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            showMenuItemDialog(context, ref, restaurantId: restaurant.id),
        icon: const Icon(Icons.add),
        label: Text(tr('New item', 'صنف جديد')),
      ),
      body: AsyncValueView(
        value: menu,
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.restaurant_menu,
              title: tr('The menu is empty', 'المنيو فاضي'),
              subtitle: tr(
                'Add your first item with the button below',
                'ضيف أول صنف من الزرار تحت',
              ),
            );
          }
          final byCategory = <String, List<MenuItem>>{};
          for (final item in items) {
            byCategory.putIfAbsent(item.category, () => []).add(item);
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              for (final entry in byCategory.entries) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    entry.key,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                for (final item in entry.value)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _MenuRow(item: item),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _MenuRow extends ConsumerWidget {
  const _MenuRow({required this.item});
  final MenuItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(restaurantRepositoryProvider);
    return Card(
      child: ListTile(
        leading: NetImage(
          url: item.imageUrl,
          width: 52,
          height: 52,
          icon: Icons.lunch_dining,
        ),
        title: Text(
          item.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${formatMoney(item.price)}\n${item.description}',
          maxLines: 2,
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Tooltip(
              message: item.isAvailable
                  ? tr('Available', 'متاح')
                  : tr('Unavailable', 'مش متاح'),
              child: Switch(
                value: item.isAvailable,
                onChanged: (v) => repo.setItemAvailability(item.id, v),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => showMenuItemDialog(
                context,
                ref,
                restaurantId: item.restaurantId,
                existing: item,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(
                      tr('Delete "${item.name}"?', 'تمسح "${item.name}"؟'),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(tr('No', 'لأ')),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(tr('Delete', 'امسح')),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  try {
                    await repo.deleteMenuItem(item.id);
                  } catch (e) {
                    if (context.mounted) {
                      showSnack(context, friendlyError(e), error: true);
                    }
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showMenuItemDialog(
  BuildContext context,
  WidgetRef ref, {
  required String restaurantId,
  MenuItem? existing,
}) {
  return showDialog(
    context: context,
    builder: (_) =>
        _MenuItemDialog(restaurantId: restaurantId, existing: existing),
  );
}

class _MenuItemDialog extends ConsumerStatefulWidget {
  const _MenuItemDialog({required this.restaurantId, this.existing});
  final String restaurantId;
  final MenuItem? existing;

  @override
  ConsumerState<_MenuItemDialog> createState() => _MenuItemDialogState();
}

class _MenuItemDialogState extends ConsumerState<_MenuItemDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _desc = TextEditingController(text: widget.existing?.description);
  late final _price = TextEditingController(
    text: widget.existing?.price.toStringAsFixed(2),
  );
  late final _category = TextEditingController(text: widget.existing?.category);
  late final _image = TextEditingController(text: widget.existing?.imageUrl);
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _desc, _price, _category, _image]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final item = MenuItem(
      id: widget.existing?.id ?? '',
      restaurantId: widget.restaurantId,
      name: _name.text.trim(),
      description: _desc.text.trim(),
      price: double.parse(_price.text.trim()),
      category: _category.text.trim().isEmpty
          ? tr('Other', 'أخرى')
          : _category.text.trim(),
      imageUrl: _image.text.trim().isEmpty ? null : _image.text.trim(),
      isAvailable: widget.existing?.isAvailable ?? true,
    );
    final repo = ref.read(restaurantRepositoryProvider);
    try {
      if (widget.existing == null) {
        await repo.createMenuItem(item);
      } else {
        await repo.updateMenuItem(item);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null
            ? tr('New item', 'صنف جديد')
            : tr('Edit item', 'تعديل الصنف'),
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(
                    labelText: tr('Item name', 'اسم الصنف'),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? tr('Required', 'مطلوب')
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _desc,
                  decoration: InputDecoration(
                    labelText: tr('Description', 'الوصف'),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _price,
                        decoration: InputDecoration(
                          labelText: tr(
                            'Price (${AppConfig.currency})',
                            'السعر (${AppConfig.currency})',
                          ),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        validator: (v) => (double.tryParse(v ?? '') == null)
                            ? tr('Enter a valid price', 'سعر غير صحيح')
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _category,
                        decoration: InputDecoration(
                          labelText: tr('Category', 'القسم'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _image,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: tr(
                      'Image link (optional)',
                      'رابط الصورة (اختياري)',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('Cancel', 'إلغاء')),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
          onPressed: _saving ? null : _save,
          child: Text(tr('Save', 'حفظ')),
        ),
      ],
    );
  }
}
