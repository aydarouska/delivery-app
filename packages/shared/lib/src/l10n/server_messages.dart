import 'app_language.dart';

/// The database raises its business-rule errors in Arabic (see
/// `supabase/migrations/20261130000002_business_logic.sql`). These are the
/// English versions; groups in a pattern fill `{1}` and `{2}`.
final _english = <RegExp, String>{
  RegExp(r'^السلة فاضية$'): 'Your cart is empty',
  RegExp(r'^المطعم غير موجود$'): 'Restaurant not found',
  RegExp(r'^المطعم مقفول دلوقتي$'): 'The restaurant is closed right now',
  RegExp(r'^كمية غير صحيحة$'): 'Invalid quantity',
  RegExp(r'^صنف غير موجود في منيو المطعم$'):
      'This item is not on the restaurant menu',
  RegExp(r'^الصنف "(.+)" مش متاح دلوقتي$'): '"{1}" is unavailable right now',
  RegExp(r'^أقل طلب من المطعم ده (.+)$'):
      'The minimum order for this restaurant is {1}',
  RegExp(r'^الطلب غير موجود$'): 'Order not found',
  RegExp(r'^مش مسموح تغيّر الطلب من (\S+) إلى (\S+)$'):
      'The order cannot change from {1} to {2}',
  RegExp(r'^خلّص التوصيلة الحالية الأول$'):
      'Finish your current delivery first',
  RegExp(r'^الطلب ده اتاخد أو مبقاش متاح$'):
      'This order was taken or is no longer available',
};

/// Shows a database error in the current language. Unknown messages are
/// returned unchanged.
String translateServerMessage(String message) {
  if (appLanguage.current == AppLanguage.arabic) return message;
  final text = message.trim();
  for (final MapEntry(key: pattern, value: english) in _english.entries) {
    final match = pattern.firstMatch(text);
    if (match == null) continue;
    var result = english;
    for (var i = 1; i <= match.groupCount; i++) {
      result = result.replaceAll('{$i}', match.group(i)!);
    }
    return result;
  }
  return message;
}
