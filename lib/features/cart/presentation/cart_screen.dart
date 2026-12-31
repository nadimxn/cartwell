import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/layout.dart';
import '../../../core/widgets/quantity_stepper.dart';
import '../../catalog/presentation/widgets/product_art.dart';
import '../domain/cart.dart';
import '../domain/order_totals.dart';
import 'cart_controller.dart';
import 'widgets/promo_field.dart';
import 'widgets/totals_summary.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  /// Runs on the screen's context, because the removed row is gone by the time
  /// the shopper taps "Undo".
  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    CartLine line,
  ) async {
    final cart = ref.read(cartProvider.notifier);
    final removed = await guarded(context, () => cart.remove(line));
    if (!removed || !context.mounted) return;
    showMessage(
      context,
      'Removed ${line.product.name}',
      actionLabel: 'Undo',
      onAction: () => guarded(
        context,
        () => cart.add(line.product, line.variant, line.quantity),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final lines = cart.value?.lines ?? const [];
    final shortages = cart.value?.shortages ?? const [];
    final totals = ref.watch(cartTotalsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Cart')),
      body: AsyncView(
        value: cart,
        onRetry: () => ref.invalidate(cartProvider),
        builder: (cart) => cart.isEmpty
            ? MessageView(
                picture: const ProductArt(art: 'tote', argb: 0xFF7FA9C4),
                title: 'Your cart is empty',
                body:
                    'Things you add will wait here, even if you close the '
                    'app.',
                actionLabel: 'Start shopping',
                onAction: () => context.go('/browse'),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  pagePadding,
                  4,
                  pagePadding,
                  24,
                ),
                children: [
                  ReadableWidth(
                    child: Column(
                      children: [
                        if (shortages.isNotEmpty) ...[
                          _Notice(
                            '${shortages.first.name} has only '
                            '${shortages.first.stock} left. Lower the '
                            'quantity to check out.',
                          ),
                          const SizedBox(height: 12),
                        ],
                        for (final line in cart.lines)
                          _LineTile(
                            line,
                            onRemove: () => _remove(context, ref, line),
                          ),
                        const SizedBox(height: 16),
                        _FreeShippingMeter(totals),
                        const SizedBox(height: 16),
                        const PromoField(),
                        const SizedBox(height: 16),
                        Panel(
                          child: TotalsSummary(
                            totals,
                            promoCode: ref.watch(promoProvider)?.code,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
      bottomNavigationBar: lines.isEmpty
          ? null
          : BottomActionBar(
              child: BusyButton(
                label: 'Check out  ${formatMoney(totals.totalSen)}',
                onPressed: shortages.isEmpty
                    ? () => context.push('/checkout')
                    : null,
              ),
            ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: context.colors.errorContainer,
      borderRadius: BorderRadius.circular(AppTheme.controlRadius),
    ),
    child: Text(
      text,
      style: context.text.bodyMedium?.copyWith(
        color: context.colors.onErrorContainer,
      ),
    ),
  );
}

class _LineTile extends ConsumerWidget {
  const _LineTile(this.line, {required this.onRemove});

  final CartLine line;
  final Future<void> Function() onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = line.product;
    return Dismissible(
      key: ValueKey('${product.id}/${line.variant.name}'),
      direction: DismissDirection.endToStart,
      background: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.only(right: 20),
          child: Icon(Icons.delete_outline_rounded, color: context.brand.sale),
        ),
      ),
      // Remove through the controller, so the list rebuilds from storage.
      confirmDismiss: (_) async {
        await onRemove();
        return false;
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => context.push('/product/${product.id}'),
              child: ProductThumb(
                art: product.art,
                argb: line.variant.argb,
                size: 92,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          product.name,
                          style: context.text.titleSmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatMoney(line.totalSen),
                        style: context.text.titleMedium,
                      ),
                    ],
                  ),
                  Text(
                    line.variant.name,
                    style: context.text.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      QuantityStepper(
                        value: line.quantity,
                        max: product.stock.clamp(
                          1,
                          AppConfig.maxQuantityPerLine,
                        ),
                        onChanged: (value) => guarded(
                          context,
                          () => ref
                              .read(cartProvider.notifier)
                              .setQuantity(line, value),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Remove ${product.name}',
                        onPressed: onRemove,
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FreeShippingMeter extends StatelessWidget {
  const _FreeShippingMeter(this.totals);

  final OrderTotals totals;

  @override
  Widget build(BuildContext context) {
    final left = totals.untilFreeShippingSen;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          left == 0
              ? 'You have free standard delivery'
              : 'Add ${formatMoney(left)} for free standard delivery',
          style: context.text.titleSmall,
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: 1 - left / AppConfig.freeShippingThresholdSen,
            minHeight: 8,
            color: context.brand.success,
            backgroundColor: context.colors.surfaceContainerHighest,
            semanticsLabel: 'Progress to free delivery',
          ),
        ),
      ],
    );
  }
}
