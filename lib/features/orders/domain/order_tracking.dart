import 'delivery_method.dart';

enum OrderStatus {
  placed('Order placed', 'We have your order'),
  packed('Packed', 'Your items are boxed up'),
  shipped('Shipped', 'On its way to your area'),
  outForDelivery('Out for delivery', 'With the driver now'),
  delivered('Delivered', 'Left at your address'),
  cancelled('Cancelled', 'This order will not be sent');

  const OrderStatus(this.label, this.detail);

  final String label;
  final String detail;
}

class TrackingStep {
  const TrackingStep(this.status, this.at, {required this.reached});

  final OrderStatus status;
  final DateTime at;
  final bool reached;
}

/// Simulated courier tracking.
///
/// Status depends only on the time since the order was placed, compressed so a
/// demo order is delivered within minutes. Replace this class with carrier
/// data to use real tracking.
abstract final class OrderTracking {
  static const _standard = {
    OrderStatus.placed: Duration.zero,
    OrderStatus.packed: Duration(minutes: 1),
    OrderStatus.shipped: Duration(minutes: 3),
    OrderStatus.outForDelivery: Duration(minutes: 5),
    OrderStatus.delivered: Duration(minutes: 8),
  };

  static List<TrackingStep> timeline({
    required DateTime placedAt,
    required DeliveryMethod method,
    required DateTime now,
    DateTime? cancelledAt,
  }) {
    final speed = method == DeliveryMethod.express ? 2 : 1;
    final steps = [
      for (final MapEntry(key: status, value: offset) in _standard.entries)
        (status, placedAt.add(offset ~/ speed)),
    ];
    if (cancelledAt != null) {
      return [
        for (final (status, at) in steps)
          if (!at.isAfter(cancelledAt)) TrackingStep(status, at, reached: true),
        TrackingStep(OrderStatus.cancelled, cancelledAt, reached: true),
      ];
    }
    return [
      for (final (status, at) in steps)
        TrackingStep(status, at, reached: !at.isAfter(now)),
    ];
  }

  static OrderStatus statusAt({
    required DateTime placedAt,
    required DeliveryMethod method,
    required DateTime now,
    DateTime? cancelledAt,
  }) =>
      timeline(
            placedAt: placedAt,
            method: method,
            now: now,
            cancelledAt: cancelledAt,
          )
          .lastWhere(
            (s) => s.reached,
            orElse: () =>
                TrackingStep(OrderStatus.placed, placedAt, reached: true),
          )
          .status;
}
