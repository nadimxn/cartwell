/// How the shopper wants the results ordered.
enum RequestOrder { closest, cheapest, dearest, topRated, newest }

/// What the assistant understood from one or more messages.
class ShopperRequest {
  const ShopperRequest({
    this.keywords = const [],
    this.excluded = const {},
    this.colour,
    this.minSen,
    this.maxSen,
    this.minRating = 0,
    this.onSale = false,
    this.order = RequestOrder.closest,
  });

  final List<String> keywords;

  /// Words the shopper ruled out, as in "headphones but not earbuds".
  final Set<String> excluded;

  /// A colour word or a variant name in lower case, such as "blue".
  final String? colour;
  final int? minSen;
  final int? maxSen;
  final int minRating;
  final bool onSale;
  final RequestOrder order;

  bool get isEmpty =>
      keywords.isEmpty &&
      excluded.isEmpty &&
      colour == null &&
      minSen == null &&
      maxSen == null &&
      minRating == 0 &&
      !onSale &&
      order == RequestOrder.closest;

  ShopperRequest copyWith({
    List<String>? keywords,
    String? Function()? colour,
    int? Function()? minSen,
    int? Function()? maxSen,
    int? minRating,
    bool? onSale,
    RequestOrder? order,
  }) => ShopperRequest(
    keywords: keywords ?? this.keywords,
    excluded: excluded,
    colour: colour == null ? this.colour : colour(),
    minSen: minSen == null ? this.minSen : minSen(),
    maxSen: maxSen == null ? this.maxSen : maxSen(),
    minRating: minRating ?? this.minRating,
    onSale: onSale ?? this.onSale,
    order: order ?? this.order,
  );

  /// Adds a follow-up such as "in blue" or "under 100" to this request.
  ShopperRequest refinedBy(ShopperRequest next) {
    final newPrice = next.minSen != null || next.maxSen != null;
    return ShopperRequest(
      keywords: keywords,
      excluded: {...excluded, ...next.excluded},
      colour: next.colour ?? colour,
      minSen: newPrice ? next.minSen : minSen,
      maxSen: newPrice ? next.maxSen : maxSen,
      minRating: next.minRating > 0 ? next.minRating : minRating,
      onSale: next.onSale || onSale,
      order: next.order == RequestOrder.closest ? order : next.order,
    );
  }
}
