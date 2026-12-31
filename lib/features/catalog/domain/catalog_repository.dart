import 'product.dart';
import 'product_query.dart';
import 'review.dart';

/// Read access to products, plus the shopper's reviews and history.
abstract interface class CatalogRepository {
  Future<List<Product>> search(ProductQuery query);

  /// Throws a `NotFoundException` when the product does not exist.
  Future<Product> byId(String id);

  /// Products in the same order as [ids]; unknown ids are skipped.
  Future<List<Product>> byIds(List<String> ids);

  Future<List<Review>> reviews(String productId, {required String ownerId});

  /// Adds the owner's review, or replaces the one they already left.
  Future<void> saveReview({
    required String productId,
    required String ownerId,
    required String author,
    required int rating,
    required String body,
  });

  Future<void> recordView(String productId, {required String ownerId});
  Future<List<Product>> recentlyViewed(String ownerId, {int limit = 10});

  Future<void> recordSearch(String text, {required String ownerId});
  Future<List<String>> recentSearches(String ownerId, {int limit = 6});
  Future<void> clearRecentSearches(String ownerId);
}
