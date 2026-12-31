enum ProductCategory {
  kitchen('Kitchen', 'kettle'),
  lighting('Lighting', 'mushroomlamp'),
  living('Living', 'armchair'),
  desk('Desk', 'organiser'),
  audio('Audio', 'radio'),
  carry('Carry', 'backpack');

  const ProductCategory(this.label, this.art);

  final String label;

  /// Illustration that represents the category.
  final String art;
}

/// A colour option. [argb] also tints the product illustration.
class ProductVariant {
  const ProductVariant({required this.name, required this.argb});

  factory ProductVariant.fromJson(Map<String, Object?> json) => ProductVariant(
    name: json['name']! as String,
    argb: parseHex(json['color']! as String),
  );

  final String name;
  final int argb;

  Map<String, Object?> toJson() => {
    'name': name,
    'color': '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
  };

  static int parseHex(String hex) =>
      0xFF000000 | int.parse(hex.replaceFirst('#', ''), radix: 16);

  @override
  bool operator ==(Object other) =>
      other is ProductVariant && other.name == name && other.argb == argb;

  @override
  int get hashCode => Object.hash(name, argb);
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.tagline,
    required this.description,
    required this.priceSen,
    required this.stock,
    required this.art,
    required this.variants,
    required this.specs,
    required this.addedAt,
    this.compareAtSen,
    this.featured = false,
    this.rating = 0,
    this.reviewCount = 0,
  });

  final String id;
  final String name;
  final ProductCategory category;
  final String tagline;
  final String description;
  final int priceSen;
  final int? compareAtSen;
  final int stock;
  final String art;
  final List<ProductVariant> variants;
  final Map<String, String> specs;
  final DateTime addedAt;
  final bool featured;

  /// Average of the stored reviews, 0 when there are none.
  final double rating;
  final int reviewCount;

  bool get inStock => stock > 0;
  bool get isLowStock => stock > 0 && stock <= 5;
  bool get onSale => compareAtSen != null && compareAtSen! > priceSen;

  int get discountPercent =>
      onSale ? (100 * (compareAtSen! - priceSen) / compareAtSen!).round() : 0;

  ProductVariant variantNamed(String name) =>
      variants.firstWhere((v) => v.name == name, orElse: () => variants.first);
}
