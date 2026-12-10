import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/gooey_menu/gooey_menu.dart';
import 'package:snipz/registry.dart';

void main() {
  testWidgets('arrows select the camera and Escape closes the menu', (
    tester,
  ) async {
    GooeyMenuAction? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 280,
            child: GooeyMenu(onSelected: (action) => selected = action),
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Create'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(selected, GooeyMenuAction.camera);
    expect(find.bySemanticsLabel('Camera'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('File'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('File'), findsNothing);
  });

  testWidgets('dark Gallery preview fits a reduced-motion narrow stage', (
    tester,
  ) async {
    final demo = componentRegistry['gooey_menu']!;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Center(
            child: SizedBox(
              width: 280,
              height: 250,
              child: Builder(builder: demo.builder),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Create'));
    await tester.pump();
    expect(find.bySemanticsLabel('Photo'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Photo'));
    await tester.pump();
    expect(find.bySemanticsLabel('Photo'), findsNothing);
  });
}
