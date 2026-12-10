import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/filter_and_reflow_gallery/filter_and_reflow_gallery.dart';
import 'package:snipz/registry.dart';

final _demo = componentRegistry['filter_and_reflow_gallery']!;

Finder _chip(String label) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      widget.properties.button == true &&
      widget.properties.label == label,
);

Finder _tile(String id) => find.byKey(ValueKey(id));

Finder _withinTile(String id, Type type) =>
    find.descendant(of: _tile(id), matching: find.byType(type));

Offset _position(WidgetTester tester, String id) =>
    tester.getTopLeft(_withinTile(id, Transform));

double _scale(WidgetTester tester, String id) =>
    tester.widget<Transform>(_withinTile(id, Transform)).transform.storage[0];

double _opacity(WidgetTester tester, String id) =>
    tester.widget<Opacity>(_withinTile(id, Opacity)).opacity;

Widget _host(
  Widget child, {
  bool dark = false,
  bool reduced = false,
  double width = 360,
}) => MaterialApp(
  theme: dark ? ThemeData.dark() : ThemeData.light(),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: Center(
      child: SizedBox(width: width, height: 390, child: child),
    ),
  ),
);

void main() {
  testWidgets(
    'Keyboard filtering staggers kept tiles and restores hidden tiles in place',
    (tester) async {
      await tester.pumpWidget(_host(Builder(builder: _demo.builder)));
      final first = _position(tester, 'salmon');
      final orange = _position(tester, 'orange');
      final green = _position(tester, 'green');
      final orchid = _position(tester, 'orchid');
      expect(green - first, const Offset(228, 0));
      expect(orchid - first, const Offset(228, 76));
      expect(find.text('12 showing'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(
        tester.widget<Semantics>(_chip('Circle')).properties.toggled,
        isTrue,
      );
      expect(find.text('4 showing'), findsOneWidget);
      expect(
        tester
            .widget<ExcludeSemantics>(_withinTile('orange', ExcludeSemantics))
            .excluding,
        isTrue,
      );

      await tester.pump(const Duration(milliseconds: 34));
      expect(_position(tester, 'orange'), orange);
      expect(_opacity(tester, 'orange'), lessThan(1));
      expect(_scale(tester, 'orange'), lessThan(1));
      expect(_position(tester, 'green'), green);
      await tester.pump(const Duration(milliseconds: 16));
      expect(_position(tester, 'green').dx, lessThan(green.dx));
      expect(_position(tester, 'orchid'), orchid);
      await tester.pump(const Duration(milliseconds: 35));
      expect(_position(tester, 'orchid').dy, lessThan(orchid.dy));
      await tester.pumpAndSettle();
      expect(_opacity(tester, 'orange'), 0);
      expect(_scale(tester, 'orange'), closeTo(.2, .0001));
      expect(_position(tester, 'green'), first + const Offset(76, 0));
      expect(_position(tester, 'orchid'), first + const Offset(152, 0));

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(find.text('12 showing'), findsOneWidget);
      expect(_position(tester, 'orange'), orange);
      expect(_scale(tester, 'orange'), 0);
      expect(_opacity(tester, 'orange'), 0);
      await tester.pump(const Duration(milliseconds: 20));
      expect(_scale(tester, 'orange'), greaterThan(0));
      expect(_opacity(tester, 'orange'), greaterThan(0));
      expect(_position(tester, 'green'), first + const Offset(76, 0));
      await tester.pumpAndSettle();
      expect(_position(tester, 'green'), green);
      expect(_scale(tester, 'orange'), 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Dark reduced motion snaps at the reference delays at narrow width',
    (tester) async {
      await tester.pumpWidget(
        _host(
          Builder(builder: _demo.builder),
          dark: true,
          reduced: true,
          width: 280,
        ),
      );
      final first = _position(tester, 'salmon');
      final oldMint = _position(tester, 'mint');
      final targetMint = _position(tester, 'orange');
      await tester.tap(_chip('Triangle'));
      await tester.pump();
      expect(find.text('4 showing'), findsOneWidget);
      expect(_opacity(tester, 'orange'), 0);
      expect(_position(tester, 'yellow'), first);
      expect(_position(tester, 'mint'), oldMint);
      await tester.pump(const Duration(milliseconds: 34));
      expect(_position(tester, 'mint'), oldMint);
      await tester.pump(const Duration(milliseconds: 2));
      expect(_position(tester, 'mint'), targetMint);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('A rapid filter change restarts motion from the displayed pose', (
    tester,
  ) async {
    const tiles = [
      ReflowGalleryTile(
        id: 'a',
        shape: ReflowGalleryShape.square,
        color: Colors.red,
      ),
      ReflowGalleryTile(
        id: 'b',
        shape: ReflowGalleryShape.circle,
        color: Colors.green,
      ),
      ReflowGalleryTile(
        id: 'c',
        shape: ReflowGalleryShape.triangle,
        color: Colors.blue,
      ),
    ];
    final changes = <ReflowGalleryShape?>[];
    await tester.pumpWidget(
      _host(FilterAndReflowGallery(tiles: tiles, onFilterChanged: changes.add)),
    );
    final original = _position(tester, 'b');
    await tester.tap(_chip('Circle'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final moving = _position(tester, 'b');
    expect(moving.dx, lessThan(original.dx));
    await tester.tap(_chip('Square'));
    await tester.pump();
    expect(_position(tester, 'b'), moving);
    expect(_scale(tester, 'a'), 0);
    expect(find.text('1 showing'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 10));
    expect(_scale(tester, 'a'), greaterThan(0));
    await tester.tap(_chip('All'));
    await tester.pump();
    expect(_position(tester, 'b'), original);
    expect(_scale(tester, 'b'), 0);
    await tester.pumpAndSettle();
    expect(_position(tester, 'b'), original);
    expect(_opacity(tester, 'b'), 1);
    expect(changes, [
      ReflowGalleryShape.circle,
      ReflowGalleryShape.square,
      null,
    ]);
    expect(tester.takeException(), isNull);
  });
}
