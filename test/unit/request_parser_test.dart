import 'package:cartwell/features/assistant/domain/product_matcher.dart';
import 'package:cartwell/features/assistant/domain/request_parser.dart';
import 'package:cartwell/features/assistant/domain/shopper_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ShopperRequest parse(String text) => RequestParser.parse(text).request;

  group('budgets', () {
    for (final (text, min, max) in <(String, int?, int?)>[
      ('mug under RM 50', null, 5000),
      ('mug under 50 ringgit', null, 5000),
      ('mug up to rm49.90', null, 4990),
      ('mug, no more than 50', null, 5000),
      ('mug for RM50', null, 5000),
      ('chair below 1,500', null, 150000),
      ('lamp over 200', 20000, null),
      ('lamp at least RM 200', 20000, null),
      ('lamp between 100 and 200', 10000, 20000),
      ('lamp from rm200 to rm100', 10000, 20000),
      ('lamp RM 100-200', 10000, 20000),
      ('lamp over 100 but under 200', 10000, 20000),
      ('lamp around 200', 15000, 25000),
    ]) {
      test('"$text"', () {
        final request = parse(text);
        expect((request.minSen, request.maxSen), (min, max));
      });
    }

    test('sizes and durations are not prices', () {
      for (final text in [
        'bottle over 500 ml',
        'bottle over 500ml',
        'at least 20 hours of battery',
        'bag for a 15 inch laptop',
        'under 2.5 kg',
        'over 4 stars',
      ]) {
        final request = parse(text);
        expect((request.minSen, request.maxSen), (null, null), reason: text);
      }
    });
  });

  test('colours, longest name first', () {
    expect(parse('a light blue bottle').colour, 'light blue');
    expect(parse('a light blue bottle').keywords, ['bottle']);
    expect(parse('harbour blue mug').keywords, ['mug']);
    // "Red" inside another word is not a colour.
    expect(parse('reduced radio').colour, isNull);
  });

  test('ratings, sales and order', () {
    expect(parse('4 stars and up').minRating, 4);
    expect(parse('highly rated lamps').minRating, 4);
    expect(parse('lamps on sale').onSale, isTrue);
    expect(parse('cheapest lamp').order, RequestOrder.cheapest);
    expect(parse('not too expensive').order, RequestOrder.cheapest);
    expect(parse('most expensive lamp').order, RequestOrder.dearest);
    expect(parse('best rated lamp').order, RequestOrder.topRated);
    expect(RequestParser.parse('anything cheaper?').wantsCheaper, isTrue);
  });

  test('exclusions', () {
    final request = parse('headphones but not the earbuds');
    expect(request.keywords, ['headphones']);
    expect(request.excluded, {'earbuds'});
  });

  test('order questions, but not questions about products', () {
    bool asks(String text) => RequestParser.parse(text).asksAboutOrder;
    expect(asks('Where is my order?'), isTrue);
    expect(asks('track my parcel'), isTrue);
    expect(asks('my latest order'), isTrue);
    expect(asks('a lamp for where I read'), isFalse);
  });

  test('filler words leave nothing to search for', () {
    expect(parse('hi, can you show me something please').isEmpty, isTrue);
  });

  test('edit distance', () {
    expect(editDistance('lamp', 'lamp'), 0);
    expect(editDistance('hedphone', 'headphone'), 1);
    expect(editDistance('', 'pen'), 3);
  });
}
