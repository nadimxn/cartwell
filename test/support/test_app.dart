import 'package:cartwell/app/app.dart';
import 'package:cartwell/app/providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'fixtures.dart';

/// The whole app running on in-memory fakes.
class TestApp {
  TestApp({FakeCatalog? catalog, this.payments, bool withAddress = true})
    : catalog = catalog ?? FakeCatalog([product()]),
      addresses = FakeAddresses([if (withAddress) homeAddress]);

  final FakeCatalog catalog;
  final FakePayments? payments;
  final FakeAddresses addresses;
  final wishlist = FakeWishlist();
  final auth = FakeAuth();
  final preferences = FakePreferences();
  late final cart = FakeCart(catalog);
  late final orders = FakeOrders(cart: cart);
  late final payment = payments ?? FakePayments();

  /// Starts on a Pixel 8 sized screen unless [size] says otherwise.
  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(412, 915),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          catalogRepositoryProvider.overrideWithValue(catalog),
          cartRepositoryProvider.overrideWithValue(cart),
          orderRepositoryProvider.overrideWithValue(orders),
          paymentGatewayProvider.overrideWithValue(payment),
          wishlistRepositoryProvider.overrideWithValue(wishlist),
          addressRepositoryProvider.overrideWithValue(addresses),
          authRepositoryProvider.overrideWithValue(auth),
          preferencesProvider.overrideWithValue(preferences),
          resetDemoDataProvider.overrideWithValue(() async {}),
        ],
        child: const CartwellApp(),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// Opens one of the main tabs by its label.
Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

/// Scrolls a widget into view, then taps it.
Future<void> scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
