import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/layout.dart';
import '../../data/demo_payment_gateway.dart';
import '../../domain/payment.dart';

/// Collects card details. The state is reachable through a [GlobalKey] so the
/// checkout screen can validate and read it when the shopper pays.
class CardForm extends StatefulWidget {
  const CardForm({required this.now, super.key});

  final DateTime Function() now;

  @override
  State<CardForm> createState() => CardFormState();
}

class CardFormState extends State<CardForm> {
  final _form = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _holder = TextEditingController();
  final _expiry = TextEditingController();
  final _cvc = TextEditingController();

  @override
  void dispose() {
    for (final field in [_number, _holder, _expiry, _cvc]) {
      field.dispose();
    }
    super.dispose();
  }

  /// Returns the card, or null after marking the fields that need attention.
  CardDetails? read() => _form.currentState!.validate()
      ? CardDetails(
          number: _number.text,
          holder: _holder.text.trim(),
          expiry: _expiry.text,
          cvc: _cvc.text,
        )
      : null;

  void _fill(String number) {
    final year = (widget.now().year + 3) % 100;
    _number.text = number;
    _holder.text = 'Demo Shopper';
    _expiry.text = '12/${year.toString().padLeft(2, '0')}';
    _cvc.text = '123';
    _form.currentState!.validate();
  }

  @override
  Widget build(BuildContext context) => Panel(
    child: Form(
      key: _form,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Use a test card. Real card numbers are not needed, and nothing '
            'you type here is saved or sent.',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final (label, number) in const [
                ('Card that works', DemoPaymentGateway.approvedCard),
                ('Declined card', DemoPaymentGateway.declinedCard),
                ('No funds', DemoPaymentGateway.insufficientFundsCard),
              ])
                ActionChip(label: Text(label), onPressed: () => _fill(number)),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _number,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: [CardNumberFormatter()],
            decoration: const InputDecoration(labelText: 'Card number'),
            validator: Validators.cardNumber,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _holder,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name on card'),
            validator: (value) =>
                Validators.required(value, 'the name on the card'),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _expiry,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [ExpiryFormatter()],
                  decoration: const InputDecoration(
                    labelText: 'Expiry',
                    hintText: 'MM/YY',
                  ),
                  validator: (value) =>
                      Validators.cardExpiry(value, widget.now()),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _cvc,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  decoration: const InputDecoration(labelText: 'CVC'),
                  validator: Validators.cardCvc,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Groups digits in fours while typing.
class CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = Validators.digitsOnly(newValue.text);
    if (digits.length > 19) digits = digits.substring(0, 19);
    return _atEnd(
      [
        for (var i = 0; i < digits.length; i += 4)
          digits.substring(i, (i + 4).clamp(0, digits.length)),
      ].join(' '),
    );
  }
}

/// Inserts the slash in MM/YY.
class ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = Validators.digitsOnly(newValue.text);
    if (digits.length > 4) digits = digits.substring(0, 4);
    return _atEnd(
      digits.length <= 2
          ? digits
          : '${digits.substring(0, 2)}/${digits.substring(2)}',
    );
  }
}

TextEditingValue _atEnd(String text) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: text.length),
);
