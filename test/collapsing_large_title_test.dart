import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/collapsing_large_title/collapsing_large_title.dart';
import 'package:snipz/components/collapsing_large_title/collapsing_large_title_demo.dart';

final _messages = List.generate(
  9,
  (index) => CollapsingTitleMail(
    sender: 'Sender $index',
    subject: 'Subject $index',
    time: '9 AM',
    unread: index < 3,
  ),
);

Widget _host(Widget content, {bool reduced = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: Center(child: content),
  ),
);

ScrollPosition _position(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first).position;

Finder _topBar() => find.byType(BackdropFilter);

double _opacity(WidgetTester tester, Finder title) => tester
    .widget<Opacity>(
      find.ancestor(of: title, matching: find.byType(Opacity)).first,
    )
    .opacity;

void main() {
  testWidgets(
    'scroll retimes the two titles, search and glass at source thresholds',
    (tester) async {
      await tester.pumpWidget(_host(CollapsingLargeTitle(messages: _messages)));
      final large = find.text('Inbox').first;
      final small = find.descendant(
        of: _topBar(),
        matching: find.text('Inbox'),
      );
      final row = find.text('Sender 0');
      final rowAtStart = tester.getTopLeft(row).dy;
      final position = _position(tester);
      expect(_opacity(tester, large), 1);
      expect(_opacity(tester, small), 0);
      expect(tester.widget<BackdropFilter>(_topBar()).enabled, isFalse);

      position.jumpTo(20);
      await tester.pump();
      expect(tester.widget<BackdropFilter>(_topBar()).enabled, isFalse);
      position.jumpTo(22);
      await tester.pump();
      expect(tester.widget<BackdropFilter>(_topBar()).enabled, isTrue);
      expect(_opacity(tester, large), .09);
      expect(_opacity(tester, small), 0);
      expect(tester.getTopLeft(row).dy, closeTo(rowAtStart - 44, .1));
      final container = find
          .descendant(of: _topBar(), matching: find.byType(AnimatedContainer))
          .first;
      expect(
        tester.widget<AnimatedContainer>(container).duration,
        const Duration(milliseconds: 250),
      );

      position.jumpTo(35);
      await tester.pump();
      expect(_opacity(tester, large), 0);
      expect(_opacity(tester, small), .5);
      position.jumpTo(46);
      await tester.pump();
      expect(_opacity(tester, small), 1);
      expect(find.byType(TextField), findsNothing);
      expect(tester.getTopLeft(row).dy, closeTo(rowAtStart - 92, .1));

      position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(_opacity(tester, large), 1);

      final gesture = await tester.startGesture(tester.getCenter(row));
      await gesture.moveBy(const Offset(0, 46));
      await tester.pump();
      expect(position.pixels, lessThan(0));
      expect(tester.getSize(large).height, 43);
      final scaled = find.ancestor(of: large, matching: find.byType(Transform));
      expect(
        tester.widget<Transform>(scaled.first).transform.storage[0],
        greaterThan(1),
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(position.pixels, closeTo(0, .5));
    },
  );

  testWidgets(
    'keyboard scrolls with reduced motion and search and Edit report actions',
    (tester) async {
      final events = <String>[];
      await tester.pumpWidget(
        _host(
          CollapsingLargeTitle(
            messages: _messages,
            onEdit: () => events.add('edit'),
            onSearchChanged: (value) => events.add('search=$value'),
          ),
          reduced: true,
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(events, ['edit']);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(_position(tester).pixels, 40);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pumpAndSettle();
      expect(_position(tester).pixels, _position(tester).maxScrollExtent);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pumpAndSettle();
      expect(_position(tester).pixels, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final field = find.byType(TextField);
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      await tester.enterText(field, 'design');
      await tester.pump();
      expect(events.last, 'search=design');
      expect(find.text('Sender 0'), findsOneWidget);
      expect(tester.getSize(find.byTooltip('Clear search')).width, 22);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pump();
      expect(events.last, 'search=');
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    },
  );

  testWidgets(
    'Gallery timeline and pull-down render in narrow light and dark stages',
    (tester) async {
      final demo = collapsingLargeTitleDemo;
      for (final brightness in Brightness.values) {
        for (final variant in demo.variants) {
          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey((brightness, variant.id)),
              theme: ThemeData(brightness: brightness),
              home: Center(
                child: SizedBox(
                  width: 280,
                  height: 500,
                  child: Builder(builder: variant.frozenBuilder!),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(Scrollable), findsNothing);
          expect(tester.takeException(), isNull);
        }
      }
    },
  );
}
