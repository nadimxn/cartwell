import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/layout.dart';
import '../../auth/presentation/session_controller.dart';
import '../../catalog/domain/product.dart';
import '../../catalog/domain/product_query.dart';
import '../../catalog/presentation/browse_screen.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../../catalog/presentation/widgets/product_art.dart';
import '../../catalog/presentation/widgets/product_card.dart';

const _saleQuery = ProductQuery(onSaleOnly: true, limit: 8);
const _heroId = 'armchair';
const _newQuery = ProductQuery(sort: ProductSort.newest, limit: 6);

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider);
    final sale = ref.watch(productsProvider(_saleQuery));
    final fresh = ref.watch(productsProvider(_newQuery));
    final viewed = ref.watch(recentlyViewedProvider).value ?? const [];

    void openBrowse(ProductQuery query) {
      ref.read(browseQueryProvider.notifier).show(query);
      context.go('/browse');
    }

    const gap = SliverToBoxAdapter(child: SizedBox(height: 28));
    Widget title(String text, ProductQuery query) => SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(pagePadding, 0, 8, 6),
        child: SectionTitle(
          text,
          actionLabel: 'See all',
          onAction: () => openBrowse(query),
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.read(catalogRevisionProvider.notifier).bump();
            await ref.read(productsProvider(_newQuery).future);
          },
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    pagePadding,
                    20,
                    pagePadding,
                    16,
                  ),
                  child: Text(
                    user == null ? 'Cartwell' : 'Hello, ${user.firstName}',
                    style: context.text.headlineMedium,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: pagePadding),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 10,
                      children: [
                        Expanded(
                          child: _SearchButton(
                            onTap: () {
                              ref.read(searchFocusProvider.notifier).request();
                              openBrowse(const ProductQuery());
                            },
                          ),
                        ),
                        _AskButton(onTap: () => context.push('/assistant')),
                      ],
                    ),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: pagePadding),
                  child: _HeroPanel(
                    savingSen: switch (ref.watch(productProvider(_heroId))) {
                      AsyncValue(:final value?) when value.onSale =>
                        value.compareAtSen! - value.priceSen,
                      _ => 0,
                    },
                    onTap: () => context.push('/product/$_heroId'),
                  ),
                ),
              ),
              gap,
              SliverToBoxAdapter(
                child: _Categories(
                  onSelected: (category) =>
                      openBrowse(ProductQuery(category: category)),
                ),
              ),
              gap,
              if (sale.value?.isEmpty != true) ...[
                title('Marked down', const ProductQuery(onSaleOnly: true)),
                SliverToBoxAdapter(
                  child: AsyncView(
                    value: sale,
                    onRetry: () => ref.invalidate(productsProvider(_saleQuery)),
                    builder: ProductRow.new,
                  ),
                ),
                gap,
              ],
              title('Just in', const ProductQuery(sort: ProductSort.newest)),
              switch (fresh) {
                AsyncValue(:final value?) => ProductSliverGrid(value),
                _ => SliverToBoxAdapter(
                  child: AsyncView(
                    value: fresh,
                    loading: const ProductGridSkeleton(),
                    onRetry: () => ref.invalidate(productsProvider(_newQuery)),
                    builder: (_) => const SizedBox.shrink(),
                  ),
                ),
              },
              if (viewed.isNotEmpty) ...[
                gap,
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(pagePadding, 0, 8, 12),
                    child: SectionTitle('Seen recently'),
                  ),
                ),
                SliverToBoxAdapter(child: ProductRow(viewed)),
              ],
              gap,
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surfaceContainerLow,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      side: BorderSide(color: context.colors.outlineVariant),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Icon(Icons.search_rounded, color: context.colors.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Search lamps, mugs, chairs',
                style: context.text.bodyLarge?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Opens the assistant, for shoppers who know the need but not the product.
class _AskButton extends StatelessWidget {
  const _AskButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Ask Cartwell',
    excludeSemantics: true,
    child: Material(
      color: context.brand.accent,
      borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            spacing: 8,
            children: [
              Icon(Icons.forum_outlined, color: context.brand.onAccent),
              Text(
                'Ask',
                style: context.text.titleSmall?.copyWith(
                  color: context.brand.onAccent,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.savingSen, required this.onTap});

  final int savingSen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.brand.panel,
    borderRadius: BorderRadius.circular(28),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 12, 24),
        child: Row(
          children: [
            Expanded(
              flex: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'The chair you sit in sideways',
                    style: context.text.headlineSmall?.copyWith(
                      color: context.brand.onPanel,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    savingSen > 0
                        ? 'Loaf Armchair, now ${formatMoney(savingSen)} less'
                        : 'Meet the Loaf Armchair',
                    style: context.text.bodyMedium?.copyWith(
                      color: context.brand.onPanel.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: context.brand.accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'See the chair',
                      style: context.text.titleSmall?.copyWith(
                        color: context.brand.onAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Expanded(
              flex: 5,
              child: Align(
                alignment: Alignment.centerRight,
                child: SizedBox.square(
                  dimension: 168,
                  child: ProductArt(art: _heroId, argb: 0xFFC9543A),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Categories extends StatelessWidget {
  const _Categories({required this.onSelected});

  static const _tints = {
    ProductCategory.kitchen: 0xFF7FA9C4,
    ProductCategory.lighting: 0xFFD9A441,
    ProductCategory.living: 0xFFC9543A,
    ProductCategory.desk: 0xFF8C5A78,
    ProductCategory.audio: 0xFF7A8B5A,
    ProductCategory.carry: 0xFF2F6F62,
  };

  final ValueChanged<ProductCategory> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 78 + MediaQuery.textScalerOf(context).scale(26),
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: pagePadding),
      itemCount: ProductCategory.values.length,
      separatorBuilder: (_, _) => const SizedBox(width: 14),
      itemBuilder: (context, i) {
        final category = ProductCategory.values[i];
        return Semantics(
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.controlRadius),
            onTap: () => onSelected(category),
            child: Column(
              children: [
                ProductThumb(
                  art: category.art,
                  argb: _tints[category]!,
                  size: 72,
                ),
                const SizedBox(height: 6),
                Text(category.label, style: context.text.labelLarge),
              ],
            ),
          ),
        );
      },
    ),
  );
}
