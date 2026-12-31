import 'product.dart';

enum ProductSort {
  recommended('Recommended'),
  newest('Newest'),
  priceLow('Price: low to high'),
  priceHigh('Price: high to low'),
  rating('Highest rated');

  const ProductSort(this.label);

  final String label;
}

/// Search text, filters and order for a product list.
class ProductQuery {
  const ProductQuery({
    this.text = '',
    this.category,
    this.minPriceSen,
    this.maxPriceSen,
    this.minRating = 0,
    this.inStockOnly = false,
    this.onSaleOnly = false,
    this.featuredOnly = false,
    this.sort = ProductSort.recommended,
    this.limit,
  });

  final String text;
  final ProductCategory? category;
  final int? minPriceSen;
  final int? maxPriceSen;
  final int minRating;
  final bool inStockOnly;
  final bool onSaleOnly;
  final bool featuredOnly;
  final ProductSort sort;
  final int? limit;

  /// Filters set in the filter sheet. Text, category and sort have their own
  /// controls, so they are not counted.
  int get activeFilterCount =>
      (minPriceSen != null || maxPriceSen != null ? 1 : 0) +
      (minRating > 0 ? 1 : 0) +
      (inStockOnly ? 1 : 0) +
      (onSaleOnly ? 1 : 0);

  ProductQuery copyWith({
    String? text,
    ProductCategory? Function()? category,
    int? Function()? minPriceSen,
    int? Function()? maxPriceSen,
    int? minRating,
    bool? inStockOnly,
    bool? onSaleOnly,
    ProductSort? sort,
  }) => ProductQuery(
    text: text ?? this.text,
    category: category == null ? this.category : category(),
    minPriceSen: minPriceSen == null ? this.minPriceSen : minPriceSen(),
    maxPriceSen: maxPriceSen == null ? this.maxPriceSen : maxPriceSen(),
    minRating: minRating ?? this.minRating,
    inStockOnly: inStockOnly ?? this.inStockOnly,
    onSaleOnly: onSaleOnly ?? this.onSaleOnly,
    featuredOnly: featuredOnly,
    sort: sort ?? this.sort,
    limit: limit,
  );

  ProductQuery clearFilters() =>
      ProductQuery(text: text, category: category, sort: sort);

  List<Object?> get _props => [
    text, category, minPriceSen, maxPriceSen, minRating, //
    inStockOnly, onSaleOnly, featuredOnly, sort, limit,
  ];

  @override
  bool operator ==(Object other) {
    if (other is! ProductQuery) return false;
    final a = _props, b = other._props;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_props);
}
