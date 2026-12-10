import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/detail_side_panel_from_a_list_row/detail_side_panel_from_a_list_row.dart';
import 'package:snipz/registry.dart';

final _demo = componentRegistry['detail_side_panel_from_a_list_row']!;

Widget _host(Widget child, {bool reduce = false, double width = 360}) =>
    MaterialApp(
      theme: reduce ? ThemeData.dark() : ThemeData.light(),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Center(
          child: SizedBox(width: width, height: 370, child: child),
        ),
      ),
    );

Finder _button(String label) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      widget.properties.button == true &&
      widget.properties.label == label,
);

bool? _enabled(WidgetTester tester, String label) =>
    tester.widget<Semantics>(_button(label)).properties.enabled;

Finder _effect(String text, Type type) =>
    find.ancestor(of: find.text(text), matching: find.byType(type)).last;

Offset _motion(WidgetTester tester, String detail) {
  final pageSlide = find.ancestor(
    of: find.text(detail),
    matching: find.byWidgetPredicate(
      (widget) => widget is Transform && widget.child is Opacity,
    ),
  );
  final matrix = tester.widget<Transform>(pageSlide).transform;
  return Offset(matrix.storage[12], matrix.storage[13]);
}

double _opacity(WidgetTester tester, String detail) =>
    tester.widget<Opacity>(_effect(detail, Opacity)).opacity;

double _veil(WidgetTester tester) => tester
    .widget<ColoredBox>(
      find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox &&
            (widget.color.toARGB32() & 0xffffff) == 0x0a0a14,
      ),
    )
    .color
    .a;

const _first = 'Studio Moment · Pro';
const _second = 'Plant Lab · Team';

void main() {
  testWidgets('Opening and directional paging follow the reference timelines', (
    tester,
  ) async {
    await tester.pumpWidget(_host(Builder(builder: _demo.builder)));
    await tester.tap(find.text('Seoyeon Kim'));
    await tester.pump();
    final panel = find
        .ancestor(of: _button('Close panel'), matching: find.byType(Transform))
        .first;
    expect(tester.widget<Transform>(panel).transform.storage[12], 224);
    expect(_veil(tester), 0);
    expect(_enabled(tester, 'Previous customer'), isFalse);
    await tester.pump(const Duration(milliseconds: 300));
    expect(_veil(tester), closeTo(.12, .0001));
    expect(tester.widget<Transform>(panel).transform.storage[12], lessThan(0));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.widget<Transform>(panel).transform.storage[12], 0);

    await tester.tap(_button('Next customer'));
    await tester.pump();
    expect(find.text('2 of 5'), findsOneWidget);
    expect(_motion(tester, _first).dy, 0);
    expect(_motion(tester, _second).dy, 40);
    expect(_opacity(tester, _second), 0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_motion(tester, _first).dy, lessThan(0));
    expect(_motion(tester, _second).dy, lessThan(40));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_opacity(tester, _first), 0);
    expect(_opacity(tester, _second), 1);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_motion(tester, _first).dy, -40);
    expect(_motion(tester, _second).dy, 0);
    await tester.pump(const Duration(milliseconds: 19));
    expect(find.text(_first), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2));
    expect(find.text(_first), findsNothing);

    await tester.tap(_button('Previous customer'));
    await tester.pump();
    expect(_motion(tester, _first).dy, -40);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_motion(tester, _second).dy, greaterThan(0));
    await tester.pumpAndSettle();
    expect(find.text('1 of 5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Narrow dark Gallery supports keyboard and reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(Builder(builder: _demo.builder), reduce: true, width: 320),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text(_first), findsOneWidget);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Close panel');

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(find.text(_first), findsNothing);
    expect(find.text(_second), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(find.text(_first), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
      await tester.pump();
    }
    expect(find.text('5 of 5'), findsOneWidget);
    expect(_enabled(tester, 'Next customer'), isFalse);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('5 of 5'), findsNothing);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Customer yuna');
    expect(
      tester
          .widget<Semantics>(_button('Yuna Jung, Notebook Club, Team'))
          .properties
          .selected,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Rapid steps keep one incoming page and backdrop restores focus',
    (tester) async {
      const customers = [
        SidePanelCustomer(
          id: 'a',
          name: 'A',
          organization: 'One',
          plan: 'Pro',
          lifetimeValue: r'$1',
          seats: 1,
        ),
        SidePanelCustomer(
          id: 'b',
          name: 'B',
          organization: 'Two',
          plan: 'Pro',
          lifetimeValue: r'$2',
          seats: 2,
        ),
        SidePanelCustomer(
          id: 'c',
          name: 'C',
          organization: 'Three',
          plan: 'Pro',
          lifetimeValue: r'$3',
          seats: 3,
        ),
      ];
      final changes = <String>[];
      var dismissals = 0;
      Widget panel(List<SidePanelCustomer> data) => _host(
        DetailSidePanelFromAListRow(
          customers: data,
          onCustomerSelected: (customer) => changes.add(customer.id),
          onDismissed: () => dismissals++,
        ),
      );
      await tester.pumpWidget(panel(customers));
      await tester.tap(_button('A, One, Pro'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final inProgress = _motion(tester, 'Two · Pro');
      final inProgressOpacity = _opacity(tester, 'Two · Pro');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
      await tester.pump();
      expect(find.text('One · Pro'), findsNothing);
      expect(_motion(tester, 'Two · Pro'), inProgress);
      expect(_opacity(tester, 'Two · Pro'), inProgressOpacity);
      expect(_motion(tester, 'Three · Pro').dy, 40);
      await tester.pumpAndSettle();
      expect(find.text('Two · Pro'), findsNothing);
      expect(find.text(r'$3'), findsOneWidget);

      final card = tester.getTopLeft(find.byType(DetailSidePanelFromAListRow));
      await tester.tapAt(card + const Offset(40, 120));
      await tester.pumpAndSettle();
      expect(find.text('Three · Pro'), findsNothing);
      expect(changes, ['a', 'b', 'c']);
      expect(dismissals, 1);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'Customer c');

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.pumpWidget(panel([customers[1], customers[0]]));
      await tester.pumpAndSettle();
      expect(find.text('Three · Pro'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
