import 'package:cartwell/core/error/app_exception.dart';
import 'package:cartwell/core/utils/money.dart';
import 'package:cartwell/features/cart/domain/cart.dart';
import 'package:cartwell/features/cart/domain/order_totals.dart';
import 'package:cartwell/features/cart/domain/promo_code.dart';
import 'package:cartwell/features/orders/domain/delivery_method.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

void main() {
  test('money shows cents only when there are any', () {
    expect(formatMoney(129900), 'RM 1,299');
    expect(formatMoney(4550), 'RM 45.50');
    expect(formatMoney(5), 'RM 0.05');
    expect(formatMoney(-2500), '-RM 25');
  });

  group('OrderTotals', () {
    test('charges for delivery just below the free threshold', () {
      final totals = OrderTotals.of(subtotalSen: 14999);
      expect(totals.shippingSen, 800);
      expect(totals.totalSen, 15799);
      expect(totals.untilFreeShippingSen, 1);
    });

    test('standard delivery is free at the threshold, express is not', () {
      expect(OrderTotals.of(subtotalSen: 15000).shippingSen, 0);
      expect(
        OrderTotals.of(
          subtotalSen: 15000,
          delivery: DeliveryMethod.express,
        ).shippingSen,
        1800,
      );
    });

    test('an empty cart costs nothing', () {
      expect(OrderTotals.of(subtotalSen: 0).totalSen, 0);
    });

    test('a percentage promo rounds to whole sen', () {
      final promo = PromoCodes.redeem('welcome10', subtotalSen: 9995);
      final totals = OrderTotals.of(subtotalSen: 9995, promo: promo);
      expect(totals.discountSen, 1000);
      expect(totals.totalSen, 9995 - 1000 + 800);
    });

    test('a promo stops applying when the cart drops below its minimum', () {
      final promo = PromoCodes.redeem('HOME25', subtotalSen: 20000);
      expect(
        OrderTotals.of(subtotalSen: 20000, promo: promo).discountSen,
        2500,
      );
      expect(OrderTotals.of(subtotalSen: 19999, promo: promo).discountSen, 0);
    });

    test('the free delivery promo covers standard delivery only', () {
      final promo = PromoCodes.redeem(' freeship ', subtotalSen: 1000);
      expect(OrderTotals.of(subtotalSen: 1000, promo: promo).shippingSen, 0);
      expect(
        OrderTotals.of(
          subtotalSen: 1000,
          promo: promo,
          delivery: DeliveryMethod.express,
        ).shippingSen,
        1800,
      );
    });
  });

  group('PromoCodes', () {
    Matcher refusedWith(String text) => throwsA(
      isA<PromoException>().having((e) => e.message, 'message', contains(text)),
    );

    test('explains why a code is refused', () {
      expect(
        () => PromoCodes.redeem('', subtotalSen: 1),
        refusedWith('Enter a promo code'),
      );
      expect(
        () => PromoCodes.redeem('nope', subtotalSen: 1),
        refusedWith('"NOPE" is not a valid code'),
      );
      expect(
        () => PromoCodes.redeem('HOME25', subtotalSen: 15000),
        refusedWith('Add RM 50 more'),
      );
    });
  });

  group('Cart', () {
    test('counts units and money across lines', () {
      final cart = Cart([
        line(product(), quantity: 2),
        line(product(id: 'pen', priceSen: 8900)),
      ]);
      expect(cart.itemCount, 3);
      expect(cart.subtotalSen, 16900);
      expect(cart.shortages, isEmpty);
    });

    test('colours of one product share its stock', () {
      final scarce = product(stock: 3);
      final cart = Cart([
        line(scarce, quantity: 2),
        line(scarce, quantity: 2, variant: clay),
      ]);
      expect(cart.unitsOf('mug'), 4);
      expect(cart.shortages, [scarce]);
    });
  });
}
