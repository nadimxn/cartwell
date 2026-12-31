import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/config/app_config.dart';
import '../../auth/presentation/session_controller.dart';
import '../../catalog/domain/product.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../domain/cart.dart';
import '../domain/order_totals.dart';
import '../domain/promo_code.dart';

final cartProvider = AsyncNotifierProvider<CartController, Cart>(
  CartController.new,
);

final cartCountProvider = Provider<int>(
  (ref) => ref.watch(cartProvider).value?.itemCount ?? 0,
);

class CartController extends AsyncNotifier<Cart> {
  @override
  Future<Cart> build() {
    ref.watch(catalogRevisionProvider);
    return ref.watch(cartRepositoryProvider).load(ref.watch(ownerIdProvider));
  }

  Future<void> add(Product product, ProductVariant variant, int quantity) =>
      _change(
        (ownerId) => ref
            .read(cartRepositoryProvider)
            .add(
              ownerId: ownerId,
              productId: product.id,
              variant: variant.name,
              quantity: quantity,
            ),
      );

  Future<void> setQuantity(CartLine line, int quantity) => _change(
    (ownerId) => ref
        .read(cartRepositoryProvider)
        .setQuantity(
          ownerId: ownerId,
          productId: line.product.id,
          variant: line.variant.name,
          quantity: quantity,
        ),
  );

  Future<void> remove(CartLine line) => setQuantity(line, 0);

  Future<void> _change(Future<void> Function(String ownerId) action) async {
    final ownerId = ref.read(ownerIdProvider);
    await action(ownerId);
    state = AsyncData(await ref.read(cartRepositoryProvider).load(ownerId));
  }
}

/// The promo code on the current cart. It stays when a guest signs in, because
/// their cart comes along, and is cleared when they sign out.
final promoProvider = NotifierProvider<PromoController, PromoCode?>(
  PromoController.new,
);

class PromoController extends Notifier<PromoCode?> {
  @override
  PromoCode? build() {
    ref.listen(ownerIdProvider, (_, ownerId) {
      if (ownerId == AppConfig.guestOwnerId) state = null;
    });
    return null;
  }

  /// Throws a `PromoException` when the code cannot be used.
  void apply(String code) {
    final subtotal = ref.read(cartProvider).value?.subtotalSen ?? 0;
    state = PromoCodes.redeem(code, subtotalSen: subtotal);
  }

  void clear() => state = null;
}

/// Totals for the cart screen, assuming standard delivery.
final cartTotalsProvider = Provider<OrderTotals>(
  (ref) => OrderTotals.of(
    subtotalSen: ref.watch(cartProvider).value?.subtotalSen ?? 0,
    promo: ref.watch(promoProvider),
  ),
);
