import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/airport_autocomplete/airport_autocomplete.dart';
import 'package:snipz/registry.dart';

final _demo = componentRegistry['airport_autocomplete']!;
final _field = find.byType(TextField);

Finder _airport(String code) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      (widget.properties.label?.contains(', $code,') ?? false),
);

Widget _host(
  Widget child, {
  bool dark = false,
  bool reduced = false,
  double height = 420,
}) => MaterialApp(
  theme: dark ? ThemeData.dark() : ThemeData.light(),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: Center(
      child: SizedBox(width: 280, height: height, child: child),
    ),
  ),
);

TextField _input(WidgetTester tester) => tester.widget<TextField>(_field);

bool _active(WidgetTester tester, String code) =>
    tester.widget<Semantics>(_airport(code)).properties.selected!;

double _opacity(WidgetTester tester, String code) => tester
    .widget<Opacity>(
      find.ancestor(of: _airport(code), matching: find.byType(Opacity)).first,
    )
    .opacity;

void main() {
  testWidgets(
    'Gallery staggers rows, moves the highlight, and accepts a Tab completion',
    (tester) async {
      await tester.pumpWidget(_host(Builder(builder: _demo.builder)));
      expect(find.text('Tokyo (NRT)', findRichText: true), findsOneWidget);
      expect(_opacity(tester, 'NRT'), 0);
      expect(_opacity(tester, 'HND'), 0);
      await tester.pump(const Duration(milliseconds: 20));
      expect(_opacity(tester, 'NRT'), greaterThan(0));
      expect(_opacity(tester, 'HND'), 0);
      await tester.pump(const Duration(milliseconds: 20));
      expect(_opacity(tester, 'HND'), greaterThan(0));
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(_input(tester).focusNode!.hasFocus, isTrue);
      final highlight = find.byType(AnimatedPositioned);
      final initialY = tester.getTopLeft(highlight).dy;
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(_active(tester, 'HND'), isTrue);
      expect(tester.getTopLeft(highlight).dy, initialY);
      expect(find.text('Tokyo (HND)', findRichText: true), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.getTopLeft(highlight).dy, greaterThan(initialY));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(highlight).dy, closeTo(initialY + 64, .001));

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(_input(tester).controller!.text, 'Tokyo · Haneda Airport');
      expect(_input(tester).focusNode!.hasFocus, isTrue);
      expect(_airport('NRT'), findsOneWidget);
      expect(find.text('Tokyo (HND)', findRichText: true), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_input(tester).controller!.text, '');
      expect(_airport('KIX'), findsOneWidget);
      expect(_airport('AKL'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Dark reduced motion keeps case rules and supports hover, Enter, and taps',
    (tester) async {
      await tester.pumpWidget(
        _host(Builder(builder: _demo.builder), dark: true, reduced: true),
      );
      expect(_opacity(tester, 'HND'), 1);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      await mouse.moveTo(tester.getCenter(_airport('HND')));
      await tester.pump();
      expect(_active(tester, 'HND'), isTrue);
      await mouse.removePointer();

      await tester.enterText(_field, 'nrt');
      await tester.pump();
      expect(_airport('NRT'), findsOneWidget);
      expect(_airport('HND'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(_input(tester).controller!.text, 'Tokyo · Narita International');

      await tester.enterText(_field, 'tok');
      await tester.pump();
      expect(find.text('No airports match ‘tok’'), findsOneWidget);
      await tester.enterText(_field, ' Ba ');
      await tester.pump();
      expect(_airport('BKK'), findsOneWidget);
      expect(find.text('Bangkok (BKK)', findRichText: true), findsNothing);
      await tester.tap(_airport('BKK'));
      await tester.pumpAndSettle();
      expect(_input(tester).controller!.text, 'Bangkok · Suvarnabhumi Airport');
      expect(_input(tester).focusNode!.hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'IME composition keeps the active match and the done action reports selection',
    (tester) async {
      const first = AirportAutocompleteOption(
        city: 'Tokyo',
        airport: 'Narita International',
        code: 'NRT',
        travelTime: '2h 25m',
      );
      const second = AirportAutocompleteOption(
        city: 'Tokyo',
        airport: 'Haneda Airport',
        code: 'HND',
        travelTime: '2h 20m',
      );
      final changes = <AirportAutocompleteOption?>[];
      await tester.pumpWidget(
        _host(
          AirportAutocomplete(
            airports: const [first, second],
            initialQuery: 'To',
            animate: false,
            onSelected: changes.add,
          ),
          height: 230,
        ),
      );
      await tester.showKeyboard(_field);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'To',
          selection: TextSelection.collapsed(offset: 2),
          composing: TextRange(start: 0, end: 2),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(_active(tester, 'NRT'), isTrue);
      expect(changes, isEmpty);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'To',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(_active(tester, 'HND'), isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(changes, [second]);
      await tester.enterText(_field, 'International');
      await tester.pump();
      expect(_airport('NRT'), findsOneWidget);
      expect(changes, [second, null]);
      expect(tester.takeException(), isNull);
    },
  );
}
