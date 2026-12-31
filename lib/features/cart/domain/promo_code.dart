import '../../../core/error/app_exception.dart';
import '../../../core/utils/money.dart';

enum PromoKind { percent, amount, freeShipping }

class PromoCode {
  const PromoCode({
    required this.code,
    required this.description,
    required this.kind,
    this.value = 0,
    this.minSubtotalSen = 0,
  });

  final String code;
  final String description;
  final PromoKind kind;

  /// A percentage or an amount in sen, depending on [kind].
  final int value;
  final int minSubtotalSen;

  bool appliesTo(int subtotalSen) => subtotalSen >= minSubtotalSen;

  int discountOn(int subtotalSen) {
    if (!appliesTo(subtotalSen)) return 0;
    return switch (kind) {
      PromoKind.percent => (subtotalSen * value / 100).round(),
      PromoKind.amount => value.clamp(0, subtotalSen),
      PromoKind.freeShipping => 0,
    };
  }
}

/// Codes the demo store accepts. A real store would check these on a server.
abstract final class PromoCodes {
  static const all = [
    PromoCode(
      code: 'WELCOME10',
      description: '10% off everything',
      kind: PromoKind.percent,
      value: 10,
    ),
    PromoCode(
      code: 'HOME25',
      description: 'RM 25 off orders over RM 200',
      kind: PromoKind.amount,
      value: 2500,
      minSubtotalSen: 20000,
    ),
    PromoCode(
      code: 'FREESHIP',
      description: 'Free standard delivery',
      kind: PromoKind.freeShipping,
    ),
  ];

  /// Throws a [PromoException] that explains why a code was refused.
  static PromoCode redeem(String input, {required int subtotalSen}) {
    final code = input.trim().toUpperCase();
    if (code.isEmpty) throw const PromoException('Enter a promo code');
    final promo = all.where((p) => p.code == code).firstOrNull;
    if (promo == null) throw PromoException('"$code" is not a valid code');
    if (!promo.appliesTo(subtotalSen)) {
      final missing = formatMoney(promo.minSubtotalSen - subtotalSen);
      throw PromoException('Add $missing more to use $code');
    }
    return promo;
  }
}
