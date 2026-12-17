import 'package:latlong2/latlong.dart';

import '../utils/json.dart';

class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.description,
    required this.address,
    required this.lat,
    required this.lng,
    required this.deliveryFee,
    required this.minOrder,
    required this.etaMinutes,
    required this.isOpen,
    required this.rating,
    this.ownerId,
    this.imageUrl,
    this.cuisine,
  });

  final String id;
  final String? ownerId;
  final String name;
  final String description;
  final String? imageUrl;
  final String? cuisine;
  final String address;
  final double lat;
  final double lng;
  final double deliveryFee;
  final double minOrder;
  final int etaMinutes;
  final bool isOpen;
  final double rating;

  LatLng get location => LatLng(lat, lng);

  factory Restaurant.fromJson(Map<String, dynamic> json) => Restaurant(
        id: json['id'] as String,
        ownerId: json['owner_id'] as String?,
        name: (json['name'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        imageUrl: json['image_url'] as String?,
        cuisine: json['cuisine'] as String?,
        address: (json['address'] as String?) ?? '',
        lat: toDouble(json['lat']),
        lng: toDouble(json['lng']),
        deliveryFee: toDouble(json['delivery_fee']),
        minOrder: toDouble(json['min_order']),
        etaMinutes: toInt(json['eta_minutes'], 30),
        isOpen: (json['is_open'] as bool?) ?? true,
        rating: toDouble(json['rating'], 4.5),
      );

  Map<String, dynamic> toUpdateJson() => {
        'name': name,
        'description': description,
        'image_url': imageUrl,
        'cuisine': cuisine,
        'address': address,
        'lat': lat,
        'lng': lng,
        'delivery_fee': deliveryFee,
        'min_order': minOrder,
        'eta_minutes': etaMinutes,
        'is_open': isOpen,
      };
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.restaurantId,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.isAvailable,
    this.imageUrl,
  });

  final String id;
  final String restaurantId;
  final String name;
  final String description;
  final double price;
  final String category;
  final String? imageUrl;
  final bool isAvailable;

  factory MenuItem.fromJson(Map<String, dynamic> json) => MenuItem(
        id: json['id'] as String,
        restaurantId: json['restaurant_id'] as String,
        name: (json['name'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        price: toDouble(json['price']),
        category: (json['category'] as String?) ?? 'أخرى',
        imageUrl: json['image_url'] as String?,
        isAvailable: (json['is_available'] as bool?) ?? true,
      );

  Map<String, dynamic> toWriteJson() => {
        'restaurant_id': restaurantId,
        'name': name,
        'description': description,
        'price': price,
        'category': category,
        'image_url': imageUrl,
        'is_available': isAvailable,
      };

  MenuItem copyWith({
    String? name,
    String? description,
    double? price,
    String? category,
    String? imageUrl,
    bool? isAvailable,
  }) =>
      MenuItem(
        id: id,
        restaurantId: restaurantId,
        name: name ?? this.name,
        description: description ?? this.description,
        price: price ?? this.price,
        category: category ?? this.category,
        imageUrl: imageUrl ?? this.imageUrl,
        isAvailable: isAvailable ?? this.isAvailable,
      );
}
