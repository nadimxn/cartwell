import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../auth/presentation/session_controller.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../domain/order.dart';

final ordersProvider = AsyncNotifierProvider<OrdersController, List<Order>>(
  OrdersController.new,
);

final orderProvider = FutureProvider.autoDispose.family<Order, String>((
  ref,
  id,
) {
  ref.watch(ordersProvider);
  return ref
      .watch(orderRepositoryProvider)
      .byId(ref.watch(ownerIdProvider), id);
});

/// The current time, refreshed while a screen shows live order tracking.
final trackingTimeProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  final now = ref.watch(clockProvider);
  yield now();
  yield* Stream.periodic(const Duration(seconds: 5), (_) => now());
});

class OrdersController extends AsyncNotifier<List<Order>> {
  @override
  Future<List<Order>> build() =>
      ref.watch(orderRepositoryProvider).all(ref.watch(ownerIdProvider));

  Future<void> cancel(String orderId) async {
    final now = ref.read(clockProvider)();
    await ref
        .read(orderRepositoryProvider)
        .cancel(ref.read(ownerIdProvider), orderId, now);
    // The items went back into stock.
    ref.read(catalogRevisionProvider.notifier).bump();
    ref.invalidateSelf();
    await future;
  }
}
