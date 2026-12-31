import 'cart.dart';

abstract interface class CartRepository {
  Future<Cart> load(String ownerId);

  /// Adds units to a line. Throws an `OutOfStockException` when the cart would
  /// hold more than the stock or the per-line limit.
  Future<void> add({
    required String ownerId,
    required String productId,
    required String variant,
    required int quantity,
  });

  /// Sets a line to an exact quantity; zero removes it.
  Future<void> setQuantity({
    required String ownerId,
    required String productId,
    required String variant,
    required int quantity,
  });

  Future<void> clear(String ownerId);
}
