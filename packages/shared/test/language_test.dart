import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A const screen, to prove cached widgets still change language.
class _Screen extends StatelessWidget {
  const _Screen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Text(tr('Orders', 'الطلبات')),
          Text(OrderStatus.delivered.label),
          const TextField(),
          const LanguageCard(),
        ],
      ),
    );
  }
}

class _App extends StatelessWidget {
  const _App();

  @override
  Widget build(BuildContext context) => MaterialApp(
    locale: appLanguage.current.locale,
    supportedLocales: AppTheme.supportedLocales,
    localizationsDelegates: AppTheme.localizationsDelegates,
    home: const _Screen(),
  );
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await appLanguage.select(AppLanguage.english);
    SharedPreferences.setMockInitialValues({});
  });

  test('English is the default when nothing is saved', () async {
    await appLanguage.load();
    expect(appLanguage.current, AppLanguage.english);
    expect(tr('Cart', 'السلة'), 'Cart');
    expect(AppLanguage.fromCode('xx'), AppLanguage.english);
  });

  test('the choice is saved and loaded again', () async {
    await appLanguage.select(AppLanguage.arabic);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_language'), 'ar');

    SharedPreferences.setMockInitialValues({'app_language': 'ar'});
    await appLanguage.select(AppLanguage.english);
    SharedPreferences.setMockInitialValues({'app_language': 'ar'});
    await appLanguage.load();
    expect(appLanguage.current, AppLanguage.arabic);
  });

  test('money, status and time follow the language', () async {
    expect(formatMoney(125.5), '125.50 EGP');
    expect(OrderStatus.placed.label, 'New order');
    expect(
      timeAgo(DateTime.now().subtract(const Duration(minutes: 5))),
      '5 min ago',
    );
    await appLanguage.select(AppLanguage.arabic);
    expect(formatMoney(125.5), '125.50 ج.م');
    expect(OrderStatus.placed.label, 'طلب جديد');
  });

  test('database errors are translated', () async {
    String error(String message) => friendlyError(
      Exception(
        'PostgrestException(message: $message, code: P0001, details: )',
      ),
    );

    expect(error('السلة فاضية'), 'Your cart is empty');
    expect(
      error('الصنف "كفتة" مش متاح دلوقتي'),
      '"كفتة" is unavailable right now',
    );
    expect(
      error('مش مسموح تغيّر الطلب من placed إلى ready'),
      'The order cannot change from placed to ready',
    );
    expect(error('Something else'), 'Something else');

    await appLanguage.select(AppLanguage.arabic);
    expect(error('السلة فاضية'), 'السلة فاضية');
  });

  testWidgets('switching updates const screens and keeps typed text', (
    tester,
  ) async {
    await tester.pumpWidget(const LanguageScope(child: _App()));
    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('Delivered'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(TextField))),
      TextDirection.ltr,
    );

    await tester.enterText(find.byType(TextField), 'draft');
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    expect(find.text('الطلبات'), findsOneWidget);
    expect(find.text('تم التوصيل'), findsOneWidget);
    expect(find.text('Orders'), findsNothing);
    expect(find.text('draft'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(TextField))),
      TextDirection.rtl,
    );

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Orders'), findsOneWidget);
  });
}
