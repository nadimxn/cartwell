import 'package:sqflite/sqflite.dart';

import '../../../core/config/app_config.dart';
import '../../../core/error/app_exception.dart';
import '../../catalog/data/sqlite_catalog_repository.dart';
import '../domain/cart.dart';
import '../domain/cart_repository.dart';

class SqliteCartRepository implements CartRepository {
  const SqliteCartRepository(this._db, {this.now = DateTime.now});

  final Database _db;
  final DateTime Function() now;

  static const _lineKey = 'owner_id = ? AND product_id = ? AND variant = ?';

  @override
  Future<Cart> load(String ownerId) async {
    final rows = await _db.rawQuery(
      'SELECT q.*, c.variant AS cart_variant, c.quantity AS cart_quantity '
      'FROM cart_items c JOIN ($productSelect) q ON q.id = c.product_id '
      'WHERE c.owner_id = ? ORDER BY c.added_at, c.product_id, c.variant',
      [ownerId],
    );
    return Cart([
      for (final row in rows)
        if (productFromRow(row) case final product)
          CartLine(
            product: product,
            variant: product.variantNamed(row['cart_variant']! as String),
            quantity: row['cart_quantity']! as int,
          ),
    ]);
  }

  @override
  Future<void> add({
    required String ownerId,
    required String productId,
    required String variant,
    required int quantity,
  }) => _db.transaction((txn) async {
    final rows = await txn.query(
      'cart_items',
      columns: ['quantity'],
      where: _lineKey,
      whereArgs: [ownerId, productId, variant],
    );
    final current = rows.isEmpty ? 0 : rows.first['quantity']! as int;
    await _write(txn, ownerId, productId, variant, current + quantity);
  });

  @override
  Future<void> setQuantity({
    required String ownerId,
    required String productId,
    required String variant,
    required int quantity,
  }) => _db.transaction((txn) async {
    if (quantity <= 0) {
      await txn.delete(
        'cart_items',
        where: _lineKey,
        whereArgs: [ownerId, productId, variant],
      );
    } else {
      await _write(txn, ownerId, productId, variant, quantity);
    }
  });

  Future<void> _write(
    Transaction txn,
    String ownerId,
    String productId,
    String variant,
    int quantity,
  ) async {
    if (quantity > AppConfig.maxQuantityPerLine) {
      throw const OutOfStockException(
        'You can buy up to ${AppConfig.maxQuantityPerLine} of one item.',
      );
    }
    final products = await txn.query(
      'products',
      columns: ['name', 'stock'],
      where: 'id = ?',
      whereArgs: [productId],
    );
    if (products.isEmpty) {
      throw const NotFoundException('This product is no longer available.');
    }
    // Colours share one stock figure, so count the other lines too.
    final others = Sqflite.firstIntValue(
      await txn.rawQuery(
        'SELECT COALESCE(SUM(quantity), 0) FROM cart_items '
        'WHERE owner_id = ? AND product_id = ? AND variant <> ?',
        [ownerId, productId, variant],
      ),
    )!;
    final stock = products.first['stock']! as int;
    if (others + quantity > stock) {
      final name = products.first['name']! as String;
      throw OutOfStockException(
        stock == 0 ? '$name is sold out.' : 'Only $stock of $name in stock.',
      );
    }
    final updated = await txn.update(
      'cart_items',
      {'quantity': quantity},
      where: _lineKey,
      whereArgs: [ownerId, productId, variant],
    );
    if (updated == 0) {
      await txn.insert('cart_items', {
        'owner_id': ownerId,
        'product_id': productId,
        'variant': variant,
        'quantity': quantity,
        'added_at': now().millisecondsSinceEpoch,
      });
    }
  }

  @override
  Future<void> clear(String ownerId) =>
      _db.delete('cart_items', where: 'owner_id = ?', whereArgs: [ownerId]);
}
