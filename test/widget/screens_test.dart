import 'package:cartwell/app/startup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import '../support/fixtures.dart';
import '../support/test_app.dart';

void main() {
  FakeCatalog catalog() => FakeCatalog([
    product(),
    product(
      id: 'armchair',
      name: 'A Rather Long Armchair Name That Wraps',
      priceSen: 129900,
      compareAtSen: 149900,
    ),
    product(id: 'gone', name: 'Sold Out Lamp', stock: 0),
  ]);

  testWidgets('search narrows the list and offers a way back', (tester) async {
    await TestApp(catalog: catalog()).pump(tester);
    await openTab(tester, 'Browse');
    expect(find.text('3 products'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'lamp');
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(find.text('1 product'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zebra');
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(find.text('Nothing matches'), findsOneWidget);
    await tester.tap(find.text('Show everything'));
    await tester.pumpAndSettle();
    expect(find.text('3 products'), findsOneWidget);
    expect(find.text('zebra'), findsNothing);
  });

  testWidgets('the filter sheet previews the count and applies', (
    tester,
  ) async {
    await TestApp(catalog: catalog()).pump(tester);
    await openTab(tester, 'Browse');
    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('On sale only'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show 1 product'));
    await tester.pumpAndSettle();
    expect(find.text('1 product'), findsOneWidget);
  });

  testWidgets('a failed load can be retried', (tester) async {
    final failing = catalog()..error = Exception('disk');
    await TestApp(catalog: failing).pump(tester);
    await openTab(tester, 'Browse');
    expect(find.text('This did not load'), findsWidgets);
    expect(find.textContaining('disk'), findsNothing);
    failing.error = null;
    await tester.tap(find.text('Try again').last);
    await tester.pumpAndSettle();
    expect(find.text('3 products'), findsOneWidget);
  });

  testWidgets('a sold-out product cannot be added', (tester) async {
    await TestApp(catalog: catalog()).pump(tester);
    await openTab(tester, 'Browse');
    await scrollAndTap(tester, find.text('Sold Out Lamp').last);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(find.byTooltip('Increase quantity'), findsNothing);
  });

  testWidgets('choosing a colour and writing a review', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    await openTab(tester, 'Browse');
    await tester.tap(find.text('Test Mug').last);
    await tester.pumpAndSettle();
    expect(find.text('Colour: Navy'), findsOneWidget);
    await scrollAndTap(tester, find.bySemanticsLabel('Clay'));
    expect(find.text('Colour: Clay'), findsOneWidget);

    await scrollAndTap(tester, find.text('Write one'));
    await scrollAndTap(tester, find.text('Save review'));
    expect(find.text('Choose a star rating'), findsOneWidget);
    expect(find.text('Write at least 10 characters'), findsOneWidget);
    await tester.tap(find.byTooltip('4 stars'));
    await tester.enterText(find.byType(TextFormField), 'A very solid mug');
    await scrollAndTap(tester, find.text('Save review'));
    expect(app.catalog.savedReviews.single.rating, 4);
    expect(find.text('Guest (you)'), findsOneWidget);
  });

  testWidgets('saving a product fills the wishlist', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    await openTab(tester, 'Wishlist');
    expect(find.text('Nothing saved yet'), findsOneWidget);
    await openTab(tester, 'Browse');
    await tester.tap(find.byTooltip('Save Test Mug to wishlist'));
    await tester.pumpAndSettle();
    await openTab(tester, 'Wishlist');
    expect(find.text('Test Mug'), findsOneWidget);
    expect(app.wishlist.saved, ['mug']);
  });

  testWidgets('sign in checks the form, reports errors and claims guest data', (
    tester,
  ) async {
    final app = TestApp();
    await app.pump(tester);
    await openTab(tester, 'Account');
    await tester.tap(find.text('Sign in or register'));
    await tester.pumpAndSettle();

    final submit = find.widgetWithText(FilledButton, 'Sign in');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Enter your email'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'test@example.com',
    );
    await tester.enterText(find.byType(TextFormField).last, 'wrong');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.textContaining('do not match'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).last, 'right-pass1');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Test Shopper'), findsOneWidget);
    expect(app.auth.claimedBy, 'u1');
    expect(app.preferences.userId, 'u1');

    await scrollAndTap(tester, find.text('Sign out'));
    expect(find.text('You are shopping as a guest'), findsOneWidget);
    expect(app.preferences.userId, isNull);
  });

  testWidgets('dark mode applies and is remembered', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    await openTab(tester, 'Account');
    await scrollAndTap(tester, find.text('Dark'));
    final context = tester.element(find.text('Appearance'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(app.preferences.theme, 'dark');
  });

  testWidgets('back returns to Home before leaving the app', (tester) async {
    await TestApp().pump(tester);
    await openTab(tester, 'Cart');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Search lamps, mugs, chairs'), findsOneWidget);
  });

  // Overflow raises an exception in tests, so visiting the screens is the check.
  for (final (name, size, scale) in [
    ('a small phone with large text', const Size(320, 568), 1.6),
    ('a phone in landscape', const Size(915, 412), 1.0),
    ('a tablet', const Size(1280, 800), 1.0),
  ]) {
    testWidgets('fits $name', (tester) async {
      final app = TestApp(catalog: catalog());
      app.cart.lines.add(line(product(), quantity: 2));
      app.orders.orders.add(order());
      app.wishlist.saved.add('armchair');
      await app.pump(tester, size: size, textScale: scale);
      expect(
        find.byType(NavigationRail),
        size.width >= 720 ? findsOneWidget : findsNothing,
      );
      for (final tab in ['Browse', 'Wishlist', 'Cart', 'Account']) {
        await openTab(tester, tab);
      }
      await scrollAndTap(tester, find.text('Orders'));
      await scrollAndTap(tester, find.text('1 May 2026'));
      expect(find.text('CW-TEST'), findsOneWidget);
      await scrollAndTap(tester, find.text('Test Mug'));
      expect(find.textContaining('Colour:'), findsOneWidget);
    });
  }

  testWidgets('a startup failure can be retried', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      Startup(
        load: () async => ++attempts == 1
            ? throw Exception('locked')
            : const Text('ready', textDirection: TextDirection.ltr),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Cartwell could not start'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('ready'), findsOneWidget);
  });
}
