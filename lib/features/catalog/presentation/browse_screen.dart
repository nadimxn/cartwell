import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/layout.dart';
import '../../auth/presentation/session_controller.dart';
import '../domain/product.dart';
import '../domain/product_query.dart';
import 'catalog_providers.dart';
import 'widgets/filter_sheet.dart';
import 'widgets/product_card.dart';

/// Lets another screen open Browse with the search field focused.
final searchFocusProvider = NotifierProvider<SearchFocus, int>(SearchFocus.new);

class SearchFocus extends Notifier<int> {
  @override
  int build() => 0;

  void request() => state++;
}

class BrowseScreen extends ConsumerStatefulWidget {
  const BrowseScreen({super.key});

  @override
  ConsumerState<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends ConsumerState<BrowseScreen> {
  static const _debounceTime = Duration(milliseconds: 250);

  late final _field = TextEditingController(
    text: ref.read(browseQueryProvider).text,
  );
  final _focus = FocusNode();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    if (ref.read(searchFocusProvider) > 0) _focusSoon();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _focusSoon() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _focus.requestFocus();
  });

  void _show(ProductQuery query) =>
      ref.read(browseQueryProvider.notifier).show(query);

  void _onTyped(String text) {
    _debounce?.cancel();
    _debounce = Timer(
      _debounceTime,
      () => _show(ref.read(browseQueryProvider).copyWith(text: text)),
    );
    setState(() {});
  }

  Future<void> _submit(String text) async {
    _debounce?.cancel();
    _field.text = text;
    _focus.unfocus();
    _show(ref.read(browseQueryProvider).copyWith(text: text));
    await guarded(
      context,
      () => ref
          .read(catalogRepositoryProvider)
          .recordSearch(text, ownerId: ref.read(ownerIdProvider)),
    );
    ref.invalidate(recentSearchesProvider);
  }

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<ProductQuery>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FilterSheet(initial: ref.read(browseQueryProvider)),
    );
    if (result != null) _show(result);
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(browseQueryProvider);
    final products = ref.watch(productsProvider(query));
    ref
      ..listen(searchFocusProvider, (_, _) => _focusSoon())
      ..listen(browseQueryProvider, (_, next) {
        // Keep the field in step when Home or "clear" changes the query.
        if (_debounce?.isActive != true && _field.text != next.text) {
          _field.text = next.text;
        }
      });
    final showRecent = _focus.hasFocus && _field.text.isEmpty;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  pagePadding,
                  16,
                  pagePadding,
                  12,
                ),
                child: TextField(
                  controller: _field,
                  focusNode: _focus,
                  textInputAction: TextInputAction.search,
                  onChanged: _onTyped,
                  onSubmitted: _submit,
                  decoration: InputDecoration(
                    hintText: 'Search products or colours',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _field.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _debounce?.cancel();
                              _field.clear();
                              _show(query.copyWith(text: ''));
                              setState(() {});
                            },
                          ),
                  ),
                ),
              ),
            ),
            if (showRecent)
              SliverToBoxAdapter(child: _RecentSearches(onSelected: _submit)),
            SliverToBoxAdapter(
              child: _CategoryChips(
                selected: query.category,
                onSelected: (category) =>
                    _show(query.copyWith(category: () => category)),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(pagePadding, 4, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        switch (products.value?.length) {
                          null => 'Searching',
                          1 => '1 product',
                          final n => '$n products',
                        },
                        style: context.text.bodyMedium?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    PopupMenuButton<ProductSort>(
                      tooltip: 'Sort: ${query.sort.label}',
                      icon: const Icon(Icons.swap_vert_rounded),
                      initialValue: query.sort,
                      onSelected: (sort) => _show(query.copyWith(sort: sort)),
                      itemBuilder: (_) => [
                        for (final sort in ProductSort.values)
                          PopupMenuItem(value: sort, child: Text(sort.label)),
                      ],
                    ),
                    IconButton(
                      tooltip: query.activeFilterCount == 0
                          ? 'Filters'
                          : 'Filters, ${query.activeFilterCount} active',
                      onPressed: _openFilters,
                      icon: ExcludeSemantics(
                        child: Badge.count(
                          count: query.activeFilterCount,
                          isLabelVisible: query.activeFilterCount > 0,
                          child: const Icon(Icons.tune_rounded),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            switch (products) {
              AsyncValue(value: final items?) when items.isNotEmpty =>
                ProductSliverGrid(items),
              AsyncValue(value: []) => SliverFillRemaining(
                hasScrollBody: false,
                child: MessageView(
                  icon: Icons.search_off_rounded,
                  title: 'Nothing matches',
                  body: 'Try a shorter search or remove some filters.',
                  actionLabel: 'Show everything',
                  onAction: () => _show(const ProductQuery()),
                ),
              ),
              _ => SliverToBoxAdapter(
                child: AsyncView(
                  value: products,
                  loading: const ProductGridSkeleton(),
                  onRetry: () => ref.invalidate(productsProvider(query)),
                  builder: (_) => const SizedBox.shrink(),
                ),
              ),
            },
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.selected, required this.onSelected});

  final ProductCategory? selected;
  final ValueChanged<ProductCategory?> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: pagePadding),
    child: Row(
      spacing: 8,
      children: [
        ChoiceChip(
          label: const Text('All'),
          selected: selected == null,
          onSelected: (_) => onSelected(null),
        ),
        for (final category in ProductCategory.values)
          ChoiceChip(
            label: Text(category.label),
            selected: selected == category,
            onSelected: (_) => onSelected(category),
          ),
      ],
    ),
  );
}

class _RecentSearches extends ConsumerWidget {
  const _RecentSearches({required this.onSelected});

  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searches = ref.watch(recentSearchesProvider).value ?? const [];
    if (searches.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(pagePadding, 0, pagePadding, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Recent searches', style: context.text.titleSmall),
              ),
              TextButton(
                onPressed: () async {
                  await guarded(
                    context,
                    () => ref
                        .read(catalogRepositoryProvider)
                        .clearRecentSearches(ref.read(ownerIdProvider)),
                  );
                  ref.invalidate(recentSearchesProvider);
                },
                child: const Text('Clear'),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final search in searches)
                ActionChip(
                  avatar: const Icon(Icons.history_rounded),
                  label: Text(search),
                  onPressed: () => onSelected(search),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
