import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/registry.dart';

Widget _host({bool reduced = false}) => MaterialApp(
  theme: reduced ? ThemeData.dark() : ThemeData.light(),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: Center(
      child: SizedBox(
        width: 300,
        height: 430,
        child: Builder(builder: componentRegistry['stacking_toasts']!.builder),
      ),
    ),
  ),
);

Future<void> _frames(WidgetTester tester, int milliseconds) async {
  for (var ms = 0; ms < milliseconds; ms += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets(
    'keyboard focus fans out the stack and can dismiss the front toast',
    (tester) async {
      await tester.pumpWidget(_host());
      final older = find.text('Doyun Han left a comment');
      final before = tester.getCenter(older).dy;
      for (var i = 0; i < 5; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      await _frames(tester, 550);
      expect(tester.getCenter(older).dy, lessThan(before - 20));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _frames(tester, 550);
      expect(find.text('Changes saved'), findsNothing);
    },
  );

  testWidgets('hover expands the stack and pauses the newest toast lifetime', (
    tester,
  ) async {
    await tester.pumpWidget(_host());
    await tester.tap(find.text('Saved'));
    await _frames(tester, 600);
    final newest = find.text('Changes saved').last;
    final older = find.text('Doyun Han left a comment');
    final before = tester.getCenter(older).dy;
    final pointer = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await pointer.addPointer(location: tester.getCenter(newest));
    await _frames(tester, 600);
    expect(tester.getCenter(older).dy, lessThan(before - 20));
    await _frames(tester, 4600);
    expect(find.text('Changes saved'), findsNWidgets(2));
    await pointer.removePointer();
    await _frames(tester, 5000);
    expect(find.text('Changes saved'), findsOneWidget);
  });

  testWidgets(
    'Saving converts in place and swiping removes the selected toast',
    (tester) async {
      await tester.pumpWidget(_host());
      await tester.tap(find.text('Saving…'));
      await _frames(tester, 1700);
      expect(find.text('All saved'), findsNothing);
      await _frames(tester, 200);
      expect(find.text('All saved'), findsOneWidget);
      await tester.drag(find.text('All saved'), const Offset(132, 0));
      await _frames(tester, 600);
      expect(find.text('All saved'), findsNothing);
      expect(find.text('Changes saved'), findsOneWidget);
    },
  );

  testWidgets('dark reduced motion completes Saving after 300 ms', (
    tester,
  ) async {
    await tester.pumpWidget(_host(reduced: true));
    await tester.tap(find.text('Saving…'));
    await _frames(tester, 250);
    expect(find.text('All saved'), findsNothing);
    await _frames(tester, 150);
    expect(find.text('All saved'), findsOneWidget);
    await tester.tap(find.byTooltip('Dismiss').last);
    await tester.pump();
    expect(find.text('All saved'), findsNothing);
  });
}
