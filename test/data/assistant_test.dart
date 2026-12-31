import 'package:cartwell/features/assistant/data/on_device_assistant.dart';
import 'package:cartwell/features/assistant/domain/shopping_assistant.dart';
import 'package:cartwell/features/catalog/data/sqlite_catalog_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import '../support/fixtures.dart';
import '../support/test_database.dart';

/// Runs against the real seed catalogue, because ranking depends on it.
void main() {
  late OnDeviceAssistant assistant;
  late FakeOrders orders;
  final now = DateTime(2026, 5, 1, 12);

  setUp(() async {
    orders = FakeOrders();
    assistant = OnDeviceAssistant(
      catalog: SqliteCatalogRepository(await openTestDatabase(now: () => now)),
      orders: orders,
      now: () => now,
    );
  });

  Future<AssistantReply> ask(String message, [AssistantReply? previous]) =>
      assistant.reply(message, ownerId: 'guest', previous: previous);

  List<String> ids(AssistantReply reply) => [
    for (final match in reply.matches) match.product.id,
  ];

  test('every example in the app finds something', () async {
    for (final example in OnDeviceAssistant.examples) {
      final reply = await ask(example);
      expect(reply.matches, isNotEmpty, reason: example);
      expect(reply.text, isNot(contains('recognise')), reason: example);
    }
  });

  test('combines a product, a colour and a budget', () async {
    final reply = await ask('A blue mug under RM 50');
    expect(ids(reply), ['mug']);
    expect(reply.matches.single.variant.name, 'Harbour blue');
    expect(reply.text, contains('up to RM 50'));
  });

  test('understands needs, not only product names', () async {
    expect(ids(await ask('sofa')), ['armchair']);
    expect(ids(await ask('something for the rain')), ['umbrella']);
    expect(ids(await ask('light backpack')), ['backpack']);
    expect(ids(await ask('desk lamp')).first, 'tasklamp');
    expect(
      ids(await ask('something to listen to music')),
      containsAll(['speaker', 'radio', 'headphones']),
    );
  });

  test('copes with typing mistakes', () async {
    expect(ids(await ask('hedphones')), ['headphones']);
    expect(ids(await ask('umbrela')), ['umbrella']);
  });

  test('says which words it did not recognise', () async {
    final reply = await ask('waterproof umbrella');
    expect(ids(reply), ['umbrella']);
    expect(reply.text, contains('“waterproof”'));

    final nothing = await ask('zebra');
    expect(nothing.matches, isEmpty);
    expect(nothing.text, contains('“zebra”'));
  });

  test('leaves out what the shopper ruled out', () async {
    final all = ids(await ask('gifts'));
    expect(all, contains('candle'));
    expect(
      ids(await ask('gifts but not candles')),
      all.where((id) => id != 'candle'),
    );
  });

  test('follow-ups refine the answer before them', () async {
    final first = await ask('something for my desk');
    final cheaper = await ask('Something cheaper', first);
    final limit = first.matches.first.product.priceSen;
    expect(cheaper.matches, isNotEmpty);
    for (final match in cheaper.matches) {
      expect(match.product.priceSen, lessThan(limit));
    }
    final blue = await ask('in blue', cheaper);
    expect(ids(blue), ['organiser', 'notebook', 'pen']);
    expect(blue.request.keywords, ['desk']);

    // A new subject starts again.
    final mug = await ask('what about a mug', blue);
    expect(ids(mug), ['mug']);
    expect(mug.request.colour, isNull);
  });

  test('offers the closest products when nothing fits', () async {
    final reply = await ask('a white vase');
    expect(ids(reply), ['vase']);
    expect(reply.text, contains('not in that colour'));
  });

  test('sold-out products come last', () async {
    final found = (await ask('cheap music')).matches;
    expect(found.last.product.id, 'earbuds');
    expect(found.last.product.inStock, isFalse);
  });

  test('asks for more when a message says nothing', () async {
    for (final message in ['hello', 'can you help me please', '??']) {
      final reply = await ask(message);
      expect(reply.matches, isEmpty, reason: message);
      expect(reply.suggestions, OnDeviceAssistant.examples, reason: message);
    }
  });

  test('reports the latest order', () async {
    expect((await ask('where is my order?')).text, contains('no orders'));
    orders.orders.add(
      order(placedAt: now.subtract(const Duration(minutes: 4))),
    );
    final reply = await ask('Where is my parcel');
    expect(reply.orderId, 'CW-TEST');
    expect(reply.text, contains('Shipped'));
  });
}
