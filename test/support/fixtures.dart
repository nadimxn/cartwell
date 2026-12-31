import 'package:cartwell/features/addresses/domain/address.dart';
import 'package:cartwell/features/cart/domain/cart.dart';
import 'package:cartwell/features/cart/domain/order_totals.dart';
import 'package:cartwell/features/catalog/domain/product.dart';
import 'package:cartwell/features/orders/domain/delivery_method.dart';
import 'package:cartwell/features/orders/domain/order.dart';

const navy = ProductVariant(name: 'Navy', argb: 0xFF3B5B8C);
const clay = ProductVariant(name: 'Clay', argb: 0xFFC9543A);

Product product({
  String id = 'mug',
  String name = 'Test Mug',
  int priceSen = 4000,
  int? compareAtSen,
  int stock = 20,
}) => Product(
  id: id,
  name: name,
  category: ProductCategory.kitchen,
  tagline: 'A mug for tests',
  description: 'Holds test data.',
  priceSen: priceSen,
  compareAtSen: compareAtSen,
  stock: stock,
  art: 'mug',
  variants: const [navy, clay],
  specs: const {'Material': 'Stoneware'},
  addedAt: DateTime(2026),
  rating: 4.5,
  reviewCount: 2,
);

CartLine line(
  Product product, {
  int quantity = 1,
  ProductVariant variant = navy,
}) => CartLine(product: product, variant: variant, quantity: quantity);

const homeAddress = Address(
  id: 1,
  label: 'Home',
  recipient: 'Test Shopper',
  phone: '0123456789',
  line1: '1 Test Street',
  city: 'Ipoh',
  state: 'Perak',
  postcode: '30000',
  isDefault: true,
);

Order order({
  String id = 'CW-TEST',
  DateTime? placedAt,
  DateTime? cancelledAt,
  DeliveryMethod delivery = DeliveryMethod.standard,
  String productId = 'mug',
  int quantity = 2,
}) => Order(
  id: id,
  placedAt: placedAt ?? DateTime(2026, 5, 1, 10),
  cancelledAt: cancelledAt,
  items: [
    OrderItem(
      productId: productId,
      name: 'Test Mug',
      art: 'mug',
      variant: navy,
      unitPriceSen: 4000,
      quantity: quantity,
    ),
  ],
  totals: OrderTotals.of(subtotalSen: 4000 * quantity, delivery: delivery),
  delivery: delivery,
  address: homeAddress,
  paymentLabel: 'Visa ending 4242',
);
