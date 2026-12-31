/// Form validators. Each returns `null` when the value is acceptable and a
/// message that says how to fix it otherwise.
abstract final class Validators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');
  static final _phone = RegExp(r'^\+?\d{9,14}$');

  static String? required(String? value, String label) =>
      (value == null || value.trim().isEmpty) ? 'Enter $label' : null;

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your email';
    return _email.hasMatch(text)
        ? null
        : 'Enter an email like name@example.com';
  }

  static String? newPassword(String? value) {
    final text = value ?? '';
    if (text.length < 8) return 'Use at least 8 characters';
    if (!text.contains(RegExp(r'[A-Za-z]')) || !text.contains(RegExp(r'\d'))) {
      return 'Use at least one letter and one number';
    }
    return null;
  }

  static String? phone(String? value) {
    final text = (value ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (text.isEmpty) return 'Enter a phone number';
    return _phone.hasMatch(text) ? null : 'Enter 9 to 14 digits';
  }

  static String? postcode(String? value) =>
      RegExp(r'^\d{5}$').hasMatch(value?.trim() ?? '') ? null : 'Use 5 digits';

  static String digitsOnly(String? value) =>
      (value ?? '').replaceAll(RegExp(r'\D'), '');

  /// Checks length and the Luhn checksum.
  static String? cardNumber(String? value) {
    final digits = digitsOnly(value);
    if (digits.isEmpty) return 'Enter the card number';
    if (digits.length < 13 || digits.length > 19 || !_luhn(digits)) {
      return 'Check the card number';
    }
    return null;
  }

  /// Expects MM/YY. A card is valid through the last day of its month.
  static String? cardExpiry(String? value, DateTime now) {
    final match = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(value?.trim() ?? '');
    if (match == null) return 'Use MM/YY';
    final month = int.parse(match.group(1)!);
    final year = 2000 + int.parse(match.group(2)!);
    if (month < 1 || month > 12) return 'Use a month from 01 to 12';
    final firstInvalidDay = DateTime(year, month + 1);
    return now.isBefore(firstInvalidDay) ? null : 'This card has expired';
  }

  static String? cardCvc(String? value) =>
      RegExp(r'^\d{3,4}$').hasMatch(value?.trim() ?? '')
      ? null
      : 'Enter 3 or 4 digits';

  static bool _luhn(String digits) {
    var sum = 0;
    for (var i = 0; i < digits.length; i++) {
      var d = int.parse(digits[digits.length - 1 - i]);
      if (i.isOdd) {
        d *= 2;
        if (d > 9) d -= 9;
      }
      sum += d;
    }
    return sum % 10 == 0;
  }
}
