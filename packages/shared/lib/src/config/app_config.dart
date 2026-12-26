/// Compile-time configuration.
///
/// Values are injected with `--dart-define-from-file=env.json`
/// (see `env.example.json` at the repo root). Nothing secret lives here:
/// the Supabase anon key and the Stripe publishable key are public by design,
/// and every sensitive operation is protected by RLS or runs in an Edge Function.
class AppConfig {
  const AppConfig._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const stripePublishableKey = String.fromEnvironment(
    'STRIPE_PUBLISHABLE_KEY',
  );

  /// ISO currency code used for display and payments (e.g. EUR, USD, EGP).
  static const currency = String.fromEnvironment(
    'CURRENCY',
    defaultValue: 'EUR',
  );

  /// OpenStreetMap-compatible tile server. The default needs no API key.
  static const mapTileUrl = String.fromEnvironment(
    'MAP_TILE_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  /// Default map center (Madrid, Puerta del Sol) used before a real location is known.
  static const defaultLat = 40.4168;
  static const defaultLng = -3.7038;

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static bool get isStripeConfigured => stripePublishableKey.isNotEmpty;
}
