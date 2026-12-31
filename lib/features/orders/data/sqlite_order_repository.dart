import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/error/app_exception.dart';
import '../../addresses/domain/address.dart';
import '../../cart/domain/order_totals.dart';
import '../../catalog/domain/product.dart';
import '../domain/delivery_method.dart';
import '../domain/order.dart';
import '../domain/order_repository.dart';

class SqliteOrderRepository implements OrderRepository {
  const SqliteOrderRepository(this._db);

  final Database _db;

  @override
  Future<List<Order>> all(String ownerId) =>
      _load(_db, 'owner_id = ?', [ownerId]);

  @override
  Future<Order> byId(String ownerId, String orderId) =>
      _one(_db, ownerId, orderId);

  Future<Order> _one(
    DatabaseExecutor db,
    String ownerId,
    String orderId,
  ) async {
    final orders = await _load(db, 'owner_id = ? AND id = ?', [
      ownerId,
      orderId,
    ]);
    if (orders.isEmpty) {
      throw const NotFoundException('We could not find this order.');
    }
    return orders.first;
  }

  Future<List<Order>> _load(
    DatabaseExecutor db,
    String where,
    List<Object?> args,
  ) async {
    final rows = await db.query(
      'orders',
      where: where,
      whereArgs: args,
      orderBy: 'placed_at DESC',
    );
    if (rows.isEmpty) return const [];
    final marks = List.filled(rows.length, '?').join(',');
    final itemRows = await db.query(
      'order_items',
      where: 'order_id IN ($marks)',
      whereArgs: [for (final row in rows) row['id']],
      orderBy: 'order_id, position',
    );
    final items = <String, List<OrderItem>>{};
    for (final row in itemRows) {
      items
          .putIfAbsent(row['order_id']! as String, () => [])
          .add(
            OrderItem(
              productId: row['product_id']! as String,
              name: row['name']! as String,
              art: row['art']! as String,
              variant: ProductVariant.fromJson(
                jsonDecode(row['variant']! as String) as Map<String, Object?>,
              ),
              unitPriceSen: row['unit_price_sen']! as int,
              quantity: row['quantity']! as int,
            ),
          );
    }
    return [
      for (final row in rows)
        Order(
          id: row['id']! as String,
          placedAt: DateTime.fromMillisecondsSinceEpoch(
            row['placed_at']! as int,
          ),
          cancelledAt: switch (row['cancelled_at']) {
            final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
            _ => null,
          },
          delivery: DeliveryMethod.values.byName(row['delivery']! as String),
          totals: OrderTotals(
            subtotalSen: row['subtotal_sen']! as int,
            discountSen: row['discount_sen']! as int,
            shippingSen: row['shipping_sen']! as int,
          ),
          paymentLabel: row['payment_label']! as String,
          promoCode: row['promo_code'] as String?,
          address: Address.fromJson(
            jsonDecode(row['address']! as String) as Map<String, Object?>,
          ),
          items: items[row['id']] ?? const [],
        ),
    ];
  }

  @override
  Future<void> place(String ownerId, Order order) => _db.transaction((
    txn,
  ) async {
    for (final item in order.items) {
      final changed = await txn.rawUpdate(
        'UPDATE products SET stock = stock - ? WHERE id = ? AND stock >= ?',
        [item.quantity, item.productId, item.quantity],
      );
      if (changed == 0) {
        // Throwing rolls back every change in this transaction.
        throw OutOfStockException(
          '${item.name} just sold out. You have not been charged.',
        );
      }
    }
    await txn.insert('orders', {
      'id': order.id,
      'owner_id': ownerId,
      'placed_at': order.placedAt.millisecondsSinceEpoch,
      'delivery': order.delivery.name,
      'subtotal_sen': order.totals.subtotalSen,
      'discount_sen': order.totals.discountSen,
      'shipping_sen': order.totals.shippingSen,
      'payment_label': order.paymentLabel,
      'promo_code': order.promoCode,
      'address': jsonEncode(order.address.toJson()),
    });
    for (final (position, item) in order.items.indexed) {
      await txn.insert('order_items', {
        'order_id': order.id,
        'position': position,
        'product_id': item.productId,
        'name': item.name,
        'art': item.art,
        'variant': jsonEncode(item.variant.toJson()),
        'unit_price_sen': item.unitPriceSen,
        'quantity': item.quantity,
      });
    }
    await txn.delete('cart_items', where: 'owner_id = ?', whereArgs: [ownerId]);
  });

  @override
  Future<void> cancel(String ownerId, String orderId, DateTime now) =>
      _db.transaction((txn) async {
        final order = await _one(txn, ownerId, orderId);
        if (!order.canCancelAt(now)) {
          throw const OrderException(
            'This order has already shipped, so it cannot be cancelled.',
          );
        }
        await txn.update(
          'orders',
          {'cancelled_at': now.millisecondsSinceEpoch},
          where: 'id = ?',
          whereArgs: [orderId],
        );
        for (final item in order.items) {
          await txn.rawUpdate(
            'UPDATE products SET stock = stock + ? WHERE id = ?',
            [item.quantity, item.productId],
          );
        }
      });
}
