import 'package:cartwell/core/error/app_exception.dart';
import 'package:cartwell/features/cart/domain/cart.dart';
import 'package:cartwell/features/cart/domain/promo_code.dart';
import 'package:cartwell/features/checkout/data/demo_payment_gateway.dart';
import 'package:cartwell/features/checkout/domain/payment.dart';
import 'package:cartwell/features/checkout/domain/place_order.dart';
import 'package:cartwell/features/orders/domain/delivery_method.dart';
import 'package:cartwell/features/orders/domain/order.dart';
import 'package:cartwell/features/orders/domain/order_tracking.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import '../support/fixtures.dart';

void main() {
  final placedAt = DateTime(2026, 5, 1, 10);

  group('tracking', () {
    test('moves through every status as time passes', () {
      final o = order(placedAt: placedAt);
      OrderStatus at(Duration d) => o.statusAt(placedAt.add(d));
      expect(at(Duration.zero), OrderStatus.placed);
      expect(at(const Duration(seconds: 59)), OrderStatus.placed);
      expect(at(const Duration(minutes: 1)), OrderStatus.packed);
      expect(at(const Duration(minutes: 3)), OrderStatus.shipped);
      expect(at(const Duration(minutes: 5)), OrderStatus.outForDelivery);
      expect(at(const Duration(days: 9)), OrderStatus.delivered);
    });

    test('express is twice as fast', () {
      final o = order(placedAt: placedAt, delivery: DeliveryMethod.express);
      expect(
        o.statusAt(placedAt.add(const Duration(minutes: 4))),
        OrderStatus.delivered,
      );
    });

    test('a cancelled order stays cancelled and drops future steps', () {
      final o = order(
        placedAt: placedAt,
        cancelledAt: placedAt.add(const Duration(seconds: 70)),
      );
      final later = placedAt.add(const Duration(days: 1));
      expect(o.statusAt(later), OrderStatus.cancelled);
      expect(o.timelineAt(later).map((s) => s.status), [
        OrderStatus.placed,
        OrderStatus.packed,
        OrderStatus.cancelled,
      ]);
    });

    test('can be cancelled only before shipping', () {
      final o = order(placedAt: placedAt);
      expect(o.canCancelAt(placedAt.add(const Duration(minutes: 2))), isTrue);
      expect(o.canCancelAt(placedAt.add(const Duration(minutes: 3))), isFalse);
    });

    test('a clock set backwards still gives a status', () {
      final o = order(placedAt: placedAt);
      expect(
        o.statusAt(placedAt.subtract(const Duration(hours: 1))),
        OrderStatus.placed,
      );
    });
  });

  group('PlaceOrder', () {
    PlaceOrder useCase(FakeOrders orders, FakePayments payments) => PlaceOrder(
      orders: orders,
      payments: payments,
      now: () => placedAt,
      newOrderId: () => 'CW-1',
    );

    Future<Order> run(PlaceOrder place, Cart cart, {PromoCode? promo}) => place(
      ownerId: 'guest',
      cart: cart,
      address: homeAddress,
      delivery: DeliveryMethod.standard,
      method: PaymentMethod.card,
      promo: promo,
    );

    test('charges the total and stores a snapshot', () async {
      final orders = FakeOrders(), payments = FakePayments();
      final placed = await run(
        useCase(orders, payments),
        Cart([line(product(), quantity: 2)]),
        promo: PromoCodes.redeem('WELCOME10', subtotalSen: 8000),
      );
      expect(payments.charged, [8000 - 800 + 800]);
      expect(orders.orders.single.id, 'CW-1');
      expect(placed.promoCode, 'WELCOME10');
      expect(placed.items.single.unitPriceSen, 4000);
    });

    test('refunds when the order cannot be stored', () async {
      final orders = FakeOrders()
        ..placeError = const OutOfStockException('Sold out');
      final payments = FakePayments();
      await expectLater(
        run(useCase(orders, payments), Cart([line(product())])),
        throwsA(isA<OutOfStockException>()),
      );
      expect(payments.refunded, hasLength(1));
    });

    test('never charges for an empty or unavailable cart', () async {
      final payments = FakePayments();
      final place = useCase(FakeOrders(), payments);
      await expectLater(run(place, Cart.empty), throwsA(isA<OrderException>()));
      await expectLater(
        run(place, Cart([line(product(stock: 1), quantity: 2)])),
        throwsA(isA<OutOfStockException>()),
      );
      expect(payments.charged, isEmpty);
    });
  });

  group('DemoPaymentGateway', () {
    final gateway = DemoPaymentGateway(delay: Duration.zero);
    Future<PaymentReceipt> pay(String number) => gateway.charge(
      amountSen: 100,
      method: PaymentMethod.card,
      card: CardDetails(number: number, holder: 'T', expiry: '1', cvc: '1'),
    );

    test('approves, declines and labels cards', () async {
      final receipt = await pay(DemoPaymentGateway.approvedCard);
      expect(receipt.label, 'Visa ending 4242');
      await expectLater(
        pay(DemoPaymentGateway.declinedCard),
        throwsA(isA<PaymentException>()),
      );
      await expectLater(
        pay(DemoPaymentGateway.insufficientFundsCard),
        throwsA(isA<PaymentException>()),
      );
    });

    test('cash on delivery needs no card', () async {
      final receipt = await gateway.charge(
        amountSen: 100,
        method: PaymentMethod.cashOnDelivery,
      );
      expect(receipt.label, 'Cash on delivery');
    });
  });
}
