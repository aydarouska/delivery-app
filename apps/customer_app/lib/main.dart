import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

import 'router.dart';
import 'services/payment_service.dart';
import 'services/push_service.dart';

Future<void> main() async {
  final configured = await bootstrapShared();
  if (!configured) {
    runApp(ConfigMissingApp(appName: tr('Customer app', 'تطبيق العميل')));
    return;
  }
  await PaymentService.init();
  await PushService.initFirebase();
  runApp(const ProviderScope(child: LanguageScope(child: CustomerApp())));
}

final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

class CustomerApp extends ConsumerWidget {
  const CustomerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    // Registers the FCM token whenever a customer signs in.
    ref.listen(currentProfileProvider, (_, next) {
      if (next.value != null) {
        ref
            .read(pushServiceProvider)
            .register(
              onMessage: (title, body) => scaffoldMessengerKey.currentState
                  ?.showSnackBar(SnackBar(content: Text('$title\n$body'))),
            );
      }
    });
    return MaterialApp.router(
      title: tr('Order Now', 'اطلب'),
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: scaffoldMessengerKey,
      theme: AppTheme.light(AppTheme.customerSeed),
      locale: appLanguage.current.locale,
      supportedLocales: AppTheme.supportedLocales,
      localizationsDelegates: AppTheme.localizationsDelegates,
      routerConfig: router,
    );
  }
}
