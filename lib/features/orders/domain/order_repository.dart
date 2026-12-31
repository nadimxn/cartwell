import 'order.dart';

abstract interface class OrderRepository {
  /// Newest first.
  Future<List<Order>> all(String ownerId);

  Future<Order> byId(String ownerId, String orderId);

  /// Saves the order, takes the items out of stock and empties the cart in one
  /// transaction. Throws an `OutOfStockException` and changes nothing when an
  /// item sold out in the meantime.
  Future<void> place(String ownerId, Order order);

  /// Cancels an order and returns its items to stock. Throws an
  /// `OrderException` when it has already shipped.
  Future<void> cancel(String ownerId, String orderId, DateTime now);
}
