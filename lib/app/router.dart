import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/feedback.dart';
import '../features/account/presentation/account_screen.dart';
import '../features/addresses/domain/address.dart';
import '../features/addresses/presentation/address_form_screen.dart';
import '../features/addresses/presentation/addresses_screen.dart';
import '../features/assistant/presentation/assistant_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/sign_in_screen.dart';
import '../features/cart/presentation/cart_screen.dart';
import '../features/catalog/presentation/browse_screen.dart';
import '../features/catalog/presentation/product_screen.dart';
import '../features/checkout/presentation/checkout_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/orders/presentation/order_confirmed_screen.dart';
import '../features/orders/presentation/order_screen.dart';
import '../features/orders/presentation/orders_screen.dart';
import '../features/wishlist/presentation/wishlist_screen.dart';
import 'shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          _tab('/', const HomeScreen()),
          _tab('/browse', const BrowseScreen()),
          _tab('/wishlist', const WishlistScreen()),
          _tab('/cart', const CartScreen()),
          _tab('/account', const AccountScreen()),
        ],
      ),
      GoRoute(
        path: '/product/:id',
        builder: (context, state) => ProductScreen(
          productId: state.pathParameters['id']!,
          initialColour: state.uri.queryParameters['colour'],
        ),
      ),
      GoRoute(
        path: '/assistant',
        builder: (context, state) => const AssistantScreen(),
      ),
      GoRoute(
        path: '/checkout',
        builder: (context, state) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/orders',
        builder: (context, state) => const OrdersScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) =>
                OrderScreen(orderId: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'confirmed',
                builder: (context, state) =>
                    OrderConfirmedScreen(orderId: state.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/addresses',
        builder: (context, state) => const AddressesScreen(),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (context, state) =>
                AddressFormScreen(address: state.extra as Address?),
          ),
        ],
      ),
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(),
      body: MessageView(
        icon: Icons.link_off,
        title: 'Page not found',
        body: 'This link does not lead anywhere in the app.',
        actionLabel: 'Go to the shop',
        onAction: () => context.go('/'),
      ),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _tab(String path, Widget screen) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (context, state) => screen)],
);
