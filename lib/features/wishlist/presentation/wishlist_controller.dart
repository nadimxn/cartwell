import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../auth/presentation/session_controller.dart';
import '../../catalog/domain/product.dart';
import '../../catalog/presentation/catalog_providers.dart';

/// Ids of saved products, most recent first.
final wishlistProvider =
    AsyncNotifierProvider<WishlistController, List<String>>(
      WishlistController.new,
    );

final isWishlistedProvider = Provider.autoDispose.family<bool, String>(
  (ref, id) => ref.watch(wishlistProvider).value?.contains(id) ?? false,
);

final wishlistProductsProvider = FutureProvider.autoDispose<List<Product>>((
  ref,
) async {
  ref.watch(catalogRevisionProvider);
  final repository = ref.watch(catalogRepositoryProvider);
  final ids = await ref.watch(wishlistProvider.future);
  return repository.byIds(ids);
});

class WishlistController extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() =>
      ref.watch(wishlistRepositoryProvider).ids(ref.watch(ownerIdProvider));

  /// Returns true when the product is saved after the call.
  Future<bool> toggle(String productId) async {
    final repository = ref.read(wishlistRepositoryProvider);
    final ownerId = ref.read(ownerIdProvider);
    final saved = (await future).contains(productId);
    saved
        ? await repository.remove(ownerId, productId)
        : await repository.add(ownerId, productId);
    state = AsyncData(await repository.ids(ownerId));
    return !saved;
  }
}
