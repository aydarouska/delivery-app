import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../l10n/app_language.dart';
import '../theme/app_theme.dart';

/// Shared startup for every app: saved language, date formatting and Supabase.
///
/// Returns `false` when `env.json` was not provided, so the app can show
/// [ConfigMissingApp] instead of crashing.
Future<bool> bootstrapShared() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appLanguage.load();
  await initializeDateFormatting('ar');
  if (!AppConfig.isSupabaseConfigured) return false;
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );
  return true;
}

SupabaseClient get supabase => Supabase.instance.client;

/// Friendly screen shown when the app was started without configuration.
class ConfigMissingApp extends StatelessWidget {
  const ConfigMissingApp({super.key, required this.appName});
  final String appName;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: appLanguage.current.locale,
      supportedLocales: AppTheme.supportedLocales,
      localizationsDelegates: AppTheme.localizationsDelegates,
      theme: AppTheme.light(AppTheme.customerSeed),
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.settings_suggest_outlined, size: 72),
                const SizedBox(height: 16),
                Text(
                  tr('$appName needs setup', '$appName محتاج إعداد'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  '${tr('Copy env.example.json to env.json, add your Supabase details, then run:', 'انسخ env.example.json باسم env.json وحط فيه بيانات Supabase، وبعدين شغّل التطبيق بالأمر:')}\n\n'
                  'flutter run --dart-define-from-file=../../env.json',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
