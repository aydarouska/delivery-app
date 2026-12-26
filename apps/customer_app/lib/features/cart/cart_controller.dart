import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

class CartLine {
  const CartLine({required this.item, required this.quantity});
  final MenuItem item;
  final int quantity;

  double get total => item.price * quantity;
  CartLine withQuantity(int q) => CartLine(item: item, quantity: q);
}

/// The cart holds items from a single restaurant at a time.
class Cart {
  const Cart({this.restaurant, this.lines = const {}});

  final Restaurant? restaurant;
  final Map<String, CartLine> lines; // keyed by menu item id

  bool get isEmpty => lines.isEmpty;
  int get count => lines.values.fold(0, (sum, l) => sum + l.quantity);
  double get subtotal => lines.values.fold(0, (sum, l) => sum + l.total);
  double get deliveryFee => restaurant?.deliveryFee ?? 0;
  double get total => subtotal + deliveryFee;
  bool get meetsMinimum => subtotal >= (restaurant?.minOrder ?? 0);
  int quantityOf(String itemId) => lines[itemId]?.quantity ?? 0;

  List<OrderLine> toOrderLines() => lines.values
      .map((l) => OrderLine(menuItemId: l.item.id, quantity: l.quantity))
      .toList();
}

final cartProvider = NotifierProvider<CartController, Cart>(CartController.new);

class CartController extends Notifier<Cart> {
  @override
  Cart build() => const Cart();

  /// Returns false if the item is from another restaurant
  /// (the UI then asks the user to clear the cart first).
  bool add(Restaurant restaurant, MenuItem item) {
    if (state.restaurant != null && state.restaurant!.id != restaurant.id) {
      return false;
    }
    final lines = Map<String, CartLine>.from(state.lines);
    final current = lines[item.id];
    lines[item.id] = CartLine(
      item: item,
      quantity: (current?.quantity ?? 0) + 1,
    );
    state = Cart(restaurant: restaurant, lines: lines);
    return true;
  }

  void decrement(String itemId) {
    final lines = Map<String, CartLine>.from(state.lines);
    final current = lines[itemId];
    if (current == null) return;
    if (current.quantity <= 1) {
      lines.remove(itemId);
    } else {
      lines[itemId] = current.withQuantity(current.quantity - 1);
    }
    state = lines.isEmpty
        ? const Cart()
        : Cart(restaurant: state.restaurant, lines: lines);
  }

  void startNewCart(Restaurant restaurant, MenuItem item) {
    state = Cart(
      restaurant: restaurant,
      lines: {item.id: CartLine(item: item, quantity: 1)},
    );
  }

  void clear() => state = const Cart();
}
