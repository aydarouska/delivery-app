import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

import 'router.dart';
import 'services/push_service.dart';

Future<void> main() async {
  final configured = await bootstrapShared();
  if (!configured) {
    runApp(const ConfigMissingApp(appName: 'تطبيق المندوب'));
    return;
  }
  await PushService.initFirebase();
  runApp(const ProviderScope(child: DriverApp()));
}

final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

class DriverApp extends ConsumerWidget {
  const DriverApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(currentProfileProvider, (_, next) {
      if (next.value != null) {
        ref.read(pushServiceProvider).register(
              onMessage: (title, body) => scaffoldMessengerKey.currentState
                  ?.showSnackBar(SnackBar(content: Text('$title\n$body'))),
            );
      }
    });
    return MaterialApp.router(
      title: 'مندوب التوصيل',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: scaffoldMessengerKey,
      theme: AppTheme.light(AppTheme.driverSeed),
      locale: AppTheme.locale,
      supportedLocales: AppTheme.supportedLocales,
      localizationsDelegates: AppTheme.localizationsDelegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
