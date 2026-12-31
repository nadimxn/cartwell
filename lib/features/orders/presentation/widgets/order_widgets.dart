import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/dates.dart';
import '../../../../core/utils/money.dart';
import '../../../catalog/presentation/widgets/product_art.dart';
import '../../domain/order.dart';
import '../../domain/order_tracking.dart';

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
      OrderStatus.delivered => (
        context.colors.surfaceContainerHighest,
        context.colors.onSurface,
      ),
      OrderStatus.cancelled => (
        context.colors.errorContainer,
        context.colors.onErrorContainer,
      ),
      _ => (context.brand.accent, context.brand.onAccent),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: context.text.labelMedium?.copyWith(color: foreground),
      ),
    );
  }
}

class OrderItemRow extends StatelessWidget {
  const OrderItemRow(this.item, {super.key});

  final OrderItem item;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        ProductThumb(art: item.art, argb: item.variant.argb, size: 60),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.name, style: context.text.titleSmall),
              Text(
                '${item.variant.name}, quantity ${item.quantity}',
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(formatMoney(item.totalSen), style: context.text.titleSmall),
      ],
    ),
  );
}

/// The delivery steps with a connecting line.
class TrackingTimeline extends StatelessWidget {
  const TrackingTimeline(this.steps, {super.key});

  final List<TrackingStep> steps;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, step) in steps.indexed)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                children: [
                  Icon(
                    step.status == OrderStatus.cancelled
                        ? Icons.cancel_rounded
                        : step.reached
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 24,
                    color: step.status == OrderStatus.cancelled
                        ? context.colors.error
                        : step.reached
                        ? context.brand.success
                        : context.colors.outline,
                    semanticLabel: step.reached ? 'Done' : 'Not yet',
                  ),
                  if (i < steps.length - 1)
                    Expanded(
                      child: Container(
                        width: 2.5,
                        color: steps[i + 1].reached
                            ? context.brand.success
                            : context.colors.outlineVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18, top: 1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.status.label,
                        style: context.text.titleSmall?.copyWith(
                          color: step.reached
                              ? null
                              : context.colors.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        step.reached
                            ? '${step.status.detail}, '
                                  '${formatDateTime(step.at)}'
                            : 'Expected ${formatDateTime(step.at)}',
                        style: context.text.bodySmall?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
