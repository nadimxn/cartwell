import '../../addresses/domain/address.dart';
import '../../cart/domain/order_totals.dart';
import '../../catalog/domain/product.dart';
import 'delivery_method.dart';
import 'order_tracking.dart';

/// A purchased item. It copies the name and price so that later catalogue
/// changes never rewrite an old order.
class OrderItem {
  const OrderItem({
    required this.productId,
    required this.name,
    required this.art,
    required this.variant,
    required this.unitPriceSen,
    required this.quantity,
  });

  final String productId;
  final String name;
  final String art;
  final ProductVariant variant;
  final int unitPriceSen;
  final int quantity;

  int get totalSen => unitPriceSen * quantity;
}

class Order {
  const Order({
    required this.id,
    required this.placedAt,
    required this.items,
    required this.totals,
    required this.delivery,
    required this.address,
    required this.paymentLabel,
    this.promoCode,
    this.cancelledAt,
  });

  final String id;
  final DateTime placedAt;
  final List<OrderItem> items;
  final OrderTotals totals;
  final DeliveryMethod delivery;
  final Address address;

  /// For example "Visa ending 4242". Full card numbers are never stored.
  final String paymentLabel;
  final String? promoCode;
  final DateTime? cancelledAt;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  OrderStatus statusAt(DateTime now) => OrderTracking.statusAt(
    placedAt: placedAt,
    method: delivery,
    now: now,
    cancelledAt: cancelledAt,
  );

  List<TrackingStep> timelineAt(DateTime now) => OrderTracking.timeline(
    placedAt: placedAt,
    method: delivery,
    now: now,
    cancelledAt: cancelledAt,
  );

  /// Orders can be cancelled until they leave the warehouse.
  bool canCancelAt(DateTime now) => switch (statusAt(now)) {
    OrderStatus.placed || OrderStatus.packed => true,
    _ => false,
  };
}
