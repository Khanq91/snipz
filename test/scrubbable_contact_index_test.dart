import 'dart:ui' show Tristate;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/scrubbable_contact_index/scrubbable_contact_index.dart';
import 'package:snipz/components/scrubbable_contact_index/scrubbable_contact_index_demo.dart';

Widget _scene(Widget child, {bool reduced = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: Center(child: child),
  ),
);

void main() {
  testWidgets(
    'mouse hover and touch capture update the index and retain the final group',
    (tester) async {
      await tester.pumpWidget(
        _scene(Builder(builder: scrubbableContactIndexDemo.builder)),
      );
      final node = find.byType(ScrubbableContactIndex);
      final origin = tester.getTopLeft(node);
      Offset rail(double fraction) => origin + Offset(283, 64 + 402 * fraction);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: origin + const Offset(100, 50));
      await mouse.moveTo(rail(.59));
      await tester.pump();
      expect(find.bySemanticsLabel('K group, jump'), findsOneWidget);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('K group, jump'))
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('Kai Jang'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 180));
      final key = find.bySemanticsLabel('K group, jump');
      final shifted = tester.getCenter(key).dx;
      await mouse.moveTo(origin + const Offset(150, 260));
      await tester.pump();
      expect(tester.getCenter(key).dx - shifted, greaterThan(15));
      await tester.pump(const Duration(milliseconds: 300));
      await mouse.removePointer();

      final touch = await tester.startGesture(rail(.08));
      await touch.moveTo(rail(.98) - const Offset(95, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('Sora Heo'), findsOneWidget);
      await touch.cancel();
      await tester.pumpAndSettle();
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('S group, jump'))
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Tab and keyboard activate group buttons with immediate reduced motion',
    (tester) async {
      final changes = <String>[];
      final groups = [
        for (final letter in ['A', 'B', 'C', 'D'])
          ScrubbableContactGroup(
            letter,
            List.generate(6, (index) => '$letter contact $index'),
          ),
      ];
      await tester.pumpWidget(
        _scene(
          ScrubbableContactIndex(groups: groups, onGroupChanged: changes.add),
          reduced: true,
        ),
      );
      expect(find.text('A contact 0'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(changes, ['B']);
      expect(find.text('A contact 0'), findsNothing);
      expect(find.text('B contact 0'), findsOneWidget);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(changes, ['B', 'A']);
      expect(find.text('A contact 0'), findsOneWidget);
    },
  );

  testWidgets('Gallery renders scrub phases and empty input without overflow', (
    tester,
  ) async {
    final demo = scrubbableContactIndexDemo;
    for (final brightness in Brightness.values) {
      for (final time in [0.0, .1, .42, .65, .85]) {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey((brightness, time)),
            theme: ThemeData(brightness: brightness),
            home: Center(
              child: SizedBox(
                width: 280,
                height: 480,
                child: Builder(
                  builder: (context) => demo.scrubBuilder!(context, time),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    }
    await tester.pumpWidget(_scene(const ScrubbableContactIndex(groups: [])));
    expect(find.text('Contacts'), findsOneWidget);
    expect(find.bySemanticsLabel('Index'), findsNothing);
  });
}
