import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

import 'router.dart';

Future<void> main() async {
  final configured = await bootstrapShared();
  if (!configured) {
    runApp(
      ConfigMissingApp(appName: tr('Restaurant dashboard', 'لوحة تحكم المطعم')),
    );
    return;
  }
  runApp(const ProviderScope(child: LanguageScope(child: DashboardApp())));
}

class DashboardApp extends ConsumerWidget {
  const DashboardApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: tr('Restaurant Dashboard', 'لوحة تحكم المطعم'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(AppTheme.restaurantSeed),
      locale: appLanguage.current.locale,
      supportedLocales: AppTheme.supportedLocales,
      localizationsDelegates: AppTheme.localizationsDelegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
