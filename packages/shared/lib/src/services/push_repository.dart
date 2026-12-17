import 'package:supabase_flutter/supabase_flutter.dart';

/// Stores FCM tokens so the `send-push` Edge Function can reach the user.
class PushRepository {
  PushRepository(this._client);
  final SupabaseClient _client;

  Future<void> saveToken(String token, {required String platform}) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return;
    await _client.from('push_tokens').upsert({
      'token': token,
      'user_id': uid,
      'platform': platform,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> deleteToken(String token) =>
      _client.from('push_tokens').delete().eq('token', token);
}
