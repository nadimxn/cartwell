import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/layout.dart';
import '../../catalog/presentation/widgets/product_art.dart';
import '../domain/order.dart';
import 'order_providers.dart';
import 'widgets/order_widgets.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now =
        ref.watch(trackingTimeProvider).value ?? ref.watch(clockProvider)();
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: AsyncView(
        value: ref.watch(ordersProvider),
        onRetry: () => ref.invalidate(ordersProvider),
        builder: (orders) => orders.isEmpty
            ? MessageView(
                picture: const ProductArt(art: 'backpack', argb: 0xFF2F6F62),
                title: 'No orders yet',
                body: 'Your orders and their delivery progress appear here.',
                actionLabel: 'Browse products',
                onAction: () => context.go('/browse'),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  pagePadding,
                  4,
                  pagePadding,
                  24,
                ),
                itemCount: orders.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) => ReadableWidth(
                  child: _OrderTile(order: orders[i], now: now),
                ),
              ),
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order, required this.now});

  final Order order;
  final DateTime now;

  @override
  Widget build(BuildContext context) => Panel(
    padding: EdgeInsets.zero,
    child: InkWell(
      onTap: () => context.push('/orders/${order.id}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    formatDate(order.placedAt),
                    style: context.text.titleSmall,
                  ),
                ),
                StatusPill(order.statusAt(now)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              spacing: 8,
              children: [
                for (final item in order.items.take(3))
                  ProductThumb(
                    art: item.art,
                    argb: item.variant.argb,
                    size: 52,
                  ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatMoney(order.totals.totalSen),
                      style: context.text.titleMedium,
                    ),
                    Text(
                      order.itemCount == 1
                          ? '1 item'
                          : '${order.itemCount} items',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
