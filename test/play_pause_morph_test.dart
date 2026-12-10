import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/play_pause_morph/play_pause_morph.dart';
import 'package:snipz/registry.dart';

final _demo = componentRegistry['play_pause_morph']!;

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
        child: SizedBox(width: width, height: 350, child: child),
      ),
    ),
  ),
);

Finder _semantics(String label) => find.byWidgetPredicate(
  (widget) => widget is Semantics && widget.properties.label == label,
);

String? _position(WidgetTester tester) =>
    tester.widget<Semantics>(_semantics('Playback position')).properties.value;

class _Pixels {
  const _Pixels(this.bytes, this.width, this.height);

  final ByteData bytes;
  final int width;
  final int height;

  int red(int x, int y) => bytes.getUint8((y * width + x) * 4);
  int green(int x, int y) => bytes.getUint8((y * width + x) * 4 + 1);
  int alpha(int x, int y) => bytes.getUint8((y * width + x) * 4 + 3);

  List<int> get middleRow => [
    for (var x = 0; x < width; x++) alpha(x, height ~/ 2),
  ];

  int barX(int index) => (index * (width + 3) / 44 + 1).round();

  double barHeight(int index) {
    var opacity = 0;
    for (var y = 0; y < height; y++) {
      opacity += alpha(barX(index), y);
    }
    return opacity / 255;
  }

  int get activeBars => [
    for (var index = 0; index < 44; index++)
      if (red(barX(index), 20) - green(barX(index), 20) > 40) index,
  ].length;
}

Future<_Pixels> _pixels(WidgetTester tester, String part) async {
  final finder = find.byKey(ValueKey('play-pause-$part'));
  final size = tester.getSize(finder);
  final painter = tester.widget<CustomPaint>(finder).painter!;
  return (await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder), size);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(size.width.round(), size.height.round());
    final bytes = await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    final pixels = _Pixels(bytes!, image.width, image.height);
    image.dispose();
    picture.dispose();
    return pixels;
  }))!;
}

Future<void> _advance(WidgetTester tester, int ms) async {
  while (ms > 16) {
    await tester.pump(const Duration(milliseconds: 16));
    ms -= 16;
  }
  await tester.pump(Duration(milliseconds: ms));
}

void main() {
  testWidgets('Frozen samples match the reference morph, pulse and equalizer', (
    tester,
  ) async {
    Future<void> at(double time) => tester.pumpWidget(
      _host(Builder(builder: (context) => _demo.scrubBuilder!(context, time))),
    );
    await tester.pumpWidget(_host(Builder(builder: _demo.thumbnailBuilder!)));
    final baseline = await _pixels(tester, 'wave');
    final play = (await _pixels(tester, 'glyph')).middleRow;
    expect(baseline.activeBars, 14);
    expect((await _pixels(tester, 'ring')).alpha(80, 80), 0);

    await at(.105);
    final middle = (await _pixels(tester, 'glyph')).middleRow;
    expect(middle, isNot(play));
    expect(middle[23], 0);
    final initialPulse = await _pixels(tester, 'ring');
    expect(initialPulse.alpha(80, 80) / 255, closeTo(.370373, .005));
    final movingWave = await _pixels(tester, 'wave');
    expect(movingWave.barHeight(0), baseline.barHeight(0));
    expect(
      movingWave.barHeight(4) / baseline.barHeight(4),
      closeTo(1.0294, .035),
    );

    await at(.270);
    final overshoot = (await _pixels(tester, 'glyph')).middleRow;
    await at(.420);
    final pause = (await _pixels(tester, 'glyph')).middleRow;
    expect(overshoot[20], lessThan(pause[20]));
    expect(pause, isNot(middle));
    await at(1.2);
    expect(_position(tester), '1 min 13 s');
    final steady = await _pixels(tester, 'wave');
    expect(steady.activeBars, 15);
    expect(steady.barHeight(4) / baseline.barHeight(4), closeTo(.820464, .035));
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Keyboard reversal, waveform fade, and pointer seek stay in sync',
    (tester) async {
      final changes = <bool>[];
      final seeks = <Duration>[];
      await tester.pumpWidget(
        _host(
          PlayPauseMorph(
            title: 'Midnight Drive',
            subtitle: 'Lumen · Synthwave',
            initialPosition: const Duration(seconds: 72),
            onPlayingChanged: changes.add,
            onSeek: seeks.add,
          ),
        ),
      );
      final play = (await _pixels(tester, 'glyph')).middleRow;
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await _advance(tester, 105);
      final movingShape = (await _pixels(tester, 'glyph')).middleRow;
      expect(movingShape, isNot(play));
      expect(
        tester.widget<Semantics>(_semantics('Pause')).properties.toggled,
        isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect((await _pixels(tester, 'glyph')).middleRow, movingShape);
      expect((await _pixels(tester, 'ring')).alpha(80, 80), 0);
      await _advance(tester, 420);
      expect((await _pixels(tester, 'glyph')).middleRow, play);
      expect(changes, [true, false]);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(_position(tester), '0 min 0 s');
      expect((await _pixels(tester, 'ring')).red(8, 80), lessThan(40));
      expect((await _pixels(tester, 'wave')).alpha(1, 20), 0);
      await _advance(tester, 100);
      expect((await _pixels(tester, 'wave')).alpha(1, 20), closeTo(39, 1));
      await _advance(tester, 150);
      expect((await _pixels(tester, 'wave')).alpha(1, 20), 43);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(_position(tester), '0 min 5 s');
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(_position(tester), '3 min 39 s');

      final wave = tester.getRect(_semantics('Playback position'));
      final drag = await tester.startGesture(
        Offset(wave.left + wave.width * .25, wave.center.dy),
      );
      await drag.moveTo(Offset(wave.left + wave.width * .75, wave.center.dy));
      await drag.up();
      await tester.pumpAndSettle();
      expect(_position(tester), '2 min 45 s');
      expect((await _pixels(tester, 'wave')).activeBars, 33);
      final ring = await _pixels(tester, 'ring');
      expect(ring.red(8, 80), greaterThan(100));
      expect(ring.red(29, 29), lessThan(40));
      expect(seeks, [
        Duration.zero,
        const Duration(seconds: 5),
        const Duration(seconds: 219),
        const Duration(seconds: 165),
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Dark narrow reduced motion leaves the playback loop and TickerMode working',
    (tester) async {
      Widget player({bool ticking = true}) => _host(
        Builder(builder: _demo.builder),
        reduced: true,
        ticking: ticking,
        width: 280,
      );
      await tester.pumpWidget(player());
      final restHeight = (await _pixels(tester, 'wave')).barHeight(4);
      final play = (await _pixels(tester, 'glyph')).middleRow;
      await tester.tap(_semantics('Play'));
      await tester.pump();
      final pause = (await _pixels(tester, 'glyph')).middleRow;
      expect(pause, isNot(play));
      expect(pause[23], 0);
      expect((await _pixels(tester, 'ring')).alpha(80, 80), 0);
      expect((await _pixels(tester, 'wave')).barHeight(4), restHeight);
      await tester.tap(_semantics('Playback position'));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      await _advance(tester, 500);
      expect(_position(tester), '3 min 39 s');
      await tester.pumpWidget(player(ticking: false));
      await tester.pump(const Duration(seconds: 5));
      expect(_position(tester), '3 min 39 s');
      await tester.pumpWidget(player());
      await _advance(tester, 540);
      expect(_position(tester), '0 min 0 s');
      expect(_semantics('Pause'), findsOneWidget);
      await tester.tap(_semantics('Pause'));
      await tester.pumpAndSettle();
      expect((await _pixels(tester, 'glyph')).middleRow, play);
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
