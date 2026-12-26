import '../l10n/app_language.dart';

enum UserRole {
  customer('customer', 'customer', 'عميل'),
  driver('driver', 'driver', 'مندوب'),
  restaurant('restaurant', 'restaurant', 'مطعم');

  const UserRole(this.value, this._en, this._ar);
  final String value;
  final String _en;
  final String _ar;
  String get label => tr(_en, _ar);

  static UserRole fromValue(String? value) => UserRole.values.firstWhere(
    (r) => r.value == value,
    orElse: () => UserRole.customer,
  );
}

class Profile {
  const Profile({
    required this.id,
    required this.role,
    required this.fullName,
    this.phone,
  });

  final String id;
  final UserRole role;
  final String fullName;
  final String? phone;

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    id: json['id'] as String,
    role: UserRole.fromValue(json['role'] as String?),
    fullName: (json['full_name'] as String?) ?? '',
    phone: json['phone'] as String?,
  );
}

/// Lightweight contact info embedded in orders (customer / driver).
class ContactInfo {
  const ContactInfo({required this.fullName, this.phone});
  final String fullName;
  final String? phone;

  static ContactInfo? fromJson(Map<String, dynamic>? json) => json == null
      ? null
      : ContactInfo(
          fullName: (json['full_name'] as String?) ?? '',
          phone: json['phone'] as String?,
        );
}
