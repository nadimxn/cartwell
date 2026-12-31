import '../../catalog/domain/product.dart';

class CartLine {
  const CartLine({
    required this.product,
    required this.variant,
    required this.quantity,
  });

  final Product product;
  final ProductVariant variant;
  final int quantity;

  int get totalSen => product.priceSen * quantity;
}

class Cart {
  const Cart(this.lines);

  static const empty = Cart([]);

  final List<CartLine> lines;

  bool get isEmpty => lines.isEmpty;
  int get itemCount => lines.fold(0, (sum, line) => sum + line.quantity);
  int get subtotalSen => lines.fold(0, (sum, line) => sum + line.totalSen);

  /// Units of a product across all colours, because colours share one stock.
  int unitsOf(String productId) => lines
      .where((line) => line.product.id == productId)
      .fold(0, (sum, line) => sum + line.quantity);

  /// Products that no longer have enough stock for this cart.
  List<Product> get shortages {
    final seen = <String>{};
    return [
      for (final line in lines)
        if (seen.add(line.product.id) &&
            unitsOf(line.product.id) > line.product.stock)
          line.product,
    ];
  }
}
