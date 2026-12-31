import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/feedback.dart';
import '../../catalog/presentation/widgets/product_art.dart';
import '../../catalog/presentation/widgets/product_card.dart';
import 'wishlist_controller.dart';

class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Wishlist')),
    body: AsyncView(
      value: ref.watch(wishlistProductsProvider),
      loading: const ProductGridSkeleton(),
      onRetry: () => ref.invalidate(wishlistProvider),
      builder: (products) => products.isEmpty
          ? MessageView(
              picture: const ProductArt(art: 'vase', argb: 0xFFDD9A8F),
              title: 'Nothing saved yet',
              body: 'Tap the heart on a product to keep it here for later.',
              actionLabel: 'Browse products',
              onAction: () => context.go('/browse'),
            )
          : CustomScrollView(
              slivers: [
                const SliverToBoxAdapter(child: SizedBox(height: 8)),
                ProductSliverGrid(products),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
    ),
  );
}
