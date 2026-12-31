import 'package:sqflite/sqflite.dart';

import '../domain/wishlist_repository.dart';

class SqliteWishlistRepository implements WishlistRepository {
  const SqliteWishlistRepository(this._db, {this.now = DateTime.now});

  final Database _db;
  final DateTime Function() now;

  @override
  Future<List<String>> ids(String ownerId) async {
    final rows = await _db.query(
      'wishlist',
      columns: ['product_id'],
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      orderBy: 'added_at DESC, product_id',
    );
    return [for (final row in rows) row['product_id']! as String];
  }

  @override
  Future<void> add(String ownerId, String productId) => _db.insert('wishlist', {
    'owner_id': ownerId,
    'product_id': productId,
    'added_at': now().millisecondsSinceEpoch,
  }, conflictAlgorithm: ConflictAlgorithm.ignore);

  @override
  Future<void> remove(String ownerId, String productId) => _db.delete(
    'wishlist',
    where: 'owner_id = ? AND product_id = ?',
    whereArgs: [ownerId, productId],
  );
}
