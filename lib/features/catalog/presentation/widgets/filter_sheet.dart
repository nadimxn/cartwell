import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/layout.dart';
import '../../domain/product_query.dart';
import '../catalog_providers.dart';

/// Edits a copy of the query and returns it when the shopper applies it.
class FilterSheet extends ConsumerStatefulWidget {
  const FilterSheet({required this.initial, super.key});

  final ProductQuery initial;

  @override
  ConsumerState<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<FilterSheet> {
  static const _maxSen = 150000.0;

  late ProductQuery _draft = widget.initial;
  late RangeValues _prices = RangeValues(
    (_draft.minPriceSen ?? 0).toDouble(),
    (_draft.maxPriceSen ?? _maxSen).toDouble(),
  );

  void _applyPrices(RangeValues range) => setState(() {
    _draft = _draft.copyWith(
      minPriceSen: () => range.start == 0 ? null : range.start.round(),
      maxPriceSen: () => range.end == _maxSen ? null : range.end.round(),
    );
  });

  @override
  Widget build(BuildContext context) {
    final count = ref.watch(productsProvider(_draft)).value?.length;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(pagePadding, 0, pagePadding, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(
              'Filters',
              actionLabel: 'Clear',
              onAction: () => setState(() {
                _draft = _draft.clearFilters();
                _prices = const RangeValues(0, _maxSen);
              }),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Text('Price', style: context.text.titleSmall)),
                Text(
                  '${formatMoney(_prices.start.round())} to '
                  '${formatMoney(_prices.end.round())}'
                  '${_prices.end == _maxSen ? '+' : ''}',
                ),
              ],
            ),
            RangeSlider(
              values: _prices,
              max: _maxSen,
              divisions: 30,
              labels: RangeLabels(
                formatMoney(_prices.start.round()),
                formatMoney(_prices.end.round()),
              ),
              onChanged: (range) => setState(() => _prices = range),
              onChangeEnd: _applyPrices,
            ),
            const SizedBox(height: 8),
            Text('Customer rating', style: context.text.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final (label, rating) in const [
                  ('Any', 0),
                  ('3 and up', 3),
                  ('4 and up', 4),
                  ('5 only', 5),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _draft.minRating == rating,
                    onSelected: (_) => setState(
                      () => _draft = _draft.copyWith(minRating: rating),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('In stock only'),
              value: _draft.inStockOnly,
              onChanged: (value) =>
                  setState(() => _draft = _draft.copyWith(inStockOnly: value)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('On sale only'),
              value: _draft.onSaleOnly,
              onChanged: (value) =>
                  setState(() => _draft = _draft.copyWith(onSaleOnly: value)),
            ),
            const SizedBox(height: 12),
            BusyButton(
              label: switch (count) {
                null => 'Show products',
                1 => 'Show 1 product',
                _ => 'Show $count products',
              },
              onPressed: () => Navigator.pop(context, _draft),
            ),
          ],
        ),
      ),
    );
  }
}
