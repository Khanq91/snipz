import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/registry.dart';

Widget _gallery(Widget child, {bool reduced = false}) => MaterialApp(
  theme: reduced ? ThemeData.dark() : ThemeData.light(),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: Center(child: SizedBox(width: 320, height: 370, child: child)),
  ),
);

double _opacity(WidgetTester tester, String text) {
  final finder = find.ancestor(
    of: find.text(text),
    matching: find.byType(Opacity),
  );
  return tester.widget<Opacity>(finder.first).opacity;
}

Future<void> _advance(WidgetTester tester, int milliseconds) async {
  // The live ticker clamps a single frame to 64 ms after resuming.
  for (var remaining = milliseconds; remaining > 0; remaining -= 20) {
    await tester.pump(Duration(milliseconds: remaining < 20 ? remaining : 20));
  }
}

final _blurredTiles = find.byWidgetPredicate(
  (widget) => widget is ImageFiltered && widget.enabled,
);

void main() {
  final demo = componentRegistry['blur_up_photo_loading']!;

  testWidgets('samples staggered transfers and delayed reveal layers', (
    tester,
  ) async {
    Future<void> sample(double seconds) => tester.pumpWidget(
      _gallery(
        Builder(builder: (context) => demo.scrubBuilder!(context, seconds)),
      ),
    );
    final semantics = tester.ensureSemantics();

    await sample(.059);
    expect(find.text('30 / 212KB'), findsOneWidget);
    expect(find.text('0 / 168KB'), findsOneWidget);
    await sample(.420);
    expect(find.bySemanticsLabel('Jeju hills'), findsOneWidget);
    expect(find.bySemanticsLabel('Gangneung sea loading'), findsOneWidget);
    expect(_opacity(tester, 'Jeju hills'), 0);
    expect(tester.widgetList<ImageFiltered>(_blurredTiles), hasLength(4));

    await sample(.720);
    expect(find.bySemanticsLabel('Gangneung sea'), findsOneWidget);
    expect(find.bySemanticsLabel('Seoul at night loading'), findsOneWidget);
    expect(_opacity(tester, 'Jeju hills'), greaterThan(0));
    await sample(1.02);
    expect(find.bySemanticsLabel('Seoul at night'), findsOneWidget);
    expect(find.bySemanticsLabel('Seorak valley loading'), findsOneWidget);
    await sample(1.32);
    expect(find.bySemanticsLabel('Seorak valley'), findsOneWidget);
    await sample(2.32);
    expect(_blurredTiles, findsNothing);
    expect(_opacity(tester, 'Seorak valley'), 1);
    expect(tester.hasRunningAnimations, isFalse);
    semantics.dispose();
  });

  testWidgets(
    'keyboard toggle applies to next reload and reload resets progress',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_gallery(Builder(builder: demo.builder)));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      await _advance(tester, 500);
      expect(find.bySemanticsLabel('Jeju hills'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.bySemanticsLabel('Jeju hills loading'), findsOneWidget);
      expect(find.text('0 / 212KB'), findsOneWidget);
      await _advance(tester, 500);
      expect(find.text('86 / 212KB'), findsOneWidget);
      expect(find.bySemanticsLabel('Jeju hills loading'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.text('0 / 212KB'), findsOneWidget);
      await _advance(tester, 1800);
      expect(find.bySemanticsLabel('Jeju hills'), findsOneWidget);
      expect(find.bySemanticsLabel('Gangneung sea loading'), findsOneWidget);
      await tester.pumpWidget(
        _gallery(
          Builder(builder: (context) => demo.scrubBuilder!(context, .45)),
        ),
      );
      expect(find.bySemanticsLabel('Jeju hills'), findsOneWidget);
      expect(find.text('99 / 168KB'), findsOneWidget);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );

  testWidgets('reduced motion retains slow progress and snaps to the caption', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _gallery(Builder(builder: demo.builder), reduced: true),
    );
    await _advance(tester, 2);
    expect(find.bySemanticsLabel('Jeju hills'), findsOneWidget);
    expect(find.bySemanticsLabel('Gangneung sea loading'), findsOneWidget);
    expect(_opacity(tester, 'Jeju hills'), 1);
    expect(_blurredTiles, findsNWidgets(3));

    final slow = demo.variants.singleWhere((variant) => variant.id == 'slow');
    await tester.pumpWidget(
      _gallery(Builder(builder: slow.builder), reduced: true),
    );
    await _advance(tester, 1799);
    expect(find.bySemanticsLabel('Jeju hills loading'), findsOneWidget);
    await _advance(tester, 1);
    expect(find.bySemanticsLabel('Jeju hills'), findsOneWidget);
    expect(_opacity(tester, 'Jeju hills'), 1);
    expect(_blurredTiles, findsNWidgets(3));
    semantics.dispose();
  });
}
