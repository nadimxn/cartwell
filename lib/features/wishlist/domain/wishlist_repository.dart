abstract interface class WishlistRepository {
  /// Product ids, most recently saved first.
  Future<List<String>> ids(String ownerId);
  Future<void> add(String ownerId, String productId);
  Future<void> remove(String ownerId, String productId);
}
