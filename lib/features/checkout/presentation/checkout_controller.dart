import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../addresses/domain/address.dart';
import '../../auth/presentation/session_controller.dart';
import '../../cart/domain/order_totals.dart';
import '../../cart/presentation/cart_controller.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../../orders/domain/delivery_method.dart';
import '../../orders/domain/order.dart';
import '../../orders/presentation/order_providers.dart';
import '../domain/payment.dart';

class CheckoutState {
  const CheckoutState({
    this.addressId,
    this.delivery = DeliveryMethod.standard,
    this.method = PaymentMethod.card,
    this.submitting = false,
  });

  /// Null means "use the default address".
  final int? addressId;
  final DeliveryMethod delivery;
  final PaymentMethod method;
  final bool submitting;

  Address? addressFrom(List<Address> addresses) =>
      addresses.where((a) => a.id == addressId).firstOrNull ??
      addresses.firstOrNull;

  CheckoutState copyWith({
    int? addressId,
    DeliveryMethod? delivery,
    PaymentMethod? method,
    bool? submitting,
  }) => CheckoutState(
    addressId: addressId ?? this.addressId,
    delivery: delivery ?? this.delivery,
    method: method ?? this.method,
    submitting: submitting ?? this.submitting,
  );
}

final checkoutProvider =
    NotifierProvider.autoDispose<CheckoutController, CheckoutState>(
      CheckoutController.new,
    );

final checkoutTotalsProvider = Provider.autoDispose<OrderTotals>(
  (ref) => OrderTotals.of(
    subtotalSen: ref.watch(cartProvider).value?.subtotalSen ?? 0,
    delivery: ref.watch(checkoutProvider.select((s) => s.delivery)),
    promo: ref.watch(promoProvider),
  ),
);

class CheckoutController extends Notifier<CheckoutState> {
  @override
  CheckoutState build() => const CheckoutState();

  void selectAddress(int id) => state = state.copyWith(addressId: id);

  void selectDelivery(DeliveryMethod delivery) =>
      state = state.copyWith(delivery: delivery);

  void selectMethod(PaymentMethod method) =>
      state = state.copyWith(method: method);

  /// Pays and stores the order. Errors go to the caller to display.
  Future<Order> submit({required Address address, CardDetails? card}) async {
    // Keep this provider alive until the payment settles, even if the
    // shopper leaves the screen.
    final link = ref.keepAlive();
    state = state.copyWith(submitting: true);
    try {
      final order = await ref.read(placeOrderProvider)(
        ownerId: ref.read(ownerIdProvider),
        cart: await ref.read(cartProvider.future),
        address: address,
        delivery: state.delivery,
        method: state.method,
        card: card,
        promo: ref.read(promoProvider),
      );
      ref.read(promoProvider.notifier).clear();
      ref.read(catalogRevisionProvider.notifier).bump();
      ref.invalidate(ordersProvider);
      return order;
    } finally {
      state = state.copyWith(submitting: false);
      link.close();
    }
  }
}
