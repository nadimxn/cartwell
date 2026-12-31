import '../../../core/utils/validators.dart';

enum PaymentMethod {
  card('Card', 'Simulated in this demo'),
  cashOnDelivery('Cash on delivery', 'Pay the driver when it arrives');

  const PaymentMethod(this.label, this.detail);

  final String label;
  final String detail;
}

/// Card details held in memory while a payment runs. Never persist this class.
class CardDetails {
  CardDetails({
    required String number,
    required this.holder,
    required this.expiry,
    required this.cvc,
  }) : number = Validators.digitsOnly(number);

  final String number;
  final String holder;
  final String expiry;
  final String cvc;

  String get last4 => number.substring(number.length - 4);

  String get brand {
    if (number.startsWith('4')) return 'Visa';
    final two = int.tryParse(number.substring(0, 2)) ?? 0;
    final four = int.tryParse(number.substring(0, 4)) ?? 0;
    if ((two >= 51 && two <= 55) || (four >= 2221 && four <= 2720)) {
      return 'Mastercard';
    }
    if (two == 34 || two == 37) return 'American Express';
    return 'Card';
  }
}

class PaymentReceipt {
  const PaymentReceipt({required this.reference, required this.label});

  final String reference;

  /// Safe to store and show, for example "Visa ending 4242".
  final String label;
}

/// The boundary to a payment provider. See docs/INTEGRATION.md.
abstract interface class PaymentGateway {
  /// Throws a `PaymentException` when the payment is refused.
  Future<PaymentReceipt> charge({
    required int amountSen,
    required PaymentMethod method,
    CardDetails? card,
  });

  Future<void> refund(PaymentReceipt receipt);
}
