import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../core/database/app_database.dart';
import '../core/preferences/preferences_store.dart';
import '../features/addresses/data/sqlite_address_repository.dart';
import '../features/addresses/domain/address_repository.dart';
import '../features/assistant/data/on_device_assistant.dart';
import '../features/assistant/domain/shopping_assistant.dart';
import '../features/auth/data/local_auth_repository.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/cart/data/sqlite_cart_repository.dart';
import '../features/cart/domain/cart_repository.dart';
import '../features/catalog/data/sqlite_catalog_repository.dart';
import '../features/catalog/domain/catalog_repository.dart';
import '../features/checkout/data/demo_payment_gateway.dart';
import '../features/checkout/domain/payment.dart';
import '../features/checkout/domain/place_order.dart';
import '../features/orders/data/sqlite_order_repository.dart';
import '../features/orders/domain/order_repository.dart';
import '../features/wishlist/data/sqlite_wishlist_repository.dart';
import '../features/wishlist/domain/wishlist_repository.dart';

/// The composition root. To connect a real backend, change the class that a
/// provider returns here. Screens depend only on the interfaces.

final databaseProvider = Provider<Database>(
  (ref) => throw StateError('databaseProvider must be overridden at startup'),
);

final preferencesProvider = Provider<PreferencesStore>(
  (ref) => SharedPreferencesStore(),
);

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => SqliteCatalogRepository(ref.watch(databaseProvider)),
);

final cartRepositoryProvider = Provider<CartRepository>(
  (ref) => SqliteCartRepository(ref.watch(databaseProvider)),
);

final wishlistRepositoryProvider = Provider<WishlistRepository>(
  (ref) => SqliteWishlistRepository(ref.watch(databaseProvider)),
);

final addressRepositoryProvider = Provider<AddressRepository>(
  (ref) => SqliteAddressRepository(ref.watch(databaseProvider)),
);

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => SqliteOrderRepository(ref.watch(databaseProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => LocalAuthRepository(ref.watch(databaseProvider)),
);

final paymentGatewayProvider = Provider<PaymentGateway>(
  (ref) => DemoPaymentGateway(),
);

final placeOrderProvider = Provider<PlaceOrder>(
  (ref) => PlaceOrder(
    orders: ref.watch(orderRepositoryProvider),
    payments: ref.watch(paymentGatewayProvider),
    now: ref.watch(clockProvider),
    newOrderId: _randomOrderId,
  ),
);

final shoppingAssistantProvider = Provider<ShoppingAssistant>(
  (ref) => OnDeviceAssistant(
    catalog: ref.watch(catalogRepositoryProvider),
    orders: ref.watch(orderRepositoryProvider),
    now: ref.watch(clockProvider),
  ),
);

/// Restores the demo data. Overridable so widget tests need no database.
final resetDemoDataProvider = Provider<Future<void> Function()>(
  (ref) =>
      () => AppDatabase.reset(
        ref.read(databaseProvider),
        loadAsset: rootBundle.loadString,
      ),
);

/// Leaves out letters and digits that are easy to confuse when read aloud.
String _randomOrderId() {
  const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  final random = Random.secure();
  final code = [
    for (var i = 0; i < 7; i++) alphabet[random.nextInt(alphabet.length)],
  ].join();
  return 'CW-$code';
}
