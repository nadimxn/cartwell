import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import '../support/fixtures.dart';
import '../support/test_app.dart';

void main() {
  FakeCatalog catalog() => FakeCatalog([
    product(),
    product(id: 'lamp', name: 'Tall Lamp', priceSen: 9000),
    product(id: 'gone', name: 'Sold Out Lamp', stock: 0),
  ]);

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();
  }

  Future<void> send(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
  }

  testWidgets('answers, adds to the cart and opens the right colour', (
    tester,
  ) async {
    final app = TestApp(catalog: catalog());
    await app.pump(tester);
    await open(tester);
    await send(tester, 'a clay mug');
    expect(find.textContaining('1 match'), findsOneWidget);

    await tester.tap(find.byTooltip('Add Test Mug to cart'));
    await tester.pumpAndSettle();
    expect(app.cart.lines.single.variant, clay);

    await tester.tap(find.text('Test Mug'));
    await tester.pumpAndSettle();
    expect(find.text('Colour: Clay'), findsOneWidget);
  });

  testWidgets('the message field stays above the keyboard', (tester) async {
    await TestApp(catalog: catalog()).pump(tester);
    await open(tester);
    await send(tester, 'lamps');
    tester.view.viewInsets = const FakeViewPadding(bottom: 340);
    await tester.pumpAndSettle();
    final bottom = tester.getRect(find.byType(TextField)).bottom;
    expect(bottom, inInclusiveRange(915 - 340 - 24, 915 - 340));
    expect(tester.takeException(), isNull);
  });

  testWidgets('sold-out products cannot be added', (tester) async {
    await TestApp(catalog: catalog()).pump(tester);
    await open(tester);
    await send(tester, 'lamps');
    expect(find.byTooltip('Add Tall Lamp to cart'), findsOneWidget);
    expect(find.byTooltip('Add Sold Out Lamp to cart'), findsNothing);
  });

  testWidgets('a failure can be retried, and the chat cleared', (tester) async {
    final failing = catalog();
    await TestApp(catalog: failing).pump(tester);
    await open(tester);
    failing.error = Exception('disk');
    await send(tester, 'mug');
    expect(find.textContaining('Something went wrong'), findsOneWidget);
    expect(find.textContaining('disk'), findsNothing);

    failing.error = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Test Mug'), findsOneWidget);
    expect(find.textContaining('Something went wrong'), findsNothing);

    await tester.tap(find.text('Start over'));
    await tester.pumpAndSettle();
    expect(find.text('Describe it in your own words'), findsOneWidget);
  });

  // Overflow raises an exception in tests, so showing the screen is the check.
  for (final (name, size, scale) in [
    ('a small phone with large text', const Size(320, 568), 1.6),
    ('a phone in landscape', const Size(915, 412), 1.0),
    ('a tablet', const Size(1280, 800), 1.0),
  ]) {
    testWidgets('fits $name', (tester) async {
      await TestApp(catalog: catalog())
          .pump(tester, size: size, textScale: scale);
      await open(tester);
      await send(tester, 'lamps');
      expect(find.text('Tall Lamp'), findsOneWidget);
    });
  }
}
