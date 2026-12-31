import '../../../core/config/app_config.dart';
import '../../orders/domain/delivery_method.dart';
import 'promo_code.dart';

/// The price breakdown for a cart. The cart, checkout and stored order all use
/// this class, so they can never disagree.
class OrderTotals {
  const OrderTotals({
    required this.subtotalSen,
    required this.discountSen,
    required this.shippingSen,
  });

  factory OrderTotals.of({
    required int subtotalSen,
    DeliveryMethod delivery = DeliveryMethod.standard,
    PromoCode? promo,
  }) {
    if (subtotalSen <= 0) {
      return const OrderTotals(subtotalSen: 0, discountSen: 0, shippingSen: 0);
    }
    final freeByPromo =
        promo?.kind == PromoKind.freeShipping && promo!.appliesTo(subtotalSen);
    final free =
        delivery == DeliveryMethod.standard &&
        (freeByPromo || subtotalSen >= AppConfig.freeShippingThresholdSen);
    return OrderTotals(
      subtotalSen: subtotalSen,
      discountSen: promo?.discountOn(subtotalSen) ?? 0,
      shippingSen: free ? 0 : delivery.feeSen,
    );
  }

  final int subtotalSen;
  final int discountSen;
  final int shippingSen;

  int get totalSen => subtotalSen - discountSen + shippingSen;

  /// How much more to spend before standard delivery is free.
  int get untilFreeShippingSen =>
      (AppConfig.freeShippingThresholdSen - subtotalSen).clamp(
        0,
        AppConfig.freeShippingThresholdSen,
      );
}
