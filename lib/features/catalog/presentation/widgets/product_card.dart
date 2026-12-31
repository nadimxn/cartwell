import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/layout.dart';
import '../../../wishlist/presentation/wishlist_controller.dart';
import '../../domain/product.dart';
import 'product_art.dart';
import 'product_info.dart';

/// Space a card needs below its square picture, following the text size.
double _captionExtent(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(88) + 14;

class ProductCard extends StatelessWidget {
  const ProductCard(this.product, {super.key});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final argb = product.variants.first.argb;
    return Stack(
      children: [
        Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.tileRadius),
            onTap: () => context.push('/product/${product.id}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: Ink(
                    decoration: BoxDecoration(
                      color: context.tileColor(argb),
                      borderRadius: BorderRadius.circular(AppTheme.tileRadius),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Opacity(
                              opacity: product.inStock ? 1 : 0.45,
                              child: ProductArt(art: product.art, argb: argb),
                            ),
                          ),
                        ),
                        if (!product.inStock)
                          const Positioned(
                            left: 12,
                            bottom: 12,
                            child: _Tag('Sold out'),
                          )
                        else if (product.onSale)
                          Positioned(
                            left: 12,
                            bottom: 12,
                            child: _Tag('${product.discountPercent}% off'),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleSmall?.copyWith(height: 1.2),
                      ),
                      const SizedBox(height: 4),
                      PriceText(product),
                      RatingLabel(
                        rating: product.rating,
                        count: product.reviewCount,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(top: 2, right: 2, child: WishlistButton(product)),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: context.brand.panel,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: context.text.labelMedium?.copyWith(color: context.brand.onPanel),
    ),
  );
}

class WishlistButton extends ConsumerWidget {
  const WishlistButton(this.product, {super.key});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(isWishlistedProvider(product.id));
    return IconButton(
      tooltip: saved
          ? 'Remove ${product.name} from wishlist'
          : 'Save ${product.name} to wishlist',
      isSelected: saved,
      icon: const Icon(Icons.favorite_border_rounded),
      selectedIcon: Icon(Icons.favorite_rounded, color: context.brand.sale),
      onPressed: () => guarded(
        context,
        () => ref.read(wishlistProvider.notifier).toggle(product.id),
      ),
    );
  }
}

/// A responsive grid: two columns on phones, more as space allows.
class ProductSliverGrid extends StatelessWidget {
  const ProductSliverGrid(this.products, {super.key});

  final List<Product> products;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: pagePadding),
    sliver: SliverLayoutBuilder(
      builder: (context, constraints) {
        const gap = 16.0;
        final width = constraints.crossAxisExtent;
        final columns = (width / 200).round().clamp(2, 6);
        final tile = (width - gap * (columns - 1)) / columns;
        return SliverGrid.builder(
          itemCount: products.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: gap,
            mainAxisSpacing: 12,
            mainAxisExtent: tile + _captionExtent(context),
          ),
          itemBuilder: (context, i) => ProductCard(products[i]),
        );
      },
    ),
  );
}

/// A horizontally scrolling row of cards.
class ProductRow extends StatelessWidget {
  const ProductRow(this.products, {super.key});

  static const _width = 156.0;

  final List<Product> products;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _width + _captionExtent(context),
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: pagePadding),
      itemCount: products.length,
      separatorBuilder: (_, _) => const SizedBox(width: 14),
      itemBuilder: (context, i) =>
          SizedBox(width: _width, child: ProductCard(products[i])),
    ),
  );
}

/// Placeholder tiles shown while products load.
class ProductGridSkeleton extends StatelessWidget {
  const ProductGridSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading products',
    child: GridView.count(
      padding: const EdgeInsets.symmetric(horizontal: pagePadding),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 0.72,
      children: [
        for (var i = 0; i < 4; i++)
          DecoratedBox(
            decoration: BoxDecoration(
              color: context.colors.surfaceContainer,
              borderRadius: BorderRadius.circular(AppTheme.tileRadius),
            ),
          ),
      ],
    ),
  );
}
