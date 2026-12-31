import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../auth/presentation/session_controller.dart';
import '../domain/product.dart';
import '../domain/product_query.dart';
import '../domain/review.dart';

/// Increases whenever stock or ratings change, so product data reloads.
final catalogRevisionProvider = NotifierProvider<CatalogRevision, int>(
  CatalogRevision.new,
);

class CatalogRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final productsProvider = FutureProvider.autoDispose
    .family<List<Product>, ProductQuery>((ref, query) {
      ref.watch(catalogRevisionProvider);
      return ref.watch(catalogRepositoryProvider).search(query);
    });

final productProvider = FutureProvider.autoDispose.family<Product, String>((
  ref,
  id,
) {
  ref.watch(catalogRevisionProvider);
  return ref.watch(catalogRepositoryProvider).byId(id);
});

final reviewsProvider = FutureProvider.autoDispose.family<List<Review>, String>(
  (ref, productId) {
    ref.watch(catalogRevisionProvider);
    return ref
        .watch(catalogRepositoryProvider)
        .reviews(productId, ownerId: ref.watch(ownerIdProvider));
  },
);

final recentlyViewedProvider = FutureProvider.autoDispose<List<Product>>((ref) {
  ref.watch(catalogRevisionProvider);
  return ref
      .watch(catalogRepositoryProvider)
      .recentlyViewed(ref.watch(ownerIdProvider));
});

final recentSearchesProvider = FutureProvider.autoDispose<List<String>>(
  (ref) => ref
      .watch(catalogRepositoryProvider)
      .recentSearches(ref.watch(ownerIdProvider)),
);

/// What the Browse tab currently shows. Home sets it to open a category.
final browseQueryProvider = NotifierProvider<BrowseController, ProductQuery>(
  BrowseController.new,
);

class BrowseController extends Notifier<ProductQuery> {
  @override
  ProductQuery build() => const ProductQuery();

  // A verb reads better than a setter at the call sites.
  // ignore: use_setters_to_change_properties
  void show(ProductQuery query) => state = query;
}
