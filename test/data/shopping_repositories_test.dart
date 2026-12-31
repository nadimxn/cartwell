import 'dart:io';

import 'package:cartwell/core/database/app_database.dart';
import 'package:cartwell/core/error/app_exception.dart';
import 'package:cartwell/features/addresses/data/sqlite_address_repository.dart';
import 'package:cartwell/features/addresses/domain/address.dart';
import 'package:cartwell/features/auth/data/local_auth_repository.dart';
import 'package:cartwell/features/auth/data/password_hasher.dart';
import 'package:cartwell/features/cart/data/sqlite_cart_repository.dart';
import 'package:cartwell/features/catalog/data/sqlite_catalog_repository.dart';
import 'package:cartwell/features/orders/data/sqlite_order_repository.dart';
import 'package:cartwell/features/orders/domain/order_tracking.dart';
import 'package:cartwell/features/wishlist/data/sqlite_wishlist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart' show Database;

import '../support/fixtures.dart';
import '../support/test_database.dart';

void main() {
  late Database db;
  late SqliteCartRepository cart;
  late SqliteOrderRepository orders;
  late SqliteCatalogRepository catalog;

  setUp(() async {
    db = await openTestDatabase();
    cart = SqliteCartRepository(db);
    orders = SqliteOrderRepository(db);
    catalog = SqliteCatalogRepository(db);
  });

  Future<void> add(
    String id,
    String variant,
    int quantity, {
    String owner = 'guest',
  }) => cart.add(
    ownerId: owner,
    productId: id,
    variant: variant,
    quantity: quantity,
  );

  Future<int> stockOf(String id) async => (await catalog.byId(id)).stock;

  Address named(String label, {int? id, bool isDefault = false}) =>
      Address.fromJson({
        ...homeAddress.toJson(),
        'id': id,
        'label': label,
        'isDefault': isDefault,
      });

  group('cart', () {
    test('adding the same colour merges, another colour does not', () async {
      await add('mug', 'Ochre', 1);
      await add('mug', 'Ochre', 2);
      await add('mug', 'Plum', 1);
      final loaded = await cart.load('guest');
      expect(loaded.lines.map((l) => (l.variant.name, l.quantity)), [
        ('Ochre', 3),
        ('Plum', 1),
      ]);
    });

    test('enforces stock across colours and the per-line limit', () async {
      // The armchair has 4 in stock.
      await add('armchair', 'Clay', 3);
      await expectLater(
        add('armchair', 'Pine', 2),
        throwsA(isA<OutOfStockException>()),
      );
      await expectLater(
        add('mug', 'Ochre', 11),
        throwsA(isA<OutOfStockException>()),
      );
      await expectLater(
        add('earbuds', 'Pine', 1),
        throwsA(
          isA<OutOfStockException>().having(
            (e) => e.message,
            'message',
            contains('sold out'),
          ),
        ),
      );
      expect((await cart.load('guest')).itemCount, 3);
    });

    test('quantity zero removes the line', () async {
      await add('mug', 'Ochre', 2);
      await cart.setQuantity(
        ownerId: 'guest',
        productId: 'mug',
        variant: 'Ochre',
        quantity: 0,
      );
      expect((await cart.load('guest')).isEmpty, isTrue);
    });
  });

  group('orders', () {
    test(
      'placing takes stock, empties the cart and can be read back',
      () async {
        await add('mug', 'Ochre', 2);
        final before = await stockOf('mug');
        await orders.place('guest', order(quantity: 2));
        expect(await stockOf('mug'), before - 2);
        expect((await cart.load('guest')).isEmpty, isTrue);

        final stored = await orders.byId('guest', 'CW-TEST');
        expect(stored.totals.totalSen, 8800);
        expect(stored.items.single.variant, navy);
        expect(stored.address.singleLine, homeAddress.singleLine);
      },
    );

    test('a sold-out item rolls the whole order back', () async {
      await add('mug', 'Ochre', 1);
      await expectLater(
        orders.place('guest', order(productId: 'armchair', quantity: 5)),
        throwsA(isA<OutOfStockException>()),
      );
      expect(await stockOf('armchair'), 4);
      expect(await orders.all('guest'), isEmpty);
      expect((await cart.load('guest')).itemCount, 1);
    });

    test('cancelling restocks once and is refused after shipping', () async {
      final placedAt = DateTime(2026, 5);
      final before = await stockOf('mug');
      await orders.place('guest', order(placedAt: placedAt));
      final soon = placedAt.add(const Duration(seconds: 30));
      await orders.cancel('guest', 'CW-TEST', soon);
      expect(await stockOf('mug'), before);
      await expectLater(
        orders.cancel('guest', 'CW-TEST', soon),
        throwsA(isA<OrderException>()),
      );
      expect(await stockOf('mug'), before);

      await orders.place('guest', order(id: 'CW-2', placedAt: placedAt));
      await expectLater(
        orders.cancel(
          'guest',
          'CW-2',
          placedAt.add(const Duration(minutes: 4)),
        ),
        throwsA(isA<OrderException>()),
      );
    });

    test('nobody can read an order that is not theirs', () async {
      await orders.place('guest', order());
      expect(
        orders.byId('demo-user', 'CW-TEST'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('the demo account comes with history', () async {
      final history = await orders.all('demo-user');
      expect(history, hasLength(3));
      expect(history.map((o) => o.statusAt(DateTime.now())), [
        OrderStatus.delivered,
        OrderStatus.delivered,
        OrderStatus.cancelled,
      ]);
    });
  });

  group('addresses', () {
    late SqliteAddressRepository addresses;
    setUp(() => addresses = SqliteAddressRepository(db));

    Future<List<(String, bool)>> all() async => [
      for (final a in await addresses.all('guest')) (a.label, a.isDefault),
    ];

    test('there is always exactly one default', () async {
      final first = await addresses.save('guest', named('A'));
      expect(await all(), [('A', true)]);
      final second = await addresses.save('guest', named('B', isDefault: true));
      expect(await all(), [('B', true), ('A', false)]);
      // Turning the flag off on the only default keeps it.
      await addresses.save('guest', named('B2', id: second));
      expect(await all(), [('B2', true), ('A', false)]);
      await addresses.delete('guest', second);
      expect(await all(), [('A', true)]);
      await addresses.delete('guest', first);
      expect(await all(), isEmpty);
    });
  });

  group('accounts', () {
    late LocalAuthRepository auth;
    setUp(() => auth = LocalAuthRepository(db));

    test(
      'register, sign in, and refuse duplicates and wrong passwords',
      () async {
        final user = await auth.register(
          name: ' New Shopper ',
          email: 'New@Example.com',
          password: 'test-pass-1',
        );
        expect(user.name, 'New Shopper');
        final again = await auth.signIn(
          email: 'new@example.com',
          password: 'test-pass-1',
        );
        expect(again.id, user.id);
        await expectLater(
          auth.signIn(email: 'new@example.com', password: 'test-pass-2'),
          throwsA(isA<AuthException>()),
        );
        await expectLater(
          auth.register(
            name: 'X',
            email: 'NEW@example.com',
            password: 'abcdefg1',
          ),
          throwsA(isA<AuthException>()),
        );
        final row = (await db.query(
          'users',
          where: "email LIKE 'new%'",
        )).single;
        expect(row.values.join(), isNot(contains('test-pass-1')));
      },
    );

    test('signing in moves guest data across and merges the cart', () async {
      final wishlist = SqliteWishlistRepository(db);
      await add('mug', 'Ochre', 6, owner: 'demo-user');
      await add('mug', 'Ochre', 7);
      await add('pen', 'Charcoal', 1);
      await wishlist.add('guest', 'pen');
      await wishlist.add(
        'guest',
        'radio',
      ); // Already saved in the demo account.
      await SqliteAddressRepository(db).save('guest', named('Guest'));

      await auth.claimGuestData('demo-user');

      final merged = await cart.load('demo-user');
      expect(
        {for (final l in merged.lines) l.product.id: l.quantity},
        {'mug': 10, 'pen': 1},
      );
      expect((await cart.load('guest')).isEmpty, isTrue);
      expect(
        await wishlist.ids('demo-user'),
        unorderedEquals(['radio', 'armchair', 'tasklamp', 'pen']),
      );
      final moved = await SqliteAddressRepository(db).all('demo-user');
      expect(moved, hasLength(3));
      expect(moved.where((a) => a.isDefault), hasLength(1));
    });
  });

  test('PBKDF2 matches the published SHA-256 test vector', () {
    // RFC 7914 style vector: password, salt, 1 and 2 iterations.
    String hex(List<int> bytes) =>
        bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    expect(
      hex(PasswordHasher.pbkdf2('password', 'salt'.codeUnits, 1)),
      '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
    );
    expect(
      hex(PasswordHasher.pbkdf2('password', 'salt'.codeUnits, 2)),
      'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
    );
  });

  test('reset restores the demo data', () async {
    await orders.place('guest', order());
    await add('pen', 'Charcoal', 1);
    await AppDatabase.reset(db, loadAsset: (path) => File(path).readAsString());
    expect(await stockOf('mug'), 62);
    expect(await orders.all('guest'), isEmpty);
    expect((await cart.load('guest')).isEmpty, isTrue);
    expect(await orders.all('demo-user'), hasLength(3));
  });
}
