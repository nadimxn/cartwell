import 'package:cartwell/core/error/app_exception.dart';
import 'package:cartwell/core/preferences/preferences_store.dart';
import 'package:cartwell/features/addresses/domain/address.dart';
import 'package:cartwell/features/addresses/domain/address_repository.dart';
import 'package:cartwell/features/auth/domain/app_user.dart';
import 'package:cartwell/features/auth/domain/auth_repository.dart';
import 'package:cartwell/features/cart/domain/cart.dart';
import 'package:cartwell/features/cart/domain/cart_repository.dart';
import 'package:cartwell/features/catalog/domain/catalog_repository.dart';
import 'package:cartwell/features/catalog/domain/product.dart';
import 'package:cartwell/features/catalog/domain/product_query.dart';
import 'package:cartwell/features/catalog/domain/review.dart';
import 'package:cartwell/features/checkout/domain/payment.dart';
import 'package:cartwell/features/orders/domain/order.dart';
import 'package:cartwell/features/orders/domain/order_repository.dart';
import 'package:cartwell/features/wishlist/domain/wishlist_repository.dart';

class FakeCatalog implements CatalogRepository {
  FakeCatalog(this.products);

  List<Product> products;
  Object? error;
  final savedReviews = <Review>[];
  final _searches = <String>[];

  @override
  Future<List<Product>> search(ProductQuery query) async {
    if (error case final error?) throw error;
    return products
        .where((p) => p.name.toLowerCase().contains(query.text.toLowerCase()))
        .where((p) => query.category == null || p.category == query.category)
        .where((p) => !query.onSaleOnly || p.onSale)
        .toList();
  }

  @override
  Future<Product> byId(String id) async => products.firstWhere(
    (p) => p.id == id,
    orElse: () => throw const NotFoundException('Not found'),
  );

  @override
  Future<List<Product>> byIds(List<String> ids) async => [
    for (final id in ids) await byId(id),
  ];

  @override
  Future<List<Review>> reviews(
    String productId, {
    required String ownerId,
  }) async => savedReviews;

  @override
  Future<void> saveReview({
    required String productId,
    required String ownerId,
    required String author,
    required int rating,
    required String body,
  }) async => savedReviews.add(
    Review(
      author: author,
      rating: rating,
      body: body,
      createdAt: DateTime.now(),
      isMine: true,
    ),
  );

  @override
  Future<void> recordView(String productId, {required String ownerId}) async {}

  @override
  Future<List<Product>> recentlyViewed(
    String ownerId, {
    int limit = 10,
  }) async => const [];

  @override
  Future<void> recordSearch(String text, {required String ownerId}) async =>
      _searches.insert(0, text);

  @override
  Future<List<String>> recentSearches(String ownerId, {int limit = 6}) async =>
      List.of(_searches);

  @override
  Future<void> clearRecentSearches(String ownerId) async => _searches.clear();
}

class FakeCart implements CartRepository {
  FakeCart(this.catalog, [List<CartLine> lines = const []])
    : lines = List.of(lines);

  final FakeCatalog catalog;
  final List<CartLine> lines;

  @override
  Future<Cart> load(String ownerId) async => Cart(List.of(lines));

  @override
  Future<void> add({
    required String ownerId,
    required String productId,
    required String variant,
    required int quantity,
  }) async {
    final i = _index(productId, variant);
    await setQuantity(
      ownerId: ownerId,
      productId: productId,
      variant: variant,
      quantity: quantity + (i < 0 ? 0 : lines[i].quantity),
    );
  }

  @override
  Future<void> setQuantity({
    required String ownerId,
    required String productId,
    required String variant,
    required int quantity,
  }) async {
    final product = await catalog.byId(productId);
    if (quantity > product.stock) {
      throw OutOfStockException('Only ${product.stock} in stock.');
    }
    final i = _index(productId, variant);
    if (i >= 0) lines.removeAt(i);
    if (quantity > 0) {
      lines.insert(
        i < 0 ? lines.length : i,
        CartLine(
          product: product,
          variant: product.variantNamed(variant),
          quantity: quantity,
        ),
      );
    }
  }

  int _index(String id, String variant) =>
      lines.indexWhere((l) => l.product.id == id && l.variant.name == variant);

  @override
  Future<void> clear(String ownerId) async => lines.clear();
}

class FakeOrders implements OrderRepository {
  FakeOrders({this.cart, List<Order> orders = const []})
    : orders = List.of(orders);

  final FakeCart? cart;
  final List<Order> orders;
  Object? placeError;

  @override
  Future<List<Order>> all(String ownerId) async => List.of(orders);

  @override
  Future<Order> byId(String ownerId, String orderId) async =>
      orders.firstWhere((o) => o.id == orderId);

  @override
  Future<void> place(String ownerId, Order order) async {
    if (placeError case final error?) throw error;
    orders.insert(0, order);
    cart?.lines.clear();
  }

  @override
  Future<void> cancel(String ownerId, String orderId, DateTime now) async {}
}

class FakePayments implements PaymentGateway {
  FakePayments({this.error});

  final Object? error;
  final charged = <int>[];
  final refunded = <PaymentReceipt>[];

  @override
  Future<PaymentReceipt> charge({
    required int amountSen,
    required PaymentMethod method,
    CardDetails? card,
  }) async {
    if (error case final error?) throw error;
    charged.add(amountSen);
    return const PaymentReceipt(reference: 'T-1', label: 'Visa ending 4242');
  }

  @override
  Future<void> refund(PaymentReceipt receipt) async => refunded.add(receipt);
}

class FakeWishlist implements WishlistRepository {
  final saved = <String>[];

  @override
  Future<List<String>> ids(String ownerId) async => List.of(saved);

  @override
  Future<void> add(String ownerId, String productId) async =>
      saved.insert(0, productId);

  @override
  Future<void> remove(String ownerId, String productId) async =>
      saved.remove(productId);
}

class FakeAddresses implements AddressRepository {
  FakeAddresses([List<Address> addresses = const []])
    : addresses = List.of(addresses);

  final List<Address> addresses;

  @override
  Future<List<Address>> all(String ownerId) async => List.of(addresses);

  @override
  Future<int> save(String ownerId, Address address) async {
    final id = address.id ?? addresses.length + 1;
    addresses.add(Address.fromJson({...address.toJson(), 'id': id}));
    return id;
  }

  @override
  Future<void> delete(String ownerId, int id) async =>
      addresses.removeWhere((a) => a.id == id);
}

class FakeAuth implements AuthRepository {
  String? claimedBy;

  static const user = AppUser(
    id: 'u1',
    name: 'Test Shopper',
    email: 'test@example.com',
  );

  @override
  Future<AppUser?> byId(String id) async => user;

  @override
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async => AppUser(id: 'u2', name: name, email: email);

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async => password == 'right-pass1'
      ? user
      : throw const AuthException('That email and password do not match.');

  @override
  Future<AppUser> updateName(String userId, String name) async =>
      AppUser(id: userId, name: name, email: user.email);

  @override
  Future<void> claimGuestData(String userId) async => claimedBy = userId;
}

class FakePreferences implements PreferencesStore {
  String? theme;
  String? userId;

  @override
  Future<String?> themeMode() async => theme;

  @override
  Future<void> setThemeMode(String name) async => theme = name;

  @override
  Future<String?> signedInUserId() async => userId;

  @override
  Future<void> setSignedInUserId(String? id) async => userId = id;
}
