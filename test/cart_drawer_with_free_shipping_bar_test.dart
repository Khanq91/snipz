import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/cart_drawer_with_free_shipping_bar/cart_drawer_with_free_shipping_bar.dart';
import 'package:snipz/registry.dart';

final _demo = componentRegistry['cart_drawer_with_free_shipping_bar']!;

Finder _label(String label) => find.byWidgetPredicate(
  (widget) => widget is Semantics && widget.properties.label == label,
);

Widget _host(Widget child, {bool reduced = false, bool dark = false}) =>
    MaterialApp(
      theme: dark ? ThemeData.dark() : ThemeData.light(),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Center(child: SizedBox(width: 280, height: 500, child: child)),
      ),
    );

FocusNode _focus(WidgetTester tester, String label) => tester
    .widget<FocusableActionDetector>(
      find
          .ancestor(
            of: _label(label),
            matching: find.byType(FocusableActionDetector),
          )
          .first,
    )
    .focusNode!;

void main() {
  testWidgets(
    'Gallery opens from the keyboard, unlocks shipping, and folds after the slide starts',
    (tester) async {
      await tester.pumpWidget(_host(Builder(builder: _demo.builder)));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      expect(_focus(tester, 'Add to cart').hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      final initialX = tester.getCenter(_label('Close cart')).dx;
      await tester.pump(const Duration(milliseconds: 299));
      expect(_focus(tester, 'Close cart').hasFocus, isFalse);
      expect(tester.getCenter(_label('Close cart')).dx, lessThan(initialX));
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(_focus(tester, 'Close cart').hasFocus, isTrue);
      expect(_label(r'$90'), findsOneWidget);
      expect(find.text(r'$10 more for free shipping'), findsOneWidget);
      await tester.pumpAndSettle();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      expect(_focus(tester, 'Close cart').hasFocus, isTrue);

      await tester.tap(_label('Increase quantity').first);
      await tester.pump();
      expect(_label(r'$129'), findsOneWidget);
      expect(find.text('You’ve unlocked free shipping!'), findsOneWidget);
      final bar = find.byType(FractionallySizedBox).last;
      final originalWidth = tester
          .widget<FractionallySizedBox>(bar)
          .widthFactor!;
      expect(originalWidth, closeTo(.9, .001));
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.widget<FractionallySizedBox>(bar).widthFactor, 1);

      final nextRow = find.text('Half pants');
      final nextY = tester.getTopLeft(nextRow).dy;
      await tester.tap(_label('Linen shirt remove'));
      await tester.pump();
      expect(_label(r'$51'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 149));
      expect(tester.getTopLeft(nextRow).dy, closeTo(nextY, .01));
      await tester.pump(const Duration(milliseconds: 101));
      expect(tester.getTopLeft(nextRow).dy, lessThan(nextY));
      expect(_label('Linen shirt remove').hitTestable(), findsNothing);
      await tester.pump(const Duration(milliseconds: 351));
      expect(_label('Linen shirt remove'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_focus(tester, 'Add to cart').hasFocus, isTrue);
      expect(_label('Close cart').hitTestable(), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(_label(r'$90'), findsOneWidget);
      expect(_label('Linen shirt remove').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Reduced-motion dark Gallery updates and closes immediately', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(Builder(builder: _demo.builder), reduced: true, dark: true),
    );
    await tester.tap(_label('Add to cart'));
    await tester.pump();
    await tester.pump();
    expect(_focus(tester, 'Close cart').hasFocus, isTrue);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.tap(_label('Increase quantity').first);
    await tester.pump();
    expect(_label(r'$129'), findsOneWidget);
    expect(find.text('You’ve unlocked free shipping!'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.tap(_label('Linen shirt remove'));
    await tester.pump();
    expect(_label('Linen shirt remove'), findsNothing);
    expect(_label(r'$51'), findsOneWidget);
    final card = find.byType(CartDrawerWithFreeShippingBar);
    await tester.tapAt(tester.getTopLeft(card) + const Offset(12, 245));
    await tester.pump();
    expect(_label('Close cart').hitTestable(), findsNothing);
    expect(_label('Add to cart').hitTestable(), findsOneWidget);
    await tester.pump();
    expect(_focus(tester, 'Add to cart').hasFocus, isTrue);
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Checkout gets current quantities and re-adds the featured product by ID',
    (tester) async {
      const featured = CartDrawerProduct(
        id: 'a',
        name: 'First',
        variant: 'Blue',
        unitPriceCents: 1295,
      );
      const existing = CartDrawerProduct(
        id: 'b',
        name: 'Second',
        variant: 'Red',
        unitPriceCents: 500,
      );
      final updates = <List<CartDrawerLine>>[];
      List<CartDrawerLine>? checkout;
      await tester.pumpWidget(
        _host(
          CartDrawerWithFreeShippingBar(
            product: featured,
            productArtwork: const SizedBox.shrink(),
            initialLines: const [CartDrawerLine(existing)],
            animate: false,
            onCartChanged: updates.add,
            onCheckout: (lines) => checkout = lines,
          ),
        ),
      );
      await tester.tap(_label('Add to cart'));
      await tester.pumpAndSettle();
      expect(_label(r'$17.95'), findsOneWidget);
      await tester.tap(_label('Decrease quantity').first);
      expect(updates.length, 1);
      await tester.tap(_label('First remove'));
      await tester.pumpAndSettle();
      await tester.tap(_label('Close cart'));
      await tester.pumpAndSettle();
      await tester.tap(_label('Add to cart'));
      await tester.pumpAndSettle();
      await tester.tap(_label('Checkout'));
      expect(checkout!.map((line) => (line.product.id, line.quantity)), [
        ('a', 1),
        ('b', 1),
      ]);
      expect(updates[1].map((line) => line.product.id), ['b']);
      expect(() => checkout!.clear(), throwsUnsupportedError);

      for (var press = 0; press < 9; press++) {
        await tester.tap(_label('Increase quantity').first);
        await tester.pump();
      }
      expect(updates.last.first.quantity, 9);
      expect(updates.length, 11);
    },
  );
}
