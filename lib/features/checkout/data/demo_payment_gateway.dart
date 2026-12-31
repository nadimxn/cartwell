import '../../../core/config/app_config.dart';
import '../../../core/error/app_exception.dart';
import '../domain/payment.dart';

/// Pretends to be a payment provider. It makes no network calls and moves no
/// money. Two published test numbers trigger failures so that the error
/// handling can be tried out.
class DemoPaymentGateway implements PaymentGateway {
  DemoPaymentGateway({this.delay = AppConfig.demoPaymentDelay});

  static const approvedCard = '4242 4242 4242 4242';
  static const declinedCard = '4000 0000 0000 0002';
  static const insufficientFundsCard = '4000 0000 0000 9995';

  final Duration delay;
  int _sequence = 0;

  @override
  Future<PaymentReceipt> charge({
    required int amountSen,
    required PaymentMethod method,
    CardDetails? card,
  }) async {
    if (method == PaymentMethod.cashOnDelivery) {
      return PaymentReceipt(
        reference: 'COD-${++_sequence}',
        label: 'Cash on delivery',
      );
    }
    if (card == null) throw const PaymentException('Enter your card details.');
    await Future<void>.delayed(delay);
    if (card.number == declinedCard.replaceAll(' ', '')) {
      throw const PaymentException(
        'Your card was declined. You have not been charged. '
        'Try another card or pay on delivery.',
      );
    }
    if (card.number == insufficientFundsCard.replaceAll(' ', '')) {
      throw const PaymentException(
        'This card does not have enough funds. You have not been charged.',
      );
    }
    return PaymentReceipt(
      reference: 'DEMO-${++_sequence}',
      label: '${card.brand} ending ${card.last4}',
    );
  }

  @override
  Future<void> refund(PaymentReceipt receipt) async {}
}
