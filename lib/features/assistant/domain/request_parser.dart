import 'shopper_request.dart';
import 'vocabulary.dart';

typedef ParsedMessage = ({
  ShopperRequest request,
  bool wantsCheaper,
  bool asksAboutOrder,
});

/// Splits text into lower-case words.
List<String> wordsOf(String text) => [
  for (final match in RegExp('[a-z0-9]+').allMatches(text.toLowerCase()))
    match[0]!,
];

/// Drops a plural ending, so that "mugs" and "mug" compare as equal.
String singular(String word) {
  if (word.length < 4 || !word.endsWith('s') || word.endsWith('ss')) {
    return word;
  }
  // "Earbuds" and "headphones" lose their ending on both sides, so they match.
  if (word.endsWith('ies')) return '${word.substring(0, word.length - 3)}y';
  return word.substring(0, word.length - 1);
}

/// Reads budgets, colours, ratings and wishes out of an everyday sentence.
///
/// Each step removes what it understood. The words that remain are matched
/// against the catalogue.
abstract final class RequestParser {
  // A number that is not a size, a weight or a duration.
  static const _amount =
      r'(?:rm|myr)?\s*(\d[\d,]*(?:\.\d{1,2})?)'
      r'(?!\d|[.,]\d|\s*-?\s*(?:%|"|(?:ml|l|litres?|liters?|cm|mm|m|inch|inches'
      r'|hours?|hrs?|days?|weeks?|kg|g|w|watts?|percent|stars?|cups?|pages?'
      r'|people|persons?)\b))'
      r'(?:\s*(?:rm|myr|ringgit)\b)?';

  static final _range = RegExp(
    '\\b(?:between|from)\\s+$_amount\\s*(?:and|to|-)\\s*$_amount'
    '|\\b(?:rm|myr)\\s*(\\d+)\\s*(?:to|-)\\s*(?:rm|myr)?\\s*(\\d+)',
  );
  static final _atMost = RegExp(
    r'(?:\b(?:under|below|less than|cheaper than|up to|at most|within'
    r'|(?:no|not) (?:more than|over|above)|max(?:imum)?(?: of)?'
    '|budget(?: of| is)?)|<=?)\\s*$_amount',
  );
  static final _atLeast = RegExp(
    r'(?:\b(?:over|above|more than|at least|starting (?:at|from)|from)|>=?)'
    '\\s*$_amount',
  );
  static final _roughly = RegExp(
    '\\b(?:around|about|roughly|approximately)\\s+$_amount',
  );
  static final _bare = RegExp(
    r'\b(?:rm|myr)\s*(\d[\d,]*(?:\.\d{1,2})?)'
    r'|\b(\d[\d,]*(?:\.\d{1,2})?)\s*(?:rm|myr|ringgit)\b',
  );

  static final _order = RegExp(
    r'\b(?:where|track|tracking|status|when)\b.*\b(?:orders?|parcel|package'
    r'|delivery)\b|\bmy (?:last |latest |recent )?(?:orders?|parcel|package)\b',
  );
  static final _cheaper = RegExp(
    r'\b(?:cheaper|less expensive|lower price[ds]?)\b',
  );
  static final _cheapest = RegExp(
    r'\b(?:cheap|cheapest|affordable|inexpensive|lowest price[ds]?'
    r'|not (?:too |very |so )?(?:expensive|pricey))\b',
  );
  static final _dearest = RegExp(
    r'\b(?:most expensive|expensive|priciest|premium|luxury|fancy)\b',
  );
  static final _topRated = RegExp(
    r'\b(?:(?:top|best|highest)[ -]?(?:rated|reviewed)|best|most popular'
    r'|popular)\b',
  );
  static final _wellRated = RegExp(
    r'\b(?:(?:highly|well)[ -]?(?:rated|reviewed)|good reviews?)\b',
  );
  static final _newest = RegExp(r'\b(?:newest|latest|new arrivals?|just in)\b');
  static final _stars = RegExp(
    r'\b(?:over |above |at least )?([1-5])\s*\+?\s*-?\s*stars?\b'
    r'(?:\s*(?:and|or)\s*(?:up|more|above|better))?',
  );
  static final _sale = RegExp(
    r'\b(?:on sale|on offer|sale|discounts?|discounted|marked down|deals?'
    r'|bargains?|reduced)\b',
  );
  static final _excluded = RegExp(
    r'\b(?:not|without|except|excluding|no)\s+(?:for\s+)?(?:an?\s+|the\s+'
    r'|any\s+)?([a-z]+)',
  );
  static final _colours = [
    for (final colour
        in Vocabulary.colours.keys.toList()
          ..sort((a, b) => b.length.compareTo(a.length)))
      (colour, RegExp('\\b$colour\\b')),
  ];

  static ParsedMessage parse(String message) {
    var text = message.toLowerCase().replaceAll('’', "'");
    final asksAboutOrder = _order.hasMatch(text);

    /// Removes the first match and returns it.
    Match? take(RegExp pattern) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        text = text.replaceRange(match.start, match.end, ' ');
      }
      return match;
    }

    final stars = take(_stars);
    int? min;
    int? max;
    if (take(_range) case final match?) {
      final prices = [_sen(match[1] ?? match[3]!), _sen(match[2] ?? match[4]!)]
        ..sort();
      [min, max] = prices;
    } else {
      if (take(_atMost) case final match?) max = _sen(match[1]!);
      if (take(_atLeast) case final match?) min = _sen(match[1]!);
      if (min == null && max == null) {
        if (take(_roughly) case final match?) {
          final middle = _sen(match[1]!);
          min = (middle * 0.75).round();
          max = (middle * 1.25).round();
        } else if (take(_bare) case final match?) {
          max = _sen(match[1] ?? match[2]!);
        }
      }
    }

    final wantsCheaper = take(_cheaper) != null;
    // "Not too expensive" has to be read before "expensive".
    final order = take(_cheapest) != null
        ? RequestOrder.cheapest
        : take(_dearest) != null
        ? RequestOrder.dearest
        : take(_topRated) != null
        ? RequestOrder.topRated
        : take(_newest) != null
        ? RequestOrder.newest
        : RequestOrder.closest;
    final wellRated = take(_wellRated) != null;
    final onSale = take(_sale) != null;

    final excluded = <String>{};
    for (var match = take(_excluded); match != null; match = take(_excluded)) {
      if (!_isIgnored(match[1]!)) excluded.add(match[1]!);
    }

    String? colour;
    for (final (name, pattern) in _colours) {
      if (take(pattern) != null) colour ??= name;
    }

    return (
      request: ShopperRequest(
        keywords: {
          for (final word in wordsOf(text))
            if (!_isIgnored(word)) word,
        }.toList(),
        excluded: excluded,
        colour: colour,
        minSen: min,
        maxSen: max,
        minRating: stars != null ? int.parse(stars[1]!) : (wellRated ? 4 : 0),
        onSale: onSale,
        order: order,
      ),
      wantsCheaper: wantsCheaper,
      asksAboutOrder: asksAboutOrder,
    );
  }

  static bool _isIgnored(String word) =>
      Vocabulary.ignored.contains(word) ||
      Vocabulary.ignored.contains(singular(word));

  static int _sen(String amount) =>
      (double.parse(amount.replaceAll(',', '')) * 100).round();
}
