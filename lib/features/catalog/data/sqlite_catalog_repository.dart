import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/error/app_exception.dart';
import '../domain/catalog_repository.dart';
import '../domain/product.dart';
import '../domain/product_query.dart';
import '../domain/review.dart';

/// Joins every product with the average and count of its reviews.
const productSelect = '''
  SELECT p.*, COALESCE(r.rating, 0.0) AS rating,
         COALESCE(r.review_count, 0) AS review_count
  FROM products p
  LEFT JOIN (
    SELECT product_id, AVG(rating) AS rating, COUNT(*) AS review_count
    FROM reviews GROUP BY product_id
  ) r ON r.product_id = p.id''';

Product productFromRow(Map<String, Object?> row) => Product(
  id: row['id']! as String,
  name: row['name']! as String,
  category: ProductCategory.values.byName(row['category']! as String),
  tagline: row['tagline']! as String,
  description: row['description']! as String,
  priceSen: row['price_sen']! as int,
  compareAtSen: row['compare_at_sen'] as int?,
  stock: row['stock']! as int,
  art: row['art']! as String,
  variants: [
    for (final v in jsonDecode(row['variants']! as String) as List)
      ProductVariant.fromJson(v as Map<String, Object?>),
  ],
  specs: (jsonDecode(row['specs']! as String) as Map).cast<String, String>(),
  featured: row['featured'] == 1,
  addedAt: DateTime.fromMillisecondsSinceEpoch(row['added_at']! as int),
  rating: (row['rating']! as num).toDouble(),
  reviewCount: row['review_count']! as int,
);

class SqliteCatalogRepository implements CatalogRepository {
  const SqliteCatalogRepository(this._db, {this.now = DateTime.now});

  final Database _db;
  final DateTime Function() now;

  @override
  Future<List<Product>> search(ProductQuery query) async {
    final where = <String>[];
    final args = <Object?>[];

    // Every word must appear somewhere, so "blue mug" and "mug blue" match.
    final words = query.text.toLowerCase().split(RegExp(r'\s+'));
    for (final word in words.where((w) => w.isNotEmpty)) {
      final pattern =
          '%${word.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}')}%';
      where.add(
        r"(p.name LIKE ? ESCAPE '\' OR p.tagline LIKE ? ESCAPE '\' "
        r"OR p.category LIKE ? ESCAPE '\' OR p.variants LIKE ? ESCAPE '\' "
        r"OR p.description LIKE ? ESCAPE '\')",
      );
      args.addAll(List.filled(5, pattern));
    }
    if (query.category case final category?) {
      where.add('p.category = ?');
      args.add(category.name);
    }
    if (query.minPriceSen case final min?) {
      where.add('p.price_sen >= ?');
      args.add(min);
    }
    if (query.maxPriceSen case final max?) {
      where.add('p.price_sen <= ?');
      args.add(max);
    }
    if (query.minRating > 0) {
      where.add('r.rating >= ?');
      args.add(query.minRating);
    }
    if (query.inStockOnly) where.add('p.stock > 0');
    if (query.onSaleOnly) where.add('p.compare_at_sen > p.price_sen');
    if (query.featuredOnly) where.add('p.featured = 1');

    final orderBy = switch (query.sort) {
      ProductSort.recommended => 'p.stock = 0, p.featured DESC, p.name',
      ProductSort.newest => 'p.added_at DESC',
      ProductSort.priceLow => 'p.price_sen, p.name',
      ProductSort.priceHigh => 'p.price_sen DESC, p.name',
      ProductSort.rating => 'r.rating DESC, r.review_count DESC, p.name',
    };
    final rows = await _db.rawQuery(
      '$productSelect '
      '${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')} '}'
      'ORDER BY $orderBy'
      '${query.limit == null ? '' : ' LIMIT ${query.limit}'}',
      args,
    );
    return rows.map(productFromRow).toList();
  }

  @override
  Future<Product> byId(String id) async {
    final found = await byIds([id]);
    if (found.isEmpty) {
      throw const NotFoundException('This product is no longer available.');
    }
    return found.first;
  }

  @override
  Future<List<Product>> byIds(List<String> ids) async {
    if (ids.isEmpty) return const [];
    final marks = List.filled(ids.length, '?').join(',');
    final rows = await _db.rawQuery('$productSelect WHERE p.id IN ($marks)', [
      ...ids,
    ]);
    final byId = {
      for (final row in rows) row['id']! as String: productFromRow(row),
    };
    return [for (final id in ids) ?byId[id]];
  }

  @override
  Future<List<Review>> reviews(
    String productId, {
    required String ownerId,
  }) async {
    final rows = await _db.query(
      'reviews',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC',
    );
    return [
      for (final row in rows)
        Review(
          author: row['author']! as String,
          rating: row['rating']! as int,
          body: row['body']! as String,
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            row['created_at']! as int,
          ),
          isMine: row['owner_id'] == ownerId,
        ),
    ];
  }

  @override
  Future<void> saveReview({
    required String productId,
    required String ownerId,
    required String author,
    required int rating,
    required String body,
  }) => _db.insert('reviews', {
    'product_id': productId,
    'owner_id': ownerId,
    'author': author,
    'rating': rating,
    'body': body.trim(),
    'created_at': now().millisecondsSinceEpoch,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<void> recordView(String productId, {required String ownerId}) =>
      _db.insert('recently_viewed', {
        'owner_id': ownerId,
        'product_id': productId,
        'viewed_at': now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<List<Product>> recentlyViewed(String ownerId, {int limit = 10}) async {
    final rows = await _db.query(
      'recently_viewed',
      columns: ['product_id'],
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      orderBy: 'viewed_at DESC',
      limit: limit,
    );
    return byIds([for (final row in rows) row['product_id']! as String]);
  }

  @override
  Future<void> recordSearch(String text, {required String ownerId}) async {
    final query = text.trim();
    if (query.length < 2) return;
    await _db.insert('recent_searches', {
      'owner_id': ownerId,
      'query': query,
      'searched_at': now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<String>> recentSearches(String ownerId, {int limit = 6}) async {
    final rows = await _db.query(
      'recent_searches',
      columns: ['query'],
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      orderBy: 'searched_at DESC',
      limit: limit,
    );
    return [for (final row in rows) row['query']! as String];
  }

  @override
  Future<void> clearRecentSearches(String ownerId) => _db.delete(
    'recent_searches',
    where: 'owner_id = ?',
    whereArgs: [ownerId],
  );
}
