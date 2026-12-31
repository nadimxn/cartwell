import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/layout.dart';
import '../../../core/widgets/quantity_stepper.dart';
import '../../auth/presentation/session_controller.dart';
import '../../cart/presentation/cart_controller.dart';
import '../domain/product.dart';
import '../domain/product_query.dart';
import '../domain/review.dart';
import 'catalog_providers.dart';
import 'widgets/product_art.dart';
import 'widgets/product_card.dart';
import 'widgets/product_info.dart';
import 'widgets/review_sheet.dart';

class ProductScreen extends ConsumerStatefulWidget {
  const ProductScreen({required this.productId, this.initialColour, super.key});

  final String productId;

  /// The colour to select first. An unknown name falls back to the default.
  final String? initialColour;

  @override
  ConsumerState<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends ConsumerState<ProductScreen> {
  @override
  void initState() {
    super.initState();
    _recordView();
  }

  /// History is a convenience, so a failure here must not bother the shopper.
  Future<void> _recordView() async {
    try {
      await ref
          .read(catalogRepositoryProvider)
          .recordView(widget.productId, ownerId: ref.read(ownerIdProvider));
      if (mounted) ref.invalidate(recentlyViewedProvider);
    } catch (error) {
      debugPrint('Could not record the view: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = ref.watch(productProvider(widget.productId));
    return switch (product) {
      AsyncValue(:final value?) => _ProductView(
        value,
        initialColour: widget.initialColour,
      ),
      _ => Scaffold(
        appBar: AppBar(),
        body: AsyncView(
          value: product,
          onRetry: () => ref.invalidate(productProvider(widget.productId)),
          builder: (_) => const SizedBox.shrink(),
        ),
      ),
    };
  }
}

class _ProductView extends ConsumerStatefulWidget {
  const _ProductView(this.product, {this.initialColour});

  final Product product;
  final String? initialColour;

  @override
  ConsumerState<_ProductView> createState() => _ProductViewState();
}

class _ProductViewState extends ConsumerState<_ProductView> {
  late String _variant = widget.product
      .variantNamed(widget.initialColour ?? '')
      .name;
  int _quantity = 1;
  bool _adding = false;

  Product get _product => widget.product;

  Future<void> _addToCart() async {
    // The message can outlive this screen, so do not use its context later.
    final router = GoRouter.of(context);
    setState(() => _adding = true);
    final added = await guarded(
      context,
      () => ref
          .read(cartProvider.notifier)
          .add(_product, _product.variantNamed(_variant), _quantity),
    );
    if (!mounted) return;
    setState(() => _adding = false);
    if (added) {
      showMessage(
        context,
        'Added $_quantity × ${_product.name}',
        actionLabel: 'View cart',
        onAction: () => router.go('/cart'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final variant = _product.variantNamed(_variant);
    final maxQuantity = _product.stock.clamp(1, AppConfig.maxQuantityPerLine);
    // Stock can drop while this screen is open.
    if (_quantity > maxQuantity) _quantity = maxQuantity;

    final picture = AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      color: context.tileColor(variant.argb),
      padding: const EdgeInsets.fromLTRB(40, 24, 40, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280, maxHeight: 280),
          child: AspectRatio(
            aspectRatio: 1,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: ProductArt(
                key: ValueKey(_variant),
                art: _product.art,
                argb: variant.argb,
              ),
            ),
          ),
        ),
      ),
    );
    final details = _Details(
      product: _product,
      variant: _variant,
      onVariant: (name) => setState(() => _variant = name),
    );
    final wide = MediaQuery.sizeOf(context).width >= 840;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: context.tileColor(variant.argb),
        actions: [WishlistButton(_product), const SizedBox(width: 8)],
      ),
      body: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: picture),
                Expanded(child: SingleChildScrollView(child: details)),
              ],
            )
          : SingleChildScrollView(child: Column(children: [picture, details])),
      bottomNavigationBar: BottomActionBar(
        child: Row(
          children: [
            if (_product.inStock) ...[
              QuantityStepper(
                value: _quantity,
                max: maxQuantity,
                onChanged: (value) => setState(() => _quantity = value),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: BusyButton(
                label: _product.inStock
                    ? 'Add  ${formatMoney(_product.priceSen * _quantity)}'
                    : 'Sold out',
                busy: _adding,
                onPressed: _product.inStock ? _addToCart : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({
    required this.product,
    required this.variant,
    required this.onVariant,
  });

  final Product product;
  final String variant;
  final ValueChanged<String> onVariant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muted = context.text.bodyMedium?.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    final (stockText, stockColor) = switch (product) {
      Product(inStock: false) => ('Sold out', context.brand.sale),
      Product(isLowStock: true) => (
        'Only ${product.stock} left',
        context.brand.sale,
      ),
      _ => ('In stock', context.brand.success),
    };
    final related = ref.watch(
      productsProvider(ProductQuery(category: product.category)),
    );
    final others = [
      for (final p in related.value ?? const <Product>[])
        if (p.id != product.id) p,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(pagePadding, 24, pagePadding, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(product.name, style: context.text.headlineMedium),
              const SizedBox(height: 6),
              Text(product.tagline, style: muted?.copyWith(fontSize: 16)),
              const SizedBox(height: 14),
              PriceText(product, large: true),
              const SizedBox(height: 8),
              Wrap(
                spacing: 14,
                children: [
                  RatingLabel(
                    rating: product.rating,
                    count: product.reviewCount,
                  ),
                  Text(
                    stockText,
                    style: context.text.labelLarge?.copyWith(color: stockColor),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Colour: $variant', style: context.text.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                children: [
                  for (final option in product.variants)
                    _Swatch(
                      option: option,
                      selected: option.name == variant,
                      onTap: () => onVariant(option.name),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                product.description,
                style: context.text.bodyLarge?.copyWith(height: 1.5),
              ),
              const SizedBox(height: 24),
              for (final MapEntry(:key, :value) in product.specs.entries) ...[
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: Text(key, style: muted)),
                      Expanded(flex: 3, child: Text(value)),
                    ],
                  ),
                ),
              ],
              const Divider(),
              const SizedBox(height: 28),
              _Reviews(product),
            ],
          ),
        ),
        if (others.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(pagePadding, 28, pagePadding, 14),
            child: SectionTitle('Goes well with'),
          ),
          ProductRow(others),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final ProductVariant option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: option.name,
    child: Tooltip(
      message: option.name,
      excludeFromSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 26,
        child: Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              width: 2.5,
              color: selected ? context.colors.onSurface : Colors.transparent,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color(option.argb),
              shape: BoxShape.circle,
              border: Border.all(color: context.colors.outlineVariant),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Reviews extends ConsumerWidget {
  const _Reviews(this.product);

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(reviewsProvider(product.id));
    final now = ref.watch(clockProvider)();
    final mine = reviews.value?.where((r) => r.isMine).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          'Reviews',
          actionLabel: mine == null ? 'Write one' : 'Edit yours',
          onAction: () => _write(context, ref, mine),
        ),
        AsyncView(
          value: reviews,
          onRetry: () => ref.invalidate(reviewsProvider(product.id)),
          builder: (items) => items.isEmpty
              ? const Text('Nobody has reviewed this yet.')
              : Column(
                  children: [
                    for (final review in items)
                      _ReviewTile(review: review, now: now),
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _write(BuildContext context, WidgetRef ref, Review? mine) async {
    final draft = await showModalBottomSheet<ReviewDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ReviewSheet(productName: product.name, existing: mine),
    );
    if (draft == null || !context.mounted) return;
    final saved = await guarded(
      context,
      () => ref
          .read(catalogRepositoryProvider)
          .saveReview(
            productId: product.id,
            ownerId: ref.read(ownerIdProvider),
            author: ref.read(sessionProvider)?.firstName ?? 'Guest',
            rating: draft.rating,
            body: draft.body,
          ),
    );
    if (!saved || !context.mounted) return;
    ref.read(catalogRevisionProvider.notifier).bump();
    showMessage(context, 'Your review is saved');
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review, required this.now});

  final Review review;
  final DateTime now;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                review.isMine ? '${review.author} (you)' : review.author,
                style: context.text.titleSmall,
              ),
            ),
            StarRow(review.rating),
          ],
        ),
        const SizedBox(height: 4),
        Text(review.body, style: context.text.bodyLarge),
        const SizedBox(height: 4),
        Text(
          formatRelative(review.createdAt, now),
          style: context.text.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}
