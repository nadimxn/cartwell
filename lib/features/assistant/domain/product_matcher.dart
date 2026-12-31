import 'dart:math';

import '../../catalog/domain/product.dart';
import 'request_parser.dart';
import 'shopper_request.dart';
import 'vocabulary.dart';

/// A product, in the colour that suits the request.
class ProductMatch {
  const ProductMatch(this.product, this.variant);

  final Product product;
  final ProductVariant variant;
}

/// Ranks products against a request with weighted TF-IDF: rare words count for
/// more than common ones, and a match in the name for more than one in the
/// description. Everyday words are widened with [Vocabulary.related], and
/// unknown words are compared with the catalogue to catch typing mistakes.
class ProductMatcher {
  ProductMatcher(this.products) {
    for (final product in products) {
      final words = <String, double>{};
      void index(String text, double weight) {
        for (final word in wordsOf(text)) {
          final stem = singular(word);
          words[stem] = max(weight, words[stem] ?? 0);
        }
      }

      index(product.name, 3);
      index(product.category.label, 2.5);
      index(product.tagline, 1.5);
      product.specs.forEach((name, value) => index('$name $value', 1));
      index(product.description, 0.7);
      _index[product.id] = words;
      for (final word in words.keys) {
        _frequency.update(word, (n) => n + 1, ifAbsent: () => 1);
      }
    }
  }

  static const _relatedWeight = 0.6;

  /// Matches scoring below this share of the best one are left out.
  static const _cutoff = 0.62;

  final List<Product> products;
  final _index = <String, Map<String, double>>{};
  final _frequency = <String, int>{};

  bool _knows(String word) =>
      _frequency.containsKey(word) || Vocabulary.related.containsKey(word);

  /// The word itself when known, the closest known word for a typing mistake,
  /// or null.
  String? recognise(String word) {
    final stem = singular(word);
    if (_knows(stem)) return word;
    if (stem.length < 4) return null;
    final allowed = stem.length < 7 ? 1 : 2;
    String? best;
    var bestDistance = allowed + 1;
    for (final known in _frequency.keys.followedBy(Vocabulary.related.keys)) {
      if (known.length < 4 || (known.length - stem.length).abs() > allowed) {
        continue;
      }
      final distance = editDistance(stem, known);
      if (distance < bestDistance) {
        best = known;
        bestDistance = distance;
      }
    }
    // Keep a plural when the shopper wrote one.
    return best != null && stem != word ? '${best}s' : best;
  }

  /// Expects keywords that went through [recognise]. Sold-out products come
  /// last.
  List<ProductMatch> match(ShopperRequest request) {
    final scored = <(Product, double)>[
      for (final product in products)
        if (_passes(product, request))
          (product, _score(product, request.keywords)),
    ];
    if (request.keywords.isNotEmpty) {
      final best = scored.fold(0.0, (top, entry) => max(top, entry.$2));
      if (best == 0) return const [];
      scored.removeWhere((entry) => entry.$2 < best * _cutoff);
    }
    int compare((Product, double) a, (Product, double) b) {
      final (first, firstScore) = a;
      final (second, secondScore) = b;
      if (first.inStock != second.inStock) return first.inStock ? -1 : 1;
      final byWish = switch (request.order) {
        RequestOrder.closest => 0,
        RequestOrder.cheapest => first.priceSen.compareTo(second.priceSen),
        RequestOrder.dearest => second.priceSen.compareTo(first.priceSen),
        RequestOrder.topRated => second.rating.compareTo(first.rating),
        RequestOrder.newest => second.addedAt.compareTo(first.addedAt),
      };
      if (byWish != 0) return byWish;
      final byScore = secondScore.compareTo(firstScore);
      if (byScore != 0) return byScore;
      final byRating = second.rating.compareTo(first.rating);
      return byRating != 0 ? byRating : first.name.compareTo(second.name);
    }

    scored.sort(compare);
    return [
      for (final (product, _) in scored)
        ProductMatch(product, _variantFor(product, request)),
    ];
  }

  bool _passes(Product product, ShopperRequest request) {
    if (request.minSen case final min? when product.priceSen < min) {
      return false;
    }
    if (request.maxSen case final max? when product.priceSen > max) {
      return false;
    }
    if (product.rating < request.minRating) return false;
    if (request.onSale && !product.onSale) return false;
    if (request.colour case final colour?
        when !product.variants.any((v) => _isColour(v, colour))) {
      return false;
    }
    final words = _index[product.id]!;
    // A passing mention in the description is not enough to rule it out.
    return !request.excluded.any((word) => (words[singular(word)] ?? 0) >= 1);
  }

  double _score(Product product, List<String> keywords) {
    final words = _index[product.id]!;
    double worth(String word) {
      final weight = words[word];
      if (weight == null) return 0;
      return weight * log(1 + products.length / _frequency[word]!);
    }

    var total = 0.0;
    for (final keyword in keywords.map(singular)) {
      var best = worth(keyword);
      for (final other in Vocabulary.related[keyword] ?? const <String>{}) {
        best = max(best, _relatedWeight * worth(singular(other)));
      }
      total += best;
    }
    return total;
  }

  static bool _isColour(ProductVariant variant, String colour) =>
      Vocabulary.colours[colour]?.contains(variant.name.toLowerCase()) ?? false;

  static ProductVariant _variantFor(Product product, ShopperRequest request) {
    final colour = request.colour;
    return product.variants.firstWhere(
      (v) => colour != null
          ? _isColour(v, colour)
          : !request.excluded.any((word) => _isColour(v, word)),
      orElse: () => product.variants.first,
    );
  }
}

/// How many single-letter changes turn [a] into [b].
int editDistance(String a, String b) {
  var previous = List.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final current = [i, ...List.filled(b.length, 0)];
    for (var j = 1; j <= b.length; j++) {
      current[j] = [
        previous[j] + 1,
        current[j - 1] + 1,
        previous[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1),
      ].reduce(min);
    }
    previous = current;
  }
  return previous.last;
}
