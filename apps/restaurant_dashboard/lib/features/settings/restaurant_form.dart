import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared/shared.dart';

/// Data entered in the restaurant form (onboarding + settings).
class RestaurantFormData {
  RestaurantFormData({
    required this.name,
    required this.description,
    required this.cuisine,
    required this.address,
    required this.location,
    required this.deliveryFee,
    required this.minOrder,
    required this.etaMinutes,
    this.imageUrl,
  });

  final String name;
  final String description;
  final String cuisine;
  final String address;
  final LatLng location;
  final double deliveryFee;
  final double minOrder;
  final int etaMinutes;
  final String? imageUrl;
}

class RestaurantForm extends StatefulWidget {
  const RestaurantForm({
    super.key,
    required this.submitLabel,
    required this.onSubmit,
    this.initial,
  });

  final Restaurant? initial;
  final String submitLabel;
  final Future<void> Function(RestaurantFormData data) onSubmit;

  @override
  State<RestaurantForm> createState() => _RestaurantFormState();
}

class _RestaurantFormState extends State<RestaurantForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _desc = TextEditingController(text: widget.initial?.description);
  late final _cuisine = TextEditingController(text: widget.initial?.cuisine);
  late final _address = TextEditingController(text: widget.initial?.address);
  late final _image = TextEditingController(text: widget.initial?.imageUrl);
  late final _fee = TextEditingController(
    text: (widget.initial?.deliveryFee ?? 15).toStringAsFixed(0),
  );
  late final _min = TextEditingController(
    text: (widget.initial?.minOrder ?? 0).toStringAsFixed(0),
  );
  late final _eta = TextEditingController(
    text: '${widget.initial?.etaMinutes ?? 30}',
  );
  late LatLng? _location = widget.initial?.location;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _desc,
      _cuisine,
      _address,
      _image,
      _fee,
      _min,
      _eta,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_location == null) {
      showSnack(
        context,
        tr(
          'Mark the restaurant location on the map',
          'حدد مكان المطعم على الخريطة',
        ),
        error: true,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSubmit(
        RestaurantFormData(
          name: _name.text.trim(),
          description: _desc.text.trim(),
          cuisine: _cuisine.text.trim(),
          address: _address.text.trim(),
          location: _location!,
          deliveryFee: double.parse(_fee.text),
          minOrder: double.parse(_min.text),
          etaMinutes: int.parse(_eta.text),
          imageUrl: _image.text.trim().isEmpty ? null : _image.text.trim(),
        ),
      );
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? tr('Required', 'مطلوب') : null;
  String? _number(String? v) =>
      double.tryParse(v ?? '') == null ? tr('Enter a number', 'رقم') : null;

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _name,
            decoration: InputDecoration(
              labelText: tr('Restaurant name', 'اسم المطعم'),
            ),
            validator: _required,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _desc,
            decoration: InputDecoration(
              labelText: tr('Short description', 'وصف قصير'),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _cuisine,
                  decoration: InputDecoration(
                    labelText: tr(
                      'Cuisine (pizza, grills...)',
                      'نوع الأكل (بيتزا، مشويات...)',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _image,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: tr(
                      'Image link (optional)',
                      'رابط صورة (اختياري)',
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _fee,
                  inputFormatters: digits,
                  decoration: InputDecoration(
                    labelText: tr(
                      'Delivery fee (${AppConfig.currency})',
                      'رسوم التوصيل (${AppConfig.currency})',
                    ),
                  ),
                  validator: _number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _min,
                  inputFormatters: digits,
                  decoration: InputDecoration(
                    labelText: tr('Minimum order', 'أقل طلب'),
                  ),
                  validator: _number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _eta,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: tr('Delivery time (min)', 'وقت التوصيل (دقيقة)'),
                  ),
                  validator: (v) => (int.tryParse(v ?? '') ?? 0) > 0
                      ? null
                      : tr('Enter a number', 'رقم'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _address,
            decoration: InputDecoration(labelText: tr('Address', 'العنوان')),
            validator: _required,
          ),
          const SizedBox(height: 12),
          Text(
            tr(
              'Restaurant location (tap the map to set it):',
              'مكان المطعم على الخريطة (اضغط لتحديده):',
            ),
          ),
          const SizedBox(height: 8),
          LocationPickerMap(
            selected: _location,
            height: 260,
            onChanged: (p) => setState(() => _location = p),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(widget.submitLabel),
          ),
        ],
      ),
    );
  }
}
