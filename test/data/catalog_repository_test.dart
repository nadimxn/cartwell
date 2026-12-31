import 'dart:io';

import 'package:cartwell/core/error/app_exception.dart';
import 'package:cartwell/features/catalog/data/sqlite_catalog_repository.dart';
import 'package:cartwell/features/catalog/domain/product.dart';
import 'package:cartwell/features/catalog/domain/product_query.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_database.dart';

void main() {
  late SqliteCatalogRepository catalog;
  var tick = 0;

  setUp(() async {
    final start = DateTime(2026, 5);
    catalog = SqliteCatalogRepository(
      await openTestDatabase(now: () => start),
      // Each call is a second later, so "most recent" is well defined.
      now: () => start.add(Duration(seconds: ++tick)),
    );
  });

  Future<List<String>> ids(ProductQuery query) async => [
    for (final p in await catalog.search(query)) p.id,
  ];

  test('every seeded product is complete and has artwork', () async {
    final all = await catalog.search(const ProductQuery());
    expect(all, hasLength(24));
    for (final p in all) {
      expect(File('assets/products/${p.art}.svg').existsSync(), isTrue);
      expect(p.variants, isNotEmpty, reason: p.id);
      expect(p.reviewCount, greaterThan(0), reason: p.id);
      expect(p.rating, inInclusiveRange(1, 5), reason: p.id);
    }
    for (final category in ProductCategory.values) {
      expect(await ids(ProductQuery(category: category)), hasLength(4));
      expect(File('assets/products/${category.art}.svg').existsSync(), isTrue);
    }
  });

  test('search matches all words in any order, including colours', () async {
    expect(await ids(const ProductQuery(text: 'mug dune')), ['mug']);
    expect(await ids(const ProductQuery(text: 'signal pen')), contains('pen'));
    expect(await ids(const ProductQuery(text: 'zebra')), isEmpty);
  });

  test('search treats wildcards as plain text', () async {
    expect(await ids(const ProductQuery(text: '%')), isEmpty);
    expect(await ids(const ProductQuery(text: '_')), isEmpty);
    expect(await ids(const ProductQuery(text: "' OR 1=1 --")), isEmpty);
  });

  test('filters combine', () async {
    final found = await catalog.search(
      const ProductQuery(
        minPriceSen: 10000,
        maxPriceSen: 40000,
        onSaleOnly: true,
        inStockOnly: true,
        minRating: 4,
      ),
    );
    expect(found, isNotEmpty);
    for (final p in found) {
      expect(p.priceSen, inInclusiveRange(10000, 40000));
      expect(p.onSale && p.inStock && p.rating >= 4, isTrue, reason: p.id);
    }
  });

  test('sorting', () async {
    final cheap = await catalog.search(
      const ProductQuery(sort: ProductSort.priceLow),
    );
    final prices = [for (final p in cheap) p.priceSen];
    expect(prices, [...prices]..sort());
    expect(
      (await ids(const ProductQuery(sort: ProductSort.newest, limit: 1))),
      ['radio'],
    );
  });

  test('a review updates the rating, and a second one replaces it', () async {
    final before = await catalog.byId('skillet');
    Future<void> review(int rating) => catalog.saveReview(
      productId: 'skillet',
      ownerId: 'guest',
      author: 'Guest',
      rating: rating,
      body: 'Works well for tests',
    );
    await review(1);
    await review(3);
    final after = await catalog.byId('skillet');
    expect(after.reviewCount, before.reviewCount + 1);
    expect(after.rating, closeTo((before.rating * 2 + 3) / 3, 0.001));
    final reviews = await catalog.reviews('skillet', ownerId: 'guest');
    expect(reviews.where((r) => r.isMine).single.rating, 3);
  });

  test('history keeps the latest first without duplicates', () async {
    for (final id in ['mug', 'pen', 'mug']) {
      await catalog.recordView(id, ownerId: 'guest');
    }
    final viewed = await catalog.recentlyViewed('guest');
    expect(viewed.map((p) => p.id), ['mug', 'pen']);
    expect(await catalog.recentlyViewed('other'), isEmpty);

    for (final text in ['lamp', 'x', 'Mug', 'LAMP']) {
      await catalog.recordSearch(text, ownerId: 'guest');
    }
    expect(await catalog.recentSearches('guest'), ['LAMP', 'Mug']);
    await catalog.clearRecentSearches('guest');
    expect(await catalog.recentSearches('guest'), isEmpty);
  });

  test('an unknown product is a clear error', () {
    expect(catalog.byId('nope'), throwsA(isA<NotFoundException>()));
  });
}
