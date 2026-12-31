import 'package:cartwell/core/error/app_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import '../support/fixtures.dart';
import '../support/test_app.dart';

void main() {
  Future<void> openMug(WidgetTester tester) async {
    await openTab(tester, 'Browse');
    await tester.tap(find.text('Test Mug').last);
    await tester.pumpAndSettle();
  }

  Future<void> goToCheckout(WidgetTester tester) async {
    await openMug(tester);
    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add  RM 80'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View cart'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check out  RM 88'));
    await tester.pumpAndSettle();
  }

  testWidgets('a guest can buy with a test card', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    await goToCheckout(tester);

    await scrollAndTap(tester, find.text('Card that works'));
    await tester.tap(find.text('Pay  RM 88'));
    await tester.pumpAndSettle();

    expect(find.text('Order placed'), findsOneWidget);
    expect(app.payment.charged, [8800]);
    expect(app.orders.orders.single.itemCount, 2);
    expect(app.cart.lines, isEmpty);

    await tester.tap(find.text('Keep shopping'));
    await tester.pumpAndSettle();
    expect(find.text('Search lamps, mugs, chairs'), findsOneWidget);
  });

  testWidgets('a declined card keeps the cart and shows why', (tester) async {
    final app = TestApp(
      payments: FakePayments(
        error: const PaymentException('Your card was declined.'),
      ),
    );
    await app.pump(tester);
    await goToCheckout(tester);
    await scrollAndTap(tester, find.text('Declined card'));
    await tester.tap(find.text('Pay  RM 88'));
    await tester.pumpAndSettle();

    expect(find.text('Your card was declined.'), findsOneWidget);
    expect(find.text('Checkout'), findsOneWidget);
    expect(app.cart.lines, hasLength(1));
    expect(app.orders.orders, isEmpty);
  });

  testWidgets('empty card fields are marked and nothing is charged', (
    tester,
  ) async {
    final app = TestApp();
    await app.pump(tester);
    await goToCheckout(tester);
    await tester.tap(find.text('Pay  RM 88'));
    await tester.pumpAndSettle();
    expect(find.text('Enter the card number'), findsOneWidget);
    expect(app.payment.charged, isEmpty);
  });

  testWidgets('checkout asks for an address and uses the new one', (
    tester,
  ) async {
    final app = TestApp(withAddress: false);
    await app.pump(tester);
    await goToCheckout(tester);
    await tester.tap(find.text('Pay  RM 88'));
    await tester.pumpAndSettle();
    expect(find.text('Add a delivery address first'), findsOneWidget);

    await scrollAndTap(tester, find.text('Add a delivery address'));
    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();
    expect(find.text('Enter the street address'), findsOneWidget);
    expect(find.text('Choose a state'), findsOneWidget);

    Future<void> fill(String label, String value) =>
        tester.enterText(find.widgetWithText(TextFormField, label), value);
    await fill('Recipient', 'Test Shopper');
    await fill('Phone', '0123456789');
    await fill('Street address', '1 Test Street');
    await fill('Postcode', '30000');
    await fill('City', 'Ipoh');
    await scrollAndTap(tester, find.byType(DropdownButtonFormField<String>));
    await tester.tap(find.text('Johor').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();

    expect(find.text('Home, Test Shopper'), findsOneWidget);
    expect(app.addresses.addresses.single.state, 'Johor');
  });

  testWidgets('cart: promo code, quantity, remove and undo', (tester) async {
    final app = TestApp();
    app.cart.lines.add(line(product(), quantity: 2));
    await app.pump(tester);
    await openTab(tester, 'Cart');
    expect(find.text('Check out  RM 88'), findsOneWidget);

    await scrollAndTap(tester, find.text('HOME25'));
    expect(find.text('Add RM 120 more to use HOME25'), findsOneWidget);
    await scrollAndTap(tester, find.text('WELCOME10'));
    expect(find.text('Check out  RM 80'), findsOneWidget);

    await scrollAndTap(tester, find.byTooltip('Decrease quantity'));
    expect(find.text('Check out  RM 44'), findsOneWidget);

    await scrollAndTap(tester, find.byTooltip('Remove Test Mug'));
    expect(find.text('Your cart is empty'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(app.cart.lines.single.quantity, 1);
  });

  testWidgets('an item that lost stock blocks checkout', (tester) async {
    final app = TestApp(catalog: FakeCatalog([product(stock: 1)]));
    app.cart.lines.add(line(product(stock: 1), quantity: 2));
    await app.pump(tester);
    await openTab(tester, 'Cart');
    expect(find.textContaining('has only 1 left'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('a promo code survives signing in but not signing out', (
    tester,
  ) async {
    final app = TestApp();
    app.cart.lines.add(line(product(), quantity: 2));
    await app.pump(tester);
    await openTab(tester, 'Cart');
    await scrollAndTap(tester, find.text('WELCOME10'));

    await openTab(tester, 'Account');
    await tester.tap(find.text('Sign in or register'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'test@example.com',
    );
    await tester.enterText(find.byType(TextFormField).last, 'right-pass1');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    await openTab(tester, 'Cart');
    expect(find.text('Check out  RM 80'), findsOneWidget);

    await openTab(tester, 'Account');
    await scrollAndTap(tester, find.text('Sign out'));
    await openTab(tester, 'Cart');
    expect(find.text('Check out  RM 88'), findsOneWidget);
  });
}
