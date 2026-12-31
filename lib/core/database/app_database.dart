import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../features/auth/data/password_hasher.dart';
import '../../features/cart/domain/order_totals.dart';
import '../../features/orders/domain/delivery_method.dart';

/// Loads a text asset. Tests pass their own implementation.
typedef AssetLoader = Future<String> Function(String path);

/// Creates the schema and fills it with demonstration data.
class AppDatabase {
  const AppDatabase._();

  static const _schemaVersion = 1;

  static const _tables = [
    'reviews', 'cart_items', 'wishlist', 'recently_viewed', //
    'recent_searches', 'order_items', 'orders', 'addresses', 'users',
    'products',
  ];

  static Future<Database> open({
    required DatabaseFactory factory,
    required String path,
    required AssetLoader loadAsset,
    DateTime Function() now = DateTime.now,
  }) => factory.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: _schemaVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await _createSchema(db);
        await _seed(db, await _SeedData.load(loadAsset), now());
      },
    ),
  );

  /// Deletes everything, including accounts, and restores the demo data.
  static Future<void> reset(
    Database db, {
    required AssetLoader loadAsset,
    DateTime Function() now = DateTime.now,
  }) async {
    final data = await _SeedData.load(loadAsset);
    await db.transaction((txn) async {
      for (final table in _tables) {
        await txn.delete(table);
      }
      await _seed(txn, data, now());
    });
  }

  static Future<void> _createSchema(Database db) async {
    final batch = db.batch()
      ..execute('''
        CREATE TABLE products(
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          category TEXT NOT NULL,
          tagline TEXT NOT NULL,
          description TEXT NOT NULL,
          price_sen INTEGER NOT NULL CHECK(price_sen > 0),
          compare_at_sen INTEGER,
          stock INTEGER NOT NULL CHECK(stock >= 0),
          art TEXT NOT NULL,
          variants TEXT NOT NULL,
          specs TEXT NOT NULL,
          featured INTEGER NOT NULL,
          added_at INTEGER NOT NULL
        )''')
      ..execute('''
        CREATE TABLE reviews(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          product_id TEXT NOT NULL REFERENCES products(id),
          owner_id TEXT,
          author TEXT NOT NULL,
          rating INTEGER NOT NULL CHECK(rating BETWEEN 1 AND 5),
          body TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          UNIQUE(product_id, owner_id)
        )''')
      ..execute('''
        CREATE TABLE cart_items(
          owner_id TEXT NOT NULL,
          product_id TEXT NOT NULL REFERENCES products(id),
          variant TEXT NOT NULL,
          quantity INTEGER NOT NULL CHECK(quantity > 0),
          added_at INTEGER NOT NULL,
          PRIMARY KEY(owner_id, product_id, variant)
        )''')
      ..execute('''
        CREATE TABLE wishlist(
          owner_id TEXT NOT NULL,
          product_id TEXT NOT NULL REFERENCES products(id),
          added_at INTEGER NOT NULL,
          PRIMARY KEY(owner_id, product_id)
        )''')
      ..execute('''
        CREATE TABLE recently_viewed(
          owner_id TEXT NOT NULL,
          product_id TEXT NOT NULL REFERENCES products(id),
          viewed_at INTEGER NOT NULL,
          PRIMARY KEY(owner_id, product_id)
        )''')
      ..execute('''
        CREATE TABLE recent_searches(
          owner_id TEXT NOT NULL,
          query TEXT NOT NULL COLLATE NOCASE,
          searched_at INTEGER NOT NULL,
          PRIMARY KEY(owner_id, query)
        )''')
      ..execute('''
        CREATE TABLE users(
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          email TEXT NOT NULL UNIQUE COLLATE NOCASE,
          salt TEXT NOT NULL,
          password_hash TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )''')
      ..execute('''
        CREATE TABLE addresses(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          owner_id TEXT NOT NULL,
          label TEXT NOT NULL,
          recipient TEXT NOT NULL,
          phone TEXT NOT NULL,
          line1 TEXT NOT NULL,
          line2 TEXT NOT NULL,
          city TEXT NOT NULL,
          state TEXT NOT NULL,
          postcode TEXT NOT NULL,
          is_default INTEGER NOT NULL
        )''')
      ..execute('''
        CREATE TABLE orders(
          id TEXT PRIMARY KEY,
          owner_id TEXT NOT NULL,
          placed_at INTEGER NOT NULL,
          cancelled_at INTEGER,
          delivery TEXT NOT NULL,
          subtotal_sen INTEGER NOT NULL,
          discount_sen INTEGER NOT NULL,
          shipping_sen INTEGER NOT NULL,
          payment_label TEXT NOT NULL,
          promo_code TEXT,
          address TEXT NOT NULL
        )''')
      ..execute('''
        CREATE TABLE order_items(
          order_id TEXT NOT NULL REFERENCES orders(id),
          position INTEGER NOT NULL,
          product_id TEXT NOT NULL,
          name TEXT NOT NULL,
          art TEXT NOT NULL,
          variant TEXT NOT NULL,
          unit_price_sen INTEGER NOT NULL,
          quantity INTEGER NOT NULL,
          PRIMARY KEY(order_id, position)
        )''')
      ..execute('CREATE INDEX idx_products_category ON products(category)')
      ..execute('CREATE INDEX idx_orders_owner ON orders(owner_id, placed_at)')
      ..execute('CREATE INDEX idx_addresses_owner ON addresses(owner_id)');
    await batch.commit(noResult: true);
  }

  static Future<void> _seed(
    DatabaseExecutor db,
    _SeedData data,
    DateTime now,
  ) async {
    int daysAgo(Object? days) =>
        now.subtract(Duration(days: days! as int)).millisecondsSinceEpoch;

    final products = <String, Map<String, Object?>>{};
    final batch = db.batch();
    for (final p in data.products) {
      products[p['id']! as String] = p;
      batch.insert('products', {
        'id': p['id'],
        'name': p['name'],
        'category': p['category'],
        'tagline': p['tagline'],
        'description': p['description'],
        'price_sen': p['priceSen'],
        'compare_at_sen': p['compareAtSen'],
        'stock': p['stock'],
        'art': p['art'],
        'variants': jsonEncode(p['variants']),
        'specs': jsonEncode(p['specs']),
        'featured': p['featured'] == true ? 1 : 0,
        'added_at': daysAgo(p['addedDaysAgo']),
      });
      for (final r in _maps(p['reviews'])) {
        batch.insert('reviews', {
          'product_id': p['id'],
          'author': r['author'],
          'rating': r['rating'],
          'body': r['body'],
          'created_at': daysAgo(r['daysAgo']),
        });
      }
    }

    const userId = 'demo-user';
    final account = data.account;
    batch.insert('users', {
      'id': userId,
      'name': account['name'],
      'email': account['email'],
      'salt': data.password.salt,
      'password_hash': data.password.hash,
      'created_at': daysAgo(120),
    });
    final addresses = _maps(account['addresses']);
    for (final a in addresses) {
      batch.insert('addresses', {
        'owner_id': userId,
        for (final key in const [
          'label', 'recipient', 'phone', 'line1', 'line2', //
          'city', 'state', 'postcode',
        ])
          key: a[key],
        'is_default': a['isDefault'] == true ? 1 : 0,
      });
    }
    final wishlist = (account['wishlist']! as List).cast<String>();
    for (final (i, id) in wishlist.indexed) {
      batch.insert('wishlist', {
        'owner_id': userId,
        'product_id': id,
        'added_at': daysAgo(i + 1),
      });
    }
    for (final (i, o) in _maps(account['orders']).indexed) {
      final id = 'CW-DEMO${i + 1}';
      final items = _maps(o['items']);
      final delivery = DeliveryMethod.values.byName(o['delivery']! as String);
      final totals = OrderTotals.of(
        subtotalSen: items.fold(
          0,
          (sum, item) =>
              sum +
              (products[item['productId']]!['priceSen']! as int) *
                  (item['quantity']! as int),
        ),
        delivery: delivery,
      );
      final placedAt = daysAgo(o['daysAgo']);
      batch.insert('orders', {
        'id': id,
        'owner_id': userId,
        'placed_at': placedAt,
        'cancelled_at': o['cancelled'] == true ? placedAt + 30000 : null,
        'delivery': delivery.name,
        'subtotal_sen': totals.subtotalSen,
        'discount_sen': totals.discountSen,
        'shipping_sen': totals.shippingSen,
        'payment_label': 'Visa ending 4242',
        'address': jsonEncode(addresses.first),
      });
      for (final (position, item) in items.indexed) {
        final product = products[item['productId']]!;
        final variant = _maps(product['variants'])
            .firstWhere((v) => v['name'] == item['variant']);
        batch.insert('order_items', {
          'order_id': id,
          'position': position,
          'product_id': product['id'],
          'name': product['name'],
          'art': product['art'],
          'variant': jsonEncode(variant),
          'unit_price_sen': product['priceSen'],
          'quantity': item['quantity'],
        });
      }
    }
    await batch.commit(noResult: true);
  }
}

List<Map<String, Object?>> _maps(Object? list) =>
    (list! as List).cast<Map<String, Object?>>();

class _SeedData {
  const _SeedData(this.products, this.account, this.password);

  final List<Map<String, Object?>> products;
  final Map<String, Object?> account;
  final HashedPassword password;

  static Future<_SeedData> load(AssetLoader loadAsset) async {
    final catalog = jsonDecode(
      await loadAsset('assets/data/catalog.json'),
    ) as Map<String, Object?>;
    final account = jsonDecode(
      await loadAsset('assets/data/demo_account.json'),
    ) as Map<String, Object?>;
    return _SeedData(
      _maps(catalog['products']),
      account,
      await PasswordHasher.hash(account['password']! as String),
    );
  }
}
