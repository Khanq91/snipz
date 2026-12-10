import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/liquid_wave_onboarding/liquid_wave_onboarding.dart';
import 'package:snipz/registry.dart';

final _demo = componentRegistry['liquid_wave_onboarding']!;
const _first = 'Start calmly';
const _second = 'Watch it add up';
const _secondBody = 'Look back on your mood and sleep at a glance.';
const _third = 'Keep going together';

Widget _host(
  Widget child, {
  bool reduced = false,
  bool ticking = true,
  double width = 340,
}) => MaterialApp(
  theme: reduced ? ThemeData.dark() : ThemeData.light(),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: TickerMode(
      enabled: ticking,
      child: Center(
        child: SizedBox(width: width, height: 520, child: child),
      ),
    ),
  ),
);

double _opacity(WidgetTester tester, String text) => tester
    .widget<Opacity>(
      find.ancestor(of: find.text(text), matching: find.byType(Opacity)),
    )
    .opacity;

double _offset(WidgetTester tester, String text) => tester
    .widget<Transform>(
      find.ancestor(
        of: find.text(text),
        matching: find.byWidgetPredicate(
          (widget) => widget is Transform && widget.child is Opacity,
        ),
      ),
    )
    .transform
    .storage[13];

List<double> _dotWidths(WidgetTester tester) => tester
    .widgetList<Container>(
      find.byWidgetPredicate(
        (widget) => widget is Container && widget.constraints?.maxHeight == 8,
      ),
    )
    .map((dot) => dot.constraints!.maxWidth)
    .toList();

Color? _primaryColor(WidgetTester tester) => tester
    .widget<TextButton>(find.widgetWithText(TextButton, 'Next'))
    .style!
    .foregroundColor!
    .resolve({});

Future<void> _advance(WidgetTester tester, int ms) async {
  while (ms > 16) {
    await tester.pump(const Duration(milliseconds: 16));
    ms -= 16;
  }
  await tester.pump(Duration(milliseconds: ms));
}

void main() {
  testWidgets('Sampled timeline follows reference fades, spring and footer', (
    tester,
  ) async {
    Future<void> frameAt(double time) => tester.pumpWidget(
      _host(Builder(builder: (context) => _demo.scrubBuilder!(context, time))),
    );
    await frameAt(.3);
    expect(_opacity(tester, _first), closeTo(.166429, .003));
    expect(_offset(tester, _first), closeTo(-18.4053, .1));
    expect(_dotWidths(tester), [24, 8, 8]);

    await frameAt(1.099);
    expect(find.text(_first), findsOneWidget);
    expect(find.text(_second), findsNothing);
    expect(_opacity(tester, _first), 0);
    await frameAt(1.1);
    expect(find.text(_first), findsNothing);
    expect(_offset(tester, _second), 30);
    expect(_opacity(tester, _second), 0);
    expect(_primaryColor(tester), const Color(0xff5f3dc4));
    expect(_dotWidths(tester), [24, 8, 8]);

    await frameAt(1.28);
    expect(_opacity(tester, _second), closeTo(.444756, .003));
    expect(_opacity(tester, _secondBody) * .85, closeTo(.12956, .003));
    expect(_offset(tester, _second), closeTo(12.3308, .1));
    expect(_offset(tester, _secondBody), closeTo(20.1182, .1));
    expect(_dotWidths(tester), [
      closeTo(8.26562, .08),
      closeTo(23.7188, .08),
      8,
    ]);
    final color = _primaryColor(tester)!;
    expect((color.r * 255).round(), closeTo(33, 1));
    expect((color.g * 255).round(), closeTo(115, 1));
    expect((color.b * 255).round(), closeTo(164, 1));

    await frameAt(_demo.scrubDuration);
    expect(_opacity(tester, _secondBody), 1);
    expect(_offset(tester, _secondBody), 0);
    expect(_dotWidths(tester), [8, 24, 8]);
    expect(_primaryColor(tester), const Color(0xff0c8599));
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Keyboard advances, busy input is ignored, and TickerMode pauses the wave',
    (tester) async {
      Widget preview({bool ticking = true}) =>
          _host(Builder(builder: _demo.builder), ticking: ticking);
      await tester.pumpWidget(preview());
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      expect(Focus.of(tester.element(find.text('Skip'))).hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await _advance(tester, 400);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      final opacityAtPause = _opacity(tester, _first);
      await tester.pumpWidget(preview(ticking: false));
      await tester.pump(const Duration(seconds: 5));
      expect(_opacity(tester, _first), opacityAtPause);
      expect(find.text(_second), findsNothing);

      await tester.pumpWidget(preview());
      await _advance(tester, 710);
      expect(find.text(_second), findsOneWidget);
      expect(_opacity(tester, _second), 0);
      await _advance(tester, 200);
      final visibleOffset = _offset(tester, _second);
      final visibleOpacity = _opacity(tester, _second);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(_offset(tester, _second), visibleOffset);
      expect(_opacity(tester, _second), visibleOpacity);
      await tester.pumpAndSettle();
      expect(find.text(_third), findsOneWidget);
      expect(find.text('Get started'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text(_first), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Dark narrow reduced motion keeps only the content delays', (
    tester,
  ) async {
    final changes = <int>[];
    var starts = 0;
    const pages = [
      LiquidOnboardingPage(
        title: 'First',
        description: 'Details one',
        color: Color(0xff5f3dc4),
        illustration: SizedBox(),
      ),
      LiquidOnboardingPage(
        title: 'Second',
        description: 'Details two',
        color: Color(0xff0c8599),
        illustration: SizedBox(),
      ),
      LiquidOnboardingPage(
        title: 'Third',
        description: 'Details three',
        color: Color(0xffe8590c),
        illustration: SizedBox(),
      ),
    ];
    await tester.pumpWidget(
      _host(
        FittedBox(
          fit: BoxFit.scaleDown,
          child: LiquidWaveOnboarding(
            pages: pages,
            onPageChanged: changes.add,
            onGetStarted: () => starts++,
          ),
        ),
        reduced: true,
        width: 280,
      ),
    );
    await tester.tap(find.text('Skip'));
    await tester.pump();
    expect(find.text('Get started'), findsOneWidget);
    expect(_dotWidths(tester), [8, 8, 24]);
    expect(changes, [2]);
    expect(_offset(tester, 'Third'), 0);
    expect(_opacity(tester, 'Third'), 0);
    await _advance(tester, 59);
    expect(_opacity(tester, 'Third'), 0);
    await _advance(tester, 1);
    expect(_opacity(tester, 'Third'), 1);
    expect(_opacity(tester, 'Details three'), 0);
    await _advance(tester, 60);
    expect(_opacity(tester, 'Details three'), 1);
    expect(tester.hasRunningAnimations, isFalse);

    await tester.tap(find.text('Skip'));
    await tester.pump();
    expect(changes, [2]);
    await tester.tap(find.text('Get started'));
    await tester.pump();
    expect(changes, [2, 0]);
    expect(starts, 1);
    expect(find.text('Next'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
