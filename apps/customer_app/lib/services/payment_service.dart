import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart'
    show FailureCode, SetupPaymentSheetParameters, Stripe, StripeException;
import 'package:shared/shared.dart';
import 'package:url_launcher/url_launcher.dart';

enum PaymentResult { submitted, cancelled }

final paymentServiceProvider = Provider(
  (ref) => PaymentService(ref.watch(supabaseClientProvider)),
);

/// Online payments.
///
/// The app never decides that an order is paid. It only asks the
/// `create-payment` Edge Function to start a payment for an order; the
/// amount is read from the database there. The order becomes "paid" only when
/// Stripe / Paymob call our webhook, and the screen updates through Realtime.
class PaymentService {
  PaymentService(this._client);
  final SupabaseClient _client;

  static Future<void> init() async {
    if (!AppConfig.isStripeConfigured || kIsWeb) return;
    Stripe.publishableKey = AppConfig.stripePublishableKey;
    await Stripe.instance.applySettings();
  }

  Future<PaymentResult> pay(Order order) async {
    final response = await _client.functions.invoke(
      'create-payment',
      body: {'order_id': order.id},
    );
    final data = Map<String, dynamic>.from(response.data as Map);

    switch (order.paymentMethod) {
      case PaymentMethod.stripe:
        return _payWithStripe(data['client_secret'] as String);
      case PaymentMethod.paymob:
        return _payWithPaymob(data['checkout_url'] as String);
      case PaymentMethod.cash:
        return PaymentResult.submitted;
    }
  }

  Future<PaymentResult> _payWithStripe(String clientSecret) async {
    await Stripe.instance.initPaymentSheet(
      paymentSheetParameters: SetupPaymentSheetParameters(
        paymentIntentClientSecret: clientSecret,
        merchantDisplayName: 'Delivery App',
      ),
    );
    try {
      await Stripe.instance.presentPaymentSheet();
      return PaymentResult.submitted;
    } on StripeException catch (e) {
      if (e.error.code == FailureCode.Canceled) return PaymentResult.cancelled;
      rethrow;
    }
  }

  /// Paymob Unified Checkout opens in the browser; when the customer comes
  /// back, the tracking screen already shows the result via Realtime.
  Future<PaymentResult> _payWithPaymob(String checkoutUrl) async {
    final opened = await launchUrl(
      Uri.parse(checkoutUrl),
      mode: LaunchMode.inAppBrowserView,
    );
    return opened ? PaymentResult.submitted : PaymentResult.cancelled;
  }
}
