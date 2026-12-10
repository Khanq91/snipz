import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/registry.dart';

final _demo = componentRegistry['thumbnail_to_lightbox_zoom']!;
final _viewer = _label('Photo viewer');
final _close = _label('Close');

Finder _label(String label) => find.byWidgetPredicate(
  (widget) => widget is Semantics && widget.properties.label == label,
);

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
      child: SizedBox(width: width, height: 520, child: child),
    ),
  ),
);

FocusNode _focus(WidgetTester tester, Finder button) => tester
    .widget<FocusableActionDetector>(
      find
          .ancestor(of: button, matching: find.byType(FocusableActionDetector))
          .first,
    )
    .focusNode!;

Matrix4 _image(WidgetTester tester) => tester
    .widget<AnimatedContainer>(
      find.descendant(
        of: _viewer,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is AnimatedContainer &&
              widget.transformAlignment == Alignment.topLeft,
        ),
      ),
    )
    .transform!;

double _controls(WidgetTester tester) => tester
    .widget<AnimatedOpacity>(
      find.ancestor(of: _close, matching: find.byType(AnimatedOpacity)).first,
    )
    .opacity;

void main() {
  testWidgets(
    'Keyboard morphs from the thumbnail and returns to the current photo',
    (tester) async {
      await tester.pumpWidget(_host(Builder(builder: _demo.builder)));
      final first = _label('Open Seongsan Peak');
      final second = _label('Open Hyeopjae Beach');
      final origin = tester.getRect(first);
      final destination = tester.getRect(second);
      expect(origin.size, const Size(152, 192));
      expect(destination.size, const Size(152, 92));

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(_focus(tester, first).hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(tester.getRect(_viewer), origin);
      expect(_controls(tester), 0);
      await tester.pump(const Duration(milliseconds: 260));
      expect(tester.getSize(_viewer).width, greaterThan(origin.width));
      expect(_controls(tester), 0);
      await tester.pump(const Duration(milliseconds: 259));
      expect(_controls(tester), 0);
      await tester.pump(const Duration(milliseconds: 2));
      await tester.pump();
      expect(tester.getSize(_viewer), const Size(340, 480));
      expect(_controls(tester), 1);
      expect(_focus(tester, _close).hasFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(_focus(tester, _close).hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(find.text('2 / 5'), findsOneWidget);
      final photo = find
          .descendant(of: _viewer, matching: find.byType(Opacity))
          .first;
      expect(tester.widget<Opacity>(photo).opacity, .2);
      await tester.pump(const Duration(milliseconds: 420));
      expect(tester.widget<Opacity>(photo).opacity, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(_controls(tester), 0);
      await tester.pump(const Duration(milliseconds: 260));
      expect(tester.getRect(_viewer).overlaps(destination), isTrue);
      await tester.pumpAndSettle();
      expect(_viewer, findsNothing);
      expect(_focus(tester, second).hasFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('1 / 5'), findsOneWidget);
      final interrupted = tester.getRect(_viewer);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(tester.getRect(_viewer), interrupted);
      await tester.pumpAndSettle();
      expect(_viewer, findsNothing);
      expect(_focus(tester, first).hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Double tap anchors zoom and drag pans within the photo bounds', (
    tester,
  ) async {
    await tester.pumpWidget(_host(Builder(builder: _demo.builder)));
    await tester.tap(_label('Open Seongsan Peak'));
    await tester.pumpAndSettle();
    final center = tester.getCenter(_viewer);
    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(center);
    await tester.pumpAndSettle();
    expect(_image(tester).storage[0], 2);
    expect(_image(tester).getTranslation().x, closeTo(-170, .01));
    expect(_image(tester).getTranslation().y, closeTo(-240, .01));

    await tester.dragFrom(center, const Offset(40, 30));
    await tester.pumpAndSettle();
    expect(_image(tester).getTranslation().x, closeTo(-130, .01));
    expect(_image(tester).getTranslation().y, closeTo(-210, .01));
    expect(find.text('1 / 5'), findsOneWidget);
    await tester.dragFrom(center, const Offset(300, 300));
    await tester.pumpAndSettle();
    expect(_image(tester).getTranslation().x, 0);
    expect(_image(tester).getTranslation().y, 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('2 / 5'), findsOneWidget);
    expect(_image(tester).storage[0], 1);

    final restingTop = tester.getTopLeft(_viewer).dy;
    final drag = await tester.startGesture(tester.getCenter(_viewer));
    await drag.moveBy(const Offset(0, 64));
    await tester.pump();
    expect(tester.getTopLeft(_viewer).dy, greaterThan(restingTop + 64));
    await drag.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(_viewer, findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(_viewer).dy, closeTo(restingTop, .01));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Dark reduced motion scroll-zooms, swipes, and drags to dismiss at narrow width',
    (tester) async {
      await tester.pumpWidget(
        _host(
          Builder(builder: _demo.builder),
          dark: true,
          reduced: true,
          width: 280,
        ),
      );
      await tester.tap(_label('Open Hyeopjae Beach'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 5'), findsOneWidget);
      expect(_controls(tester), 1);
      expect(_focus(tester, _close).hasFocus, isTrue);

      final center = tester.getCenter(_viewer);
      await tester.sendEventToBinding(
        PointerScrollEvent(
          kind: PointerDeviceKind.mouse,
          position: center,
          scrollDelta: const Offset(0, -30),
        ),
      );
      await tester.pumpAndSettle();
      expect(_image(tester).storage[0], closeTo(1.12, .001));
      await tester.sendEventToBinding(
        PointerScrollEvent(
          kind: PointerDeviceKind.mouse,
          position: center,
          scrollDelta: const Offset(0, 30),
        ),
      );
      await tester.pumpAndSettle();
      expect(_image(tester).storage[0], 1);
      await tester.dragFrom(center, const Offset(-92, 0));
      await tester.pumpAndSettle();
      expect(find.text('3 / 5'), findsOneWidget);

      await tester.dragFrom(center, const Offset(0, 55));
      await tester.pumpAndSettle();
      expect(tester.getCenter(_viewer), center);
      await tester.dragFrom(center, const Offset(0, 127));
      await tester.pumpAndSettle();
      expect(_viewer, findsNothing);
      expect(_focus(tester, _label('Open Camellia trail')).hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
