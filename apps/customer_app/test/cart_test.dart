import 'package:customer_app/features/cart/cart_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

Restaurant _restaurant(String id, {double fee = 20, double min = 100}) =>
    Restaurant(
      id: id,
      name: 'R$id',
      description: '',
      address: '',
      lat: 30,
      lng: 31,
      deliveryFee: fee,
      minOrder: min,
      etaMinutes: 30,
      isOpen: true,
      rating: 4.5,
    );

MenuItem _item(String id, String restaurantId, double price) => MenuItem(
      id: id,
      restaurantId: restaurantId,
      name: 'Item $id',
      description: '',
      price: price,
      category: 'x',
      isAvailable: true,
    );

void main() {
  late ProviderContainer container;
  late CartController cart;

  setUp(() {
    container = ProviderContainer();
    cart = container.read(cartProvider.notifier);
  });
  tearDown(() => container.dispose());

  Cart state() => container.read(cartProvider);

  test('adds items and computes totals', () {
    final r = _restaurant('1');
    cart.add(r, _item('a', '1', 50));
    cart.add(r, _item('a', '1', 50));
    cart.add(r, _item('b', '1', 30));

    expect(state().count, 3);
    expect(state().subtotal, 130);
    expect(state().deliveryFee, 20);
    expect(state().total, 150);
    expect(state().meetsMinimum, isTrue);
  });

  test('refuses items from another restaurant', () {
    cart.add(_restaurant('1'), _item('a', '1', 50));
    final added = cart.add(_restaurant('2'), _item('z', '2', 10));
    expect(added, isFalse);
    expect(state().restaurant!.id, '1');
  });

  test('startNewCart replaces the cart', () {
    cart.add(_restaurant('1'), _item('a', '1', 50));
    cart.startNewCart(_restaurant('2'), _item('z', '2', 10));
    expect(state().restaurant!.id, '2');
    expect(state().count, 1);
  });

  test('decrement removes the line and empties the cart', () {
    final r = _restaurant('1');
    cart.add(r, _item('a', '1', 50));
    cart.decrement('a');
    expect(state().isEmpty, isTrue);
    expect(state().restaurant, isNull);
  });

  test('minimum order is enforced', () {
    cart.add(_restaurant('1', min: 100), _item('a', '1', 40));
    expect(state().meetsMinimum, isFalse);
  });

  test('order lines carry ids and quantities only (no prices)', () {
    final r = _restaurant('1');
    cart.add(r, _item('a', '1', 50));
    cart.add(r, _item('a', '1', 50));
    final json = state().toOrderLines().single.toJson();
    expect(json, {'menu_item_id': 'a', 'quantity': 2});
  });
}
