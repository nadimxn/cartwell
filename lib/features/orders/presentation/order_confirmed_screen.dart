import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/layout.dart';
import '../../cart/presentation/widgets/totals_summary.dart';
import 'order_providers.dart';
import 'widgets/order_widgets.dart';

class OrderConfirmedScreen extends ConsumerWidget {
  const OrderConfirmedScreen({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: SafeArea(
      child: AsyncView(
        value: ref.watch(orderProvider(orderId)),
        onRetry: () => ref.invalidate(orderProvider(orderId)),
        builder: (order) => SingleChildScrollView(
          padding: const EdgeInsets.all(pagePadding),
          child: ReadableWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 32),
                Icon(
                  Icons.check_circle_rounded,
                  size: 64,
                  color: context.brand.success,
                ),
                const SizedBox(height: 20),
                Text('Order placed', style: context.text.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  'We will deliver ${order.id} to ${order.address.label}. '
                  'Payment: ${order.paymentLabel}.',
                  style: context.text.bodyLarge?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 28),
                for (final item in order.items) OrderItemRow(item),
                const SizedBox(height: 16),
                Panel(
                  child: TotalsSummary(
                    order.totals,
                    promoCode: order.promoCode,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    bottomNavigationBar: BottomActionBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          BusyButton(
            label: 'Track order',
            onPressed: () => context.pushReplacement('/orders/$orderId'),
          ),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => context.go('/'),
              child: const Text('Keep shopping'),
            ),
          ),
        ],
      ),
    ),
  );
}
