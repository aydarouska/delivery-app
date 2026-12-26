import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/restaurant.dart';

class RestaurantRepository {
  RestaurantRepository(this._client);
  final SupabaseClient _client;

  Future<List<Restaurant>> fetchRestaurants({String? search}) async {
    var query = _client.from('restaurants').select();
    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim();
      query = query.or('name.ilike.%$q%,cuisine.ilike.%$q%');
    }
    final rows = await query
        .order('is_open', ascending: false)
        .order('rating', ascending: false);
    return rows.map(Restaurant.fromJson).toList();
  }

  Future<Restaurant> fetchRestaurant(String id) async {
    final row = await _client
        .from('restaurants')
        .select()
        .eq('id', id)
        .single();
    return Restaurant.fromJson(row);
  }

  /// Every branch the signed-in user manages (dashboard), sorted by name.
  Future<List<Restaurant>> fetchMyRestaurants() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return const [];
    final rows = await _client
        .from('restaurants')
        .select()
        .eq('owner_id', uid)
        .order('name', ascending: true);
    return rows.map(Restaurant.fromJson).toList();
  }

  Future<Restaurant> createMyRestaurant({
    required String name,
    required String description,
    required String address,
    required double lat,
    required double lng,
    String? cuisine,
    double deliveryFee = 15,
    double minOrder = 0,
    int etaMinutes = 30,
  }) async {
    final row = await _client
        .from('restaurants')
        .insert({
          'owner_id': _client.auth.currentUser!.id,
          'name': name,
          'description': description,
          'cuisine': cuisine,
          'address': address,
          'lat': lat,
          'lng': lng,
          'delivery_fee': deliveryFee,
          'min_order': minOrder,
          'eta_minutes': etaMinutes,
        })
        .select()
        .single();
    return Restaurant.fromJson(row);
  }

  Future<Restaurant> updateRestaurant(Restaurant restaurant) async {
    final row = await _client
        .from('restaurants')
        .update(restaurant.toUpdateJson())
        .eq('id', restaurant.id)
        .select()
        .single();
    return Restaurant.fromJson(row);
  }

  Future<void> setOpen(String restaurantId, bool isOpen) => _client
      .from('restaurants')
      .update({'is_open': isOpen})
      .eq('id', restaurantId);

  // ---------- Menu ----------

  Future<List<MenuItem>> fetchMenu(String restaurantId) async {
    final rows = await _client
        .from('menu_items')
        .select()
        .eq('restaurant_id', restaurantId)
        .order('category')
        .order('name');
    return rows.map(MenuItem.fromJson).toList();
  }

  /// Live menu (availability toggles appear instantly for customers).
  Stream<List<MenuItem>> watchMenu(String restaurantId) => _client
      .from('menu_items')
      .stream(primaryKey: ['id'])
      .eq('restaurant_id', restaurantId)
      .order('category', ascending: true)
      .map((rows) => rows.map(MenuItem.fromJson).toList());

  Future<void> createMenuItem(MenuItem item) =>
      _client.from('menu_items').insert(item.toWriteJson());

  Future<void> updateMenuItem(MenuItem item) =>
      _client.from('menu_items').update(item.toWriteJson()).eq('id', item.id);

  Future<void> setItemAvailability(String itemId, bool available) => _client
      .from('menu_items')
      .update({'is_available': available})
      .eq('id', itemId);

  Future<void> deleteMenuItem(String itemId) =>
      _client.from('menu_items').delete().eq('id', itemId);
}
