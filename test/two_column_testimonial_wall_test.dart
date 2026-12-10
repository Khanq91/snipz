import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/registry.dart';

Widget _host({bool reduced = false}) {
  final demo = componentRegistry['two_column_testimonial_wall']!;
  return MaterialApp(
    theme: reduced ? ThemeData.dark() : ThemeData.light(),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Center(
        child: SizedBox(
          width: 280,
          height: 480,
          child: Builder(builder: demo.builder),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'the columns move in opposite directions and hover pauses a single column',
    (tester) async {
      await tester.pumpWidget(_host());
      final left = find.text('Seoyun Kim').first;
      final right = find.text('Junho Lee').first;
      double y(Finder item) => tester.getTopLeft(item).dy;
      final initialLeft = y(left);
      final initialRight = y(right);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(y(left), lessThan(initialLeft));
      expect(y(right), greaterThan(initialRight));

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: tester.getCenter(left));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final paused = y(left);
      final moving = y(right);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(y(left), closeTo(paused, .2));
      expect(y(right), greaterThan(moving));
      await mouse.removePointer();
    },
  );

  testWidgets('reduced motion uses one scrollable copy at phone width', (
    tester,
  ) async {
    await tester.pumpWidget(_host(reduced: true));
    expect(find.byType(Flow), findsNothing);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.text('Seoyun Kim'), findsOneWidget);
    final offset = tester.getTopLeft(find.text('Seoyun Kim'));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getTopLeft(find.text('Seoyun Kim')), offset);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -160),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Seoyun Kim')).dy, lessThan(offset.dy));
  });
}
