import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/layout.dart';
import '../../cart/presentation/cart_controller.dart';
import '../../cart/presentation/widgets/totals_summary.dart';
import '../domain/order.dart';
import 'order_providers.dart';
import 'widgets/order_widgets.dart';

class OrderScreen extends ConsumerWidget {
  const OrderScreen({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(orderId)),
    body: AsyncView(
      value: ref.watch(orderProvider(orderId)),
      onRetry: () => ref.invalidate(orderProvider(orderId)),
      builder: _OrderBody.new,
    ),
  );
}

class _OrderBody extends ConsumerWidget {
  const _OrderBody(this.order);

  final Order order;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final sure = await confirm(
      context,
      title: 'Cancel this order?',
      body: 'The items go back into stock and this order will not be sent.',
      action: 'Cancel order',
      cancel: 'Keep order',
    );
    if (!sure || !context.mounted) return;
    final done = await guarded(
      context,
      () => ref.read(ordersProvider.notifier).cancel(order.id),
    );
    if (done && context.mounted) showMessage(context, 'Order cancelled');
  }

  /// Adds what is still available and says what is not.
  Future<void> _buyAgain(BuildContext context, WidgetRef ref) async {
    // The message can outlive this screen, so do not use its context later.
    final router = GoRouter.of(context);
    final skipped = <String>[];
    for (final item in order.items) {
      try {
        final product = await ref
            .read(catalogRepositoryProvider)
            .byId(item.productId);
        await ref
            .read(cartProvider.notifier)
            .add(product, item.variant, item.quantity);
      } catch (error) {
        debugPrint('Could not add ${item.name}: $error');
        skipped.add(item.name);
      }
    }
    if (!context.mounted) return;
    if (skipped.length == order.items.length) {
      showMessage(context, 'These items are not available right now');
      return;
    }
    showMessage(
      context,
      skipped.isEmpty
          ? 'Added to your cart'
          : 'Added, except ${skipped.join(' and ')}',
      actionLabel: 'View cart',
      onAction: () => router.go('/cart'),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now =
        ref.watch(trackingTimeProvider).value ?? ref.watch(clockProvider)();
    final muted = context.text.bodyMedium?.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(pagePadding, 0, pagePadding, 32),
      child: ReadableWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Placed ${formatDateTime(order.placedAt)}', style: muted),
            const SizedBox(height: 16),
            Panel(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TrackingTimeline(order.timelineAt(now)),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'Demo tracking: a delivery takes minutes, not days.',
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const SectionTitle('Items'),
            const SizedBox(height: 6),
            for (final item in order.items)
              InkWell(
                onTap: () => context.push('/product/${item.productId}'),
                child: OrderItemRow(item),
              ),
            const SizedBox(height: 18),
            Panel(
              child: TotalsSummary(order.totals, promoCode: order.promoCode),
            ),
            const SizedBox(height: 24),
            const SectionTitle('Delivery and payment'),
            const SizedBox(height: 8),
            Text(order.address.recipient, style: context.text.titleSmall),
            Text(order.address.singleLine),
            const SizedBox(height: 8),
            Text('${order.delivery.label} delivery', style: muted),
            Text(order.paymentLabel, style: muted),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _buyAgain(context, ref),
                child: const Text('Buy again'),
              ),
            ),
            if (order.canCancelAt(now)) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => _cancel(context, ref),
                  child: const Text('Cancel order'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
