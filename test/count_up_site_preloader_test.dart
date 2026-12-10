import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/count_up_site_preloader/count_up_site_preloader.dart';
import 'package:snipz/registry.dart';

final _demo = componentRegistry['count_up_site_preloader']!;
const _headline = 'We build spaces\nand brands together';

Widget _host(
  Widget child, {
  bool reduced = false,
  bool ticking = true,
  double width = 360,
}) => MaterialApp(
  theme: reduced ? ThemeData.dark() : ThemeData.light(),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: TickerMode(
      enabled: ticking,
      child: Center(
        child: SizedBox(width: width, height: 370, child: child),
      ),
    ),
  ),
);

final _counter = find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      widget.properties.role == ui.SemanticsRole.progressBar,
);

final _halves = find.descendant(
  of: _counter,
  matching: find.byType(FractionalTranslation),
);

String? _progress(WidgetTester tester) =>
    tester.widget<Semantics>(_counter).properties.value;

double _opacity(WidgetTester tester, Finder child) => tester
    .widget<Opacity>(find.ancestor(of: child, matching: find.byType(Opacity)))
    .opacity;

Future<void> _advance(WidgetTester tester, int ms) async {
  while (ms > 16) {
    await tester.pump(const Duration(milliseconds: 16));
    ms -= 16;
  }
  await tester.pump(Duration(milliseconds: ms));
}

void main() {
  testWidgets('Seeded samples match the pauses and split reveal in Chromium', (
    tester,
  ) async {
    Future<void> frameAt(double time) => tester.pumpWidget(
      _host(Builder(builder: (context) => _demo.scrubBuilder!(context, time))),
    );

    for (final (t, expected) in [
      (.044, '0'),
      (.045, '5'),
      (.349, '5'),
      (.350, '15'),
      (.9, '54'),
      (1.680, '100'),
      (1.979, '100'),
    ]) {
      await frameAt(t);
      expect(_progress(tester), expected, reason: 'At $t seconds');
      expect(_opacity(tester, find.text(_headline)), 0);
    }

    await frameAt(1.980);
    final halves = tester.widgetList<FractionalTranslation>(_halves);
    expect(halves.map((widget) => widget.translation.dy), [0, 0]);
    expect(_opacity(tester, find.text('Loading work')), 1);

    await frameAt(2.52);
    final offsets = tester
        .widgetList<FractionalTranslation>(_halves)
        .map((widget) => widget.translation.dy * (340 * .505))
        .toList();
    expect(offsets.first, closeTo(-138.324, .35));
    expect(offsets.last, closeTo(138.324, .35));
    expect(_opacity(tester, find.text('About')), closeTo(.915934, .003));
    expect(_opacity(tester, find.text(_headline)), closeTo(.185457, .003));
    expect(_opacity(tester, find.text('Seoul · since 2016')), 0);
    expect(_opacity(tester, find.text('Reload')), 0);
    final hero = tester
        .widgetList<ClipRRect>(find.byType(ClipRRect))
        .singleWhere((clip) => clip.clipper != null);
    final clip = hero.clipper!.getClip(const Size(304, 150));
    expect(clip.top / 150, closeTo(.0257012, .001));

    await frameAt(2.88);
    expect(_halves, findsNothing);
    expect(_opacity(tester, find.text('Reload')), 1);
    await frameAt(_demo.scrubDuration);
    expect(_opacity(tester, find.text(_headline)), 1);
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Live count pauses in TickerMode and keyboard Reload replays it',
    (tester) async {
      var replays = 0;
      Widget component({bool ticking = true}) => _host(
        CountUpSitePreloader(
          brand: 'Studio Nara',
          headline: _headline,
          caption: 'Seoul · since 2016',
          onReload: () => replays++,
        ),
        ticking: ticking,
      );
      await tester.pumpWidget(component());
      await tester.pump();
      expect(_progress(tester), '0');
      await _advance(tester, 900);
      expect(_progress(tester), '54');

      await tester.pumpWidget(component(ticking: false));
      await tester.pump(const Duration(seconds: 5));
      expect(_progress(tester), '54');
      await tester.pumpWidget(component());
      await _advance(tester, 2600);
      expect(_counter, findsNothing);
      expect(_opacity(tester, find.text('Reload')), 1);
      expect(tester.hasRunningAnimations, isFalse);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(replays, 1);
      expect(_progress(tester), '0');
      expect(_opacity(tester, find.text(_headline)), 0);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(replays, 2);
      expect(_counter, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Reduced motion snaps the scene and preserves the Reload delay', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(Builder(builder: _demo.builder), reduced: true, width: 320),
    );
    await tester.pump();
    final reload = find.text('Reload');
    expect(_counter, findsNothing);
    expect(_opacity(tester, find.text(_headline)), 1);
    expect(_opacity(tester, reload), 0);
    await _advance(tester, 599);
    expect(_opacity(tester, reload), 0);
    await _advance(tester, 1);
    expect(_opacity(tester, reload), 1);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.tap(reload);
    await tester.pump();
    expect(_opacity(tester, reload), 0);
    expect(_opacity(tester, find.text(_headline)), 1);
    expect(_counter, findsNothing);
    await _advance(tester, 600);
    expect(_opacity(tester, reload), 1);
    expect(tester.takeException(), isNull);
  });
}
