import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/profile.dart';
import '../providers.dart';
import 'common.dart';

/// Login / sign-up screen shared by the three apps.
/// Navigation after success is handled by each app's router (auth redirect).
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({
    super.key,
    required this.role,
    required this.title,
    required this.icon,
    this.demoEmail,
  });

  final UserRole role;
  final String title;
  final IconData icon;

  /// Shown as a one-tap "demo account" button (see scripts/seed_users.mjs).
  final String? demoEmail;

  static const demoPassword = 'Demo@12345';

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _isSignUp = false;
  bool _loading = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final auth = ref.read(authRepositoryProvider);
    try {
      if (_isSignUp) {
        await auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
          fullName: _name.text.trim(),
          phone: _phone.text.trim(),
          role: widget.role,
        );
      } else {
        await auth.signIn(
          email: _email.text.trim(),
          password: _password.text,
          expectedRole: widget.role,
        );
      }
      ref.invalidate(currentProfileProvider);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fillDemo() {
    setState(() {
      _isSignUp = false;
      _email.text = widget.demoEmail!;
      _password.text = AuthScreen.demoPassword;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CircleAvatar(
                      radius: 44,
                      backgroundColor: scheme.primaryContainer,
                      child: Icon(widget.icon,
                          size: 44, color: scheme.onPrimaryContainer),
                    ),
                    const SizedBox(height: 16),
                    Text(widget.title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(_isSignUp ? 'إنشاء حساب جديد' : 'تسجيل الدخول',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade600)),
                    const SizedBox(height: 28),
                    if (_isSignUp) ...[
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(
                            labelText: 'الاسم',
                            prefixIcon: Icon(Icons.person_outline)),
                        validator: (v) =>
                            (v == null || v.trim().length < 2) ? 'اكتب اسمك' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                            labelText: 'رقم الموبايل',
                            prefixIcon: Icon(Icons.phone_outlined)),
                        validator: (v) => (v == null || v.trim().length < 8)
                            ? 'رقم الموبايل مش صحيح'
                            : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(
                          labelText: 'الإيميل',
                          prefixIcon: Icon(Icons.email_outlined)),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? 'الإيميل مش صحيح'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      textDirection: TextDirection.ltr,
                      decoration: InputDecoration(
                        labelText: 'الباسورد',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (v) => (v == null || v.length < 6)
                          ? 'الباسورد 6 حروف على الأقل'
                          : null,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(_isSignUp ? 'إنشاء الحساب' : 'دخول'),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _isSignUp = !_isSignUp),
                      child: Text(_isSignUp
                          ? 'عندك حساب؟ سجّل دخول'
                          : 'معندكش حساب؟ اعمل حساب جديد'),
                    ),
                    if (widget.demoEmail != null && !_isSignUp) ...[
                      const Divider(height: 32),
                      OutlinedButton.icon(
                        onPressed: _fillDemo,
                        icon: const Icon(Icons.bolt),
                        label: const Text('جرّب بالحساب التجريبي'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
