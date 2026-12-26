import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/app_language.dart';
import '../models/profile.dart';

class AuthRepository {
  AuthRepository(this._client);
  final SupabaseClient _client;

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> authStateChanges() => _client.auth.onAuthStateChange;

  /// Signs in and makes sure the account belongs to [expectedRole]
  /// (a driver account can't open the customer app, etc).
  Future<Profile> signIn({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) async {
    await _client.auth.signInWithPassword(email: email, password: password);
    final profile = await fetchMyProfile();
    if (profile == null || profile.role != expectedRole) {
      await _client.auth.signOut();
      throw AuthRoleException(expectedRole, profile?.role);
    }
    return profile;
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required UserRole role,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'role': role.value, 'full_name': fullName, 'phone': phone},
    );
    if (response.session == null) {
      // Email confirmation is enabled on the project.
      throw const EmailConfirmationRequired();
    }
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<Profile?> fetchMyProfile() async {
    final user = currentUser;
    if (user == null) return null;
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  }

  Future<void> updateProfile({required String fullName, String? phone}) async {
    await _client
        .from('profiles')
        .update({'full_name': fullName, 'phone': phone})
        .eq('id', currentUser!.id);
  }
}

class AuthRoleException implements Exception {
  const AuthRoleException(this.expected, this.actual);
  final UserRole expected;
  final UserRole? actual;

  @override
  String toString() => actual == null
      ? tr('This account has no profile', 'الحساب ده ملوش ملف شخصي')
      : tr(
          'This is a ${actual!.label} account. This app is for ${expected.label} accounts only.',
          'الحساب ده حساب ${actual!.label}، والتطبيق ده لـ${expected.label} بس',
        );
}

class EmailConfirmationRequired implements Exception {
  const EmailConfirmationRequired();
  @override
  String toString() => tr(
    'We sent you a confirmation email. Confirm it, then sign in.',
    'اتبعتلك إيميل تأكيد. أكّد الإيميل وبعدين سجّل دخول.',
  );
}
