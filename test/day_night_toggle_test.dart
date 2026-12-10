import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/day_night_toggle/day_night_toggle.dart';
import 'package:snipz/registry.dart';

final _switch = find.byType(DayNightToggle);

Widget _host(Widget child, {bool reduced = false, bool dark = false}) =>
    MaterialApp(
      theme: dark ? ThemeData.dark() : ThemeData.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: Scaffold(body: Center(child: child)),
    );

Future<ByteData> _pixels(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.descendant(of: _switch, matching: find.byType(RepaintBoundary)),
  );
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    try {
      expect(image.width, 176);
      expect(image.height, 74);
      return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    } finally {
      image.dispose();
    }
  }))!;
}

Color _pixel(ByteData pixels, int x, int y) {
  final int i = (y * 176 + x) * 4;
  return Color.fromARGB(
    pixels.getUint8(i + 3),
    pixels.getUint8(i),
    pixels.getUint8(i + 1),
    pixels.getUint8(i + 2),
  );
}

void main() {
  testWidgets('Gallery preview rolls the sun and moon in both directions', (
    tester,
  ) async {
    final demo = componentRegistry['day_night_toggle']!;
    expect(demo.variants.map((variant) => variant.id), ['day', 'night']);
    await tester.pumpWidget(_host(Builder(builder: demo.builder)));
    final ByteData day = await _pixels(tester);
    expect(_pixel(day, 37, 37).b, lessThan(0.5));
    expect(_pixel(day, 139, 37).b, greaterThan(0.8));

    await tester.tap(_switch);
    await tester.pump();
    final ByteData starting = await _pixels(tester);
    expect(_pixel(starting, 37, 37), _pixel(day, 37, 37));
    await tester.pump(const Duration(milliseconds: 375));
    final ByteData rolling = await _pixels(tester);
    expect(_pixel(rolling, 37, 37), isNot(_pixel(day, 37, 37)));
    await tester.pump(const Duration(milliseconds: 375));
    final ByteData night = await _pixels(tester);
    expect(_pixel(night, 37, 37).b, lessThan(0.5));
    expect(_pixel(night, 139, 37).r, greaterThan(0.8));

    await tester.tap(_switch);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    final ByteData back = await _pixels(tester);
    expect(_pixel(back, 37, 37), _pixel(day, 37, 37));
    expect(tester.widget<DayNightToggle>(_switch).value, isFalse);
  });

  testWidgets('reduced motion settles immediately and stops ambient motion', (
    tester,
  ) async {
    final demo = componentRegistry['day_night_toggle']!;
    await tester.pumpWidget(
      _host(Builder(builder: demo.builder), reduced: true, dark: true),
    );
    await tester.tap(_switch);
    await tester.pump();
    final ByteData night = await _pixels(tester);
    expect(_pixel(night, 139, 37).r, greaterThan(0.8));
    await tester.pump(const Duration(milliseconds: 1200));
    final ByteData later = await _pixels(tester);
    expect(later.buffer.asUint8List(), night.buffer.asUint8List());
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('press scaling starts on pointer down and recovers on cancel', (
    tester,
  ) async {
    final demo = componentRegistry['day_night_toggle']!;
    await tester.pumpWidget(_host(Builder(builder: demo.builder)));
    final Color idleEdge = _pixel(await _pixels(tester), 0, 37);
    final gesture = await tester.startGesture(tester.getCenter(_switch));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(_pixel(await _pixels(tester), 0, 37).a, lessThan(idleEdge.a));

    await gesture.cancel();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(_pixel(await _pixels(tester), 0, 37), idleEdge);
    expect(tester.widget<DayNightToggle>(_switch).value, isFalse);
  });

  testWidgets('fits a narrow slot and is operable with Tab, Space and Enter', (
    tester,
  ) async {
    final demo = componentRegistry['day_night_toggle']!;
    await tester.pumpWidget(
      _host(
        SizedBox(width: 100, child: Builder(builder: demo.builder)),
        reduced: true,
      ),
    );
    expect(tester.getRect(find.bySemanticsLabel('Dark mode')).width, 84);
    final switchSemantics = tester.getSemantics(
      find.bySemanticsLabel('Dark mode'),
    );
    expect(
      switchSemantics.getSemanticsData().flagsCollection.isToggled,
      ui.Tristate.isFalse,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(tester.widget<DayNightToggle>(_switch).value, isTrue);
    expect(
      switchSemantics.getSemanticsData().flagsCollection.isToggled,
      ui.Tristate.isTrue,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(tester.widget<DayNightToggle>(_switch).value, isFalse);
    expect(tester.takeException(), isNull);
  });
}
