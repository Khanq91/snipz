import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/vinyl_record_player_card/vinyl_record_player_card.dart';
import 'package:snipz/registry.dart';

final _demo = componentRegistry['vinyl_record_player_card']!;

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
        child: SizedBox(width: width, height: 480, child: child),
      ),
    ),
  ),
);

Finder _control(String label) => find.byWidgetPredicate(
  (widget) => widget is Semantics && widget.properties.label == label,
);

List<double> _matrix(WidgetTester tester, String name) =>
    tester.widget<Transform>(find.byKey(ValueKey(name))).transform.storage;

double _slide(WidgetTester tester) => _matrix(tester, 'vinyl-record-slide')[12];

double _arm(WidgetTester tester) {
  final matrix = _matrix(tester, 'vinyl-tonearm');
  return math.atan2(matrix[1], matrix[0]) * 180 / math.pi;
}

String? _position(WidgetTester tester) =>
    tester.widget<Semantics>(_control('Playback position')).properties.value;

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
  testWidgets(
    'Play sample matches the spring slide, delayed tonearm and linear spin',
    (tester) async {
      Future<void> at(double time) => tester.pumpWidget(
        _host(
          Builder(builder: (context) => _demo.scrubBuilder!(context, time)),
        ),
      );
      await at(0);
      expect(_slide(tester), 0);
      expect(_arm(tester), closeTo(-8, .001));
      expect(_position(tester), '1:08 / 3:40');
      await at(.349);
      expect(_arm(tester), closeTo(-8, .001));
      expect(_slide(tester), greaterThan(0));
      await at(.4);
      expect(_slide(tester), closeTo(87.532, .15));
      expect(_arm(tester), closeTo(.9008, .15));
      expect(_matrix(tester, 'vinyl-record-spin')[0], closeTo(.415415, .001));
      await at(1.35);
      expect(_slide(tester), 86);
      expect(_arm(tester), closeTo(28, .001));
      expect(_position(tester), '1:09 / 3:40');
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Keyboard seek, pointer drag, heart and directional sleeve swap',
    (tester) async {
      await tester.pumpWidget(_host(Builder(builder: _demo.builder)));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(
        tester.widget<Semantics>(_control('Unlike')).properties.toggled,
        isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(_position(tester), '1:13 / 3:40');
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(_position(tester), '3:39 / 3:40');
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(_position(tester), '0:00 / 3:40');

      final bar = tester.getRect(_control('Playback position'));
      final gesture = await tester.startGesture(
        Offset(bar.left + bar.width * .25, bar.center.dy),
      );
      await gesture.moveTo(Offset(bar.left + bar.width * .75, bar.center.dy));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_position(tester), '2:45 / 3:40');
      await tester.tap(_control('Previous track'));
      await tester.pump();
      expect(_position(tester), '0:00 / 3:40');
      expect(find.text('Soft Spring'), findsOneWidget);

      await tester.tap(_control('Next track'));
      await tester.pump();
      await _advance(tester, 110);
      final sleeve = find.byKey(const ValueKey('vinyl-sleeve-slide'));
      expect(_matrix(tester, 'vinyl-sleeve-slide')[12], closeTo(-18.9214, .15));
      expect(_opacity(tester, sleeve), closeTo(.684643, .004));
      expect(
        _opacity(tester, find.text('Soft Spring')),
        closeTo(.388889, .004),
      );
      await _advance(tester, 109);
      expect(find.text('Soft Spring'), findsOneWidget);
      await _advance(tester, 1);
      expect(find.text('Blue Hour'), findsOneWidget);
      expect(_position(tester), '0:00 / 3:14');
      await _advance(tester, 150);
      expect(_matrix(tester, 'vinyl-sleeve-slide')[12], closeTo(10.9177, .15));
      expect(_opacity(tester, sleeve), closeTo(.818039, .004));
      await tester.pumpAndSettle();
      expect(_matrix(tester, 'vinyl-sleeve-slide')[12], 0);
      expect(_control('Unlike'), findsOneWidget);

      await tester.tap(_control('Previous track'));
      await tester.pump();
      await _advance(tester, 110);
      expect(_matrix(tester, 'vinyl-sleeve-slide')[12], closeTo(18.9214, .15));
      await tester.pumpAndSettle();
      expect(find.text('Soft Spring'), findsOneWidget);
      await tester.tap(_control('Next track'));
      await tester.pump();
      await _advance(tester, 80);
      final firstExit = _matrix(tester, 'vinyl-sleeve-slide')[12];
      await tester.tap(_control('Next track'));
      await tester.pump();
      expect(_matrix(tester, 'vinyl-sleeve-slide')[12], firstExit);
      await tester.pumpAndSettle();
      expect(find.text('Paper Moon'), findsOneWidget);
      expect(_control('Unlike'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Reduced motion keeps the arm delay and auto-advance without spin',
    (tester) async {
      const tracks = [
        VinylPlayerTrack(
          title: 'First',
          subtitle: 'Artist',
          duration: Duration(seconds: 8),
          sleeveText: 'ONE',
          colorA: Color(0xffff8a65),
          colorB: Color(0xffb04fd0),
        ),
        VinylPlayerTrack(
          title: 'Second',
          subtitle: 'Artist',
          duration: Duration(seconds: 10),
          sleeveText: 'TWO',
          colorA: Color(0xff5b8cff),
          colorB: Color(0xff22c3a6),
        ),
      ];
      final changes = <int>[];
      final playback = <bool>[];
      Widget player({bool ticking = true}) => _host(
        FittedBox(
          fit: BoxFit.scaleDown,
          child: VinylRecordPlayerCard(
            tracks: tracks,
            initialPosition: const Duration(seconds: 6),
            onTrackChanged: changes.add,
            onPlayingChanged: playback.add,
          ),
        ),
        reduced: true,
        ticking: ticking,
        width: 280,
      );
      await tester.pumpWidget(player());
      await tester.tap(_control('Play'));
      await tester.pump();
      expect(playback, [true]);
      expect(_slide(tester), 86);
      expect(_arm(tester), closeTo(-8, .001));
      await _advance(tester, 349);
      expect(_arm(tester), closeTo(-8, .001));
      await _advance(tester, 1);
      expect(_arm(tester), closeTo(28, .001));
      await tester.pumpWidget(player(ticking: false));
      await tester.pump(const Duration(seconds: 5));
      expect(_position(tester), '0:06 / 0:08');
      await tester.pumpWidget(player());
      await _advance(tester, 660);
      expect(_position(tester), '0:07 / 0:08');
      expect(_matrix(tester, 'vinyl-record-spin')[0], 1);
      await _advance(tester, 1000);
      expect(find.text('Second'), findsOneWidget);
      expect(changes, [1]);
      expect(_position(tester), '0:00 / 0:10');
      await tester.tap(_control('Pause'));
      await tester.pumpAndSettle();
      expect(playback, [true, false]);
      expect(_slide(tester), 0);
      expect(_arm(tester), closeTo(-8, .001));
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
