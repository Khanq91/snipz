import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/type_the_name_delete_confirmation/type_the_name_delete_confirmation.dart';
import 'package:snipz/components/type_the_name_delete_confirmation/type_the_name_delete_confirmation_demo.dart';

const _name = 'my-landing';

Future<void> _advance(WidgetTester tester, int milliseconds) async {
  while (milliseconds > 0) {
    final step = milliseconds.clamp(1, 50);
    await tester.pump(Duration(milliseconds: step));
    milliseconds -= step;
  }
}

Widget _host(Widget child, {bool reduced = false, bool tickers = true}) =>
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Center(
          child: TickerMode(enabled: tickers, child: child),
        ),
      ),
    );

void main() {
  testWidgets('exact keyboard confirmation shakes errors and supports Undo', (
    tester,
  ) async {
    final events = <String>[];
    await tester.pumpWidget(
      _host(
        TypeTheNameDeleteConfirmation(
          projectName: _name,
          projectDetails: 'Deployed',
          onDelete: () => events.add('delete'),
          onUndo: () => events.add('undo'),
        ),
      ),
    );
    final button = find.widgetWithText(TextButton, 'Delete');
    final confirm = find.widgetWithText(TextButton, 'Delete forever');
    final field = find.byType(TextField);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await _advance(tester, 199);
    expect(tester.widget<TextField>(field).focusNode!.hasFocus, isFalse);
    await _advance(tester, 1);
    await tester.pump();
    expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
    await _advance(tester, 150);

    await tester.enterText(field, 'my-landinG');
    await tester.pump();
    expect(tester.widget<TextButton>(confirm).onPressed, isNull);
    final start = tester.getTopLeft(field);
    await _advance(tester, 88);
    expect(tester.getTopLeft(field).dx, closeTo(start.dx - 4, .1));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(events, isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await _advance(tester, 350);
    expect(field, findsNothing);
    expect(tester.widget<TextButton>(button).focusNode!.hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await _advance(tester, 350);
    await tester.enterText(field, _name);
    await tester.pump();
    expect(tester.widget<TextButton>(confirm).onPressed, isNotNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(events, ['delete']);
    expect(find.text('Deployed'), findsNothing);
    expect(find.text('Nothing here yet'), findsNothing);
    await _advance(tester, 901);
    expect(find.text('Nothing here yet'), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Undo'))
          .focusNode!
          .hasFocus,
      isTrue,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(events, ['delete', 'undo']);
    expect(find.text('Deployed'), findsOneWidget);
  });

  testWidgets(
    'reduced motion traps Tab and pauses the undo deadline with TickerMode',
    (tester) async {
      final events = <String>[];
      Widget scene({bool tickers = true}) => _host(
        TypeTheNameDeleteConfirmation(
          projectName: _name,
          projectDetails: 'Deployed',
          onDelete: () => events.add('delete'),
          onUndoExpired: () => events.add('expired'),
        ),
        reduced: true,
        tickers: tickers,
      );
      await tester.pumpWidget(scene());
      await tester.tap(find.text('Delete'));
      await tester.pump();
      await tester.pump();
      final field = find.byType(TextField);
      final fieldFocus = tester.widget<TextField>(field).focusNode!;
      expect(fieldFocus.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(fieldFocus.hasFocus, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(fieldFocus.hasFocus, isTrue);
      await tester.enterText(field, _name);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(find.text('Nothing here yet'), findsOneWidget);
      expect(events, ['delete']);

      await _advance(tester, 2500);
      await tester.pumpWidget(scene(tickers: false));
      await tester.pump(const Duration(seconds: 10));
      expect(events, ['delete']);
      expect(find.text('Undo'), findsOneWidget);
      await tester.pumpWidget(scene());
      await tester.pump();
      await _advance(tester, 3499);
      expect(events, ['delete']);
      await _advance(tester, 1);
      expect(events, ['delete', 'expired']);
      expect(find.text('Undo'), findsNothing);
      expect(find.text('Nothing here yet'), findsOneWidget);
    },
  );

  testWidgets(
    'Gallery renders frozen fragments and dialog variants at narrow widths',
    (tester) async {
      for (final brightness in Brightness.values) {
        final demo = typeTheNameDeleteConfirmationDemo;
        for (final variant in demo.variants) {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brightness),
              home: Center(
                child: SizedBox(
                  width: 280,
                  height: 360,
                  child: Builder(builder: variant.frozenBuilder!),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    },
  );
}
