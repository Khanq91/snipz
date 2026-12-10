import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/full_screen_menu_from_the_button/full_screen_menu_from_the_button.dart';
import 'package:snipz/registry.dart';

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
}

void main() {
  testWidgets(
    'expanded menu traps forward and reverse Tab and Escape restores focus',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 300,
              height: 480,
              child: Builder(
                builder: componentRegistry['full_screen_menu_from_the_button']!
                    .builder,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Open menu'));
      await tester.pumpAndSettle();
      await _key(tester, LogicalKeyboardKey.tab);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Magazine'))
            .getSemanticsData()
            .flagsCollection
            .isFocused,
        ui.Tristate.isTrue,
      );
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await _key(tester, LogicalKeyboardKey.tab);
      await _key(tester, LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Sign in'))
            .getSemanticsData()
            .flagsCollection
            .isFocused,
        ui.Tristate.isTrue,
      );
      await _key(tester, LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Magazine'), findsNothing);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Open menu'))
            .getSemanticsData()
            .flagsCollection
            .isFocused,
        ui.Tristate.isTrue,
      );
    },
  );

  testWidgets(
    'dark reduced motion selects a route, switches current item, and closes immediately',
    (tester) async {
      int? selected;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Center(
              child: SizedBox(
                width: 300,
                height: 480,
                child: FullScreenMenuFromButton(
                  brand: 'Atelier',
                  links: const ['Magazine', 'Spaces'],
                  footerLink: 'Instagram',
                  footerAction: 'Sign in',
                  onSelected: (i) => selected = i,
                  child: const Text('Article'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Open menu'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Spaces'));
      await tester.pump();
      expect(selected, 1);
      expect(find.bySemanticsLabel('Spaces'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Open menu'));
      await tester.pump();
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Spaces'))
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        ui.Tristate.isTrue,
      );
    },
  );
}
