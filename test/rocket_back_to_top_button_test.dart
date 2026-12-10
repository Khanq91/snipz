import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/registry.dart';

final _demo = componentRegistry['rocket_back_to_top_button']!;
final _button = find.byWidgetPredicate(
  (widget) => widget is Semantics && widget.properties.label == 'Back to top',
);

Widget _host(Widget child, {bool reduced = false, bool dark = false}) =>
    MaterialApp(
      theme: dark ? ThemeData.dark() : ThemeData.light(),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Center(child: SizedBox(width: 320, height: 360, child: child)),
      ),
    );

ScrollController _controller(WidgetTester tester) => tester
    .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
    .controller!;

void main() {
  testWidgets('Gallery reveals after 120 px and a keyboard launch runs once', (
    tester,
  ) async {
    await tester.pumpWidget(_host(Builder(builder: _demo.builder)));
    final scroll = _controller(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    expect(scroll.offset, 40);
    scroll.jumpTo(120);
    await tester.pumpAndSettle();
    expect(_button, findsNothing);
    scroll.jumpTo(121);
    await tester.pump();
    expect(_button, findsOneWidget);
    final entry = tester.getCenter(_button);
    await tester.pump(const Duration(milliseconds: 300));
    final overshoot = tester.getCenter(_button);
    await tester.pumpAndSettle();
    final resting = tester.getCenter(_button);
    expect(entry.dy, greaterThan(resting.dy));
    expect(overshoot.dy, lessThan(resting.dy));

    scroll.jumpTo(180);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(scroll.offset, 180);
    await tester.pump();
    expect(scroll.offset, 180);
    await tester.pump(const Duration(milliseconds: 225));
    expect(scroll.offset, closeTo(168.75, .01));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 225));
    expect(scroll.offset, closeTo(90, .01));
    expect(_button, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 450));
    expect(scroll.offset, 0);
    await tester.pump(const Duration(milliseconds: 199));
    expect(_button, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2));
    await tester.pump();
    expect(_button, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    expect(scroll.offset, 40);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark reduced-motion demo jumps and holds for 200 ms', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(Builder(builder: _demo.builder), dark: true, reduced: true),
    );
    final scroll = _controller(tester);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -205),
    );
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(120));
    await tester.tap(_button);
    await tester.pump();
    expect(scroll.offset, 0);
    await tester.pump(const Duration(milliseconds: 199));
    expect(_button, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2));
    expect(_button, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Gallery scrub samples the launch without a running ticker', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(Builder(builder: _demo.variants.last.frozenBuilder!)),
    );
    await tester.pumpAndSettle();
    expect(_controller(tester).offset, 180);
    expect(tester.hasRunningAnimations, isFalse);

    Future<void> seek(double seconds) => tester.pumpWidget(
      _host(
        Builder(builder: (context) => _demo.scrubBuilder!(context, seconds)),
      ),
    );

    await seek(.45);
    await tester.pumpAndSettle();
    expect(_controller(tester).offset, closeTo(90, .01));
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pump(const Duration(seconds: 2));
    expect(_controller(tester).offset, closeTo(90, .01));
    await seek(1.1);
    await tester.pumpAndSettle();
    expect(_controller(tester).offset, 0);
    expect(tester.takeException(), isNull);
  });
}
