import 'package:intl/intl.dart';

import '../config/app_config.dart';

final _whole = NumberFormat('#,##0', 'en');
final _cents = NumberFormat('#,##0.00', 'en');

/// Formats an integer amount of sen. Money is never stored as a double.
String formatMoney(int sen) {
  final sign = sen < 0 ? '-' : '';
  final value = sen.abs();
  final digits = value % 100 == 0
      ? _whole.format(value ~/ 100)
      : _cents.format(value / 100);
  return '$sign${AppConfig.currencySymbol} $digits';
}
