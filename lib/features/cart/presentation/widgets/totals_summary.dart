import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money.dart';
import '../../domain/order_totals.dart';

/// Shows a price breakdown. Used in the cart, at checkout and on orders.
class TotalsSummary extends StatelessWidget {
  const TotalsSummary(this.totals, {this.promoCode, super.key});

  final OrderTotals totals;
  final String? promoCode;

  @override
  Widget build(BuildContext context) {
    Widget row(String label, String value, {TextStyle? style, Color? color}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(label, style: style)),
              Text(
                value,
                style: (style ?? context.text.bodyMedium)?.copyWith(
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        );

    return Column(
      children: [
        row('Subtotal', formatMoney(totals.subtotalSen)),
        if (totals.discountSen > 0)
          row(
            promoCode == null ? 'Discount' : 'Discount ($promoCode)',
            formatMoney(-totals.discountSen),
            color: context.brand.success,
          ),
        row(
          'Delivery',
          totals.shippingSen == 0 ? 'Free' : formatMoney(totals.shippingSen),
          color: totals.shippingSen == 0 ? context.brand.success : null,
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Divider(),
        ),
        row(
          'Total',
          formatMoney(totals.totalSen),
          style: context.text.titleLarge,
        ),
      ],
    );
  }
}
