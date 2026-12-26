import 'package:intl/intl.dart';

import '../config/app_config.dart';
import '../l10n/app_language.dart';

final _money = NumberFormat.decimalPatternDigits(
  locale: 'en',
  decimalDigits: 2,
);

/// `125.5` → `€125.50` in English and `125.50 €` in Arabic.
String formatMoney(num value) {
  final amount = _money.format(value);
  if (AppConfig.currency == 'EUR') return tr('€$amount', '$amount €');
  final symbol = switch (AppConfig.currency) {
    'EGP' => tr('EGP', 'ج.م'),
    'SAR' => tr('SAR', 'ر.س'),
    'AED' => tr('AED', 'د.إ'),
    'USD' => r'$',
    _ => AppConfig.currency,
  };
  return '$amount $symbol';
}

String formatTime(DateTime date) => DateFormat('hh:mm a', 'en').format(date);

String formatDateTime(DateTime date) =>
    DateFormat('dd/MM/yyyy  hh:mm a', 'en').format(date);

/// Relative time in the current language, in the style of "5 minutes ago".
String timeAgo(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return tr('Just now', 'الآن');
  if (diff.inMinutes < 60) {
    return tr('${diff.inMinutes} min ago', 'منذ ${diff.inMinutes} دقيقة');
  }
  if (diff.inHours < 24) {
    return tr('${diff.inHours} hr ago', 'منذ ${diff.inHours} ساعة');
  }
  return formatDateTime(date);
}

String shortId(String id) => '#${id.substring(0, 6).toUpperCase()}';
