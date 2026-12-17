import 'package:intl/intl.dart';

import '../config/app_config.dart';

final _money = NumberFormat.decimalPatternDigits(locale: 'en', decimalDigits: 2);

/// `125.5` → `125.50 ج.م` (or the configured currency code).
String formatMoney(num value) {
  final symbol = switch (AppConfig.currency) {
    'EGP' => 'ج.م',
    'SAR' => 'ر.س',
    'AED' => 'د.إ',
    'USD' => r'$',
    _ => AppConfig.currency,
  };
  return '${_money.format(value)} $symbol';
}

String formatTime(DateTime date) => DateFormat('hh:mm a', 'en').format(date);

String formatDateTime(DateTime date) =>
    DateFormat('dd/MM/yyyy  hh:mm a', 'en').format(date);

/// "منذ 5 دقائق" style relative time.
String timeAgo(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return 'الآن';
  if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
  if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
  return formatDateTime(date);
}

String shortId(String id) => '#${id.substring(0, 6).toUpperCase()}';
