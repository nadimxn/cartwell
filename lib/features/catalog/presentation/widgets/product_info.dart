import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money.dart';
import '../../domain/product.dart';

class PriceText extends StatelessWidget {
  const PriceText(this.product, {this.large = false, super.key});

  final Product product;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final style = large ? context.text.headlineSmall : context.text.titleMedium;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: formatMoney(product.priceSen),
            style: style?.copyWith(
              color: product.onSale ? context.brand.sale : null,
            ),
          ),
          if (product.onSale) ...[
            const TextSpan(text: '  '),
            TextSpan(
              text: formatMoney(product.compareAtSen!),
              style: (large ? context.text.bodyLarge : context.text.bodySmall)
                  ?.copyWith(
                    color: context.colors.onSurfaceVariant,
                    decoration: TextDecoration.lineThrough,
                  ),
            ),
          ],
        ],
      ),
      semanticsLabel: product.onSale
          ? '${formatMoney(product.priceSen)}, '
                'was ${formatMoney(product.compareAtSen!)}'
          : formatMoney(product.priceSen),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class RatingLabel extends StatelessWidget {
  const RatingLabel({required this.rating, required this.count, super.key});

  final double rating;
  final int count;

  @override
  Widget build(BuildContext context) {
    if (count == 0) {
      return Text('No reviews yet', style: context.text.bodySmall);
    }
    return Semantics(
      label: 'Rated ${rating.toStringAsFixed(1)} from $count reviews',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 16, color: Color(0xFFE0A02B)),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              '${rating.toStringAsFixed(1)} ($count)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StarRow extends StatelessWidget {
  const StarRow(this.rating, {super.key});

  final int rating;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$rating out of 5 stars',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
            size: 18,
            color: const Color(0xFFE0A02B),
          ),
      ],
    ),
  );
}
