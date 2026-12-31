import '../../../core/error/app_exception.dart';
import '../../addresses/domain/address.dart';
import '../../cart/domain/cart.dart';
import '../../cart/domain/order_totals.dart';
import '../../cart/domain/promo_code.dart';
import '../../orders/domain/delivery_method.dart';
import '../../orders/domain/order.dart';
import '../../orders/domain/order_repository.dart';
import 'payment.dart';

/// Takes payment and stores the order. If the order cannot be stored after a
/// successful payment, the payment is refunded.
class PlaceOrder {
  const PlaceOrder({
    required this.orders,
    required this.payments,
    required this.now,
    required this.newOrderId,
  });

  final OrderRepository orders;
  final PaymentGateway payments;
  final DateTime Function() now;
  final String Function() newOrderId;

  Future<Order> call({
    required String ownerId,
    required Cart cart,
    required Address address,
    required DeliveryMethod delivery,
    required PaymentMethod method,
    CardDetails? card,
    PromoCode? promo,
  }) async {
    if (cart.isEmpty) throw const OrderException('Your cart is empty.');
    final short = cart.shortages.firstOrNull;
    if (short != null) {
      throw OutOfStockException(
        '${short.name} does not have enough stock. Update your cart.',
      );
    }

    final totals = OrderTotals.of(
      subtotalSen: cart.subtotalSen,
      delivery: delivery,
      promo: promo,
    );
    final receipt = await payments.charge(
      amountSen: totals.totalSen,
      method: method,
      card: card,
    );
    final order = Order(
      id: newOrderId(),
      placedAt: now(),
      items: [
        for (final line in cart.lines)
          OrderItem(
            productId: line.product.id,
            name: line.product.name,
            art: line.product.art,
            variant: line.variant,
            unitPriceSen: line.product.priceSen,
            quantity: line.quantity,
          ),
      ],
      totals: totals,
      delivery: delivery,
      address: address,
      paymentLabel: receipt.label,
      promoCode: promo?.code,
    );
    try {
      await orders.place(ownerId, order);
    } catch (_) {
      await payments.refund(receipt);
      rethrow;
    }
    return order;
  }
}
