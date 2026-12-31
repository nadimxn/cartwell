import 'package:cartwell/core/utils/validators.dart';
import 'package:cartwell/features/checkout/domain/payment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('email', () {
    expect(Validators.email(' a.b@example.com '), isNull);
    for (final bad in ['', 'a@b', 'a b@c.com', '@c.com']) {
      expect(Validators.email(bad), isNotNull, reason: bad);
    }
  });

  test('new password needs length, a letter and a number', () {
    expect(Validators.newPassword('abcdefg1'), isNull);
    for (final bad in ['abc1', 'abcdefgh', '12345678']) {
      expect(Validators.newPassword(bad), isNotNull, reason: bad);
    }
  });

  test('phone and postcode', () {
    expect(Validators.phone('012-345 6789'), isNull);
    expect(Validators.phone('12345'), isNotNull);
    expect(Validators.postcode('05100'), isNull);
    expect(Validators.postcode('510'), isNotNull);
  });

  test('card number uses the Luhn checksum', () {
    expect(Validators.cardNumber('4242 4242 4242 4242'), isNull);
    expect(Validators.cardNumber('4242 4242 4242 4241'), isNotNull);
    expect(Validators.cardNumber('0'), isNotNull);
  });

  test('a card works until the end of its expiry month', () {
    expect(Validators.cardExpiry('05/26', DateTime(2026, 5, 31, 23)), isNull);
    expect(
      Validators.cardExpiry('05/26', DateTime(2026, 6)),
      contains('expired'),
    );
    expect(Validators.cardExpiry('12/26', DateTime(2026, 12, 31)), isNull);
    expect(Validators.cardExpiry('13/30', DateTime(2026)), isNotNull);
    expect(Validators.cardExpiry('1230', DateTime(2026)), isNotNull);
  });

  test('card brand and last four digits', () {
    CardDetails card(String number) =>
        CardDetails(number: number, holder: 'T', expiry: '01/30', cvc: '123');
    expect(card('4242 4242 4242 4242').brand, 'Visa');
    expect(card('5555 5555 5555 4444').brand, 'Mastercard');
    expect(card('3782 822463 10005').brand, 'American Express');
    expect(card('4242 4242 4242 4242').last4, '4242');
  });
}
