import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/liquid_voice/liquid_voice.dart';
import 'package:snipz/components/theme_switch/theme_switch.dart';

void main() {
  for (final effect in SwitchEffect.values) {
    testWidgets(
      '${effect.name} covers controls and commits once in both directions',
      (tester) async {
        final capture = GlobalKey();
        final changes = <LiquidTheme>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox(
                width: 360,
                height: 320,
                child: RepaintBoundary(
                  key: capture,
                  child: ThemeSwitchWidget(
                    defaultEffect: effect,
                    onThemeChange: changes.add,
                  ),
                ),
              ),
            ),
          ),
        );
        final scene = find.byType(ThemeSwitchWidget);
        final center = tester.getCenter(scene);
        Color colorAtWidth(double width) {
          final container = tester
              .widgetList<Container>(
                find.descendant(of: scene, matching: find.byType(Container)),
              )
              .firstWhere(
                (c) =>
                    c.constraints?.minWidth == width &&
                    c.decoration is BoxDecoration,
              );
          return (container.decoration! as BoxDecoration).color!;
        }

        for (final next in [LiquidTheme.dark, LiquidTheme.light]) {
          final count = changes.length;
          final palette = ThemeColors.of(next);
          await tester.tapAt(center);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 32));
          await tester.tapAt(center);
          expect(changes.length, count);
          bool sceneWasCovered = false;
          bool buttonCovered = false;
          bool coveredBeforeCommit = false;
          for (int i = 0; i < 450; i++) {
            await tester.pump(const Duration(milliseconds: 16));
            if (i % 4 == 0 || changes.length > count) {
              final fraction = (await tester.runAsync(() async {
                final boundary =
                    capture.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary;
                final image = await boundary.toImage(pixelRatio: 0.25);
                try {
                  final bytes = (await image.toByteData())!;
                  final bg = Color(palette.bg);
                  var matches = 0, samples = 0;
                  // Sample the scene away from the foreground controls and rounded corners.
                  for (int y = 6; y < image.height - 6; y += 3) {
                    for (int x = 6; x < image.width - 6; x += 3) {
                      if ((y - image.height / 2).abs() < 9 &&
                          (x - image.width / 2).abs() < 9) {
                        continue;
                      }
                      if (y > image.height - 18) continue;
                      final offset = (y * image.width + x) * 4;
                      if ((bytes.getUint8(offset) - (bg.r * 255).round())
                                  .abs() <
                              5 &&
                          (bytes.getUint8(offset + 2) - (bg.b * 255).round())
                                  .abs() <
                              5) {
                        matches++;
                      }
                      samples++;
                    }
                  }
                  return matches / samples;
                } finally {
                  image.dispose();
                }
              }))!;
              if (sceneWasCovered) expect(fraction, greaterThan(0.94));
              sceneWasCovered |= fraction > 0.98;
            }
            final covered = colorAtWidth(54) == Color(palette.btn);
            if (buttonCovered) expect(covered, isTrue);
            buttonCovered = covered;
            if (covered && changes.length == count) coveredBeforeCommit = true;
            if (changes.length > count) break;
          }
          expect(sceneWasCovered, isTrue);
          expect(coveredBeforeCommit, isTrue);
          expect(changes.skip(count), [next]);
          expect(colorAtWidth(double.infinity), Color(palette.bg));
          if (effect == SwitchEffect.rain) {
            await tester.tapAt(center);
            await tester.pump(const Duration(milliseconds: 16));
            expect(changes.length, count + 1);
          }
          for (int i = 0; i < 35; i++) {
            await tester.pump(const Duration(milliseconds: 16));
            expect(colorAtWidth(double.infinity), Color(palette.bg));
          }
          expect(tester.takeException(), isNull);
        }
      },
    );
  }

  testWidgets('frozen Liquid Voice renders a shaded sky and a settled mic', (
    tester,
  ) async {
    const asset = 'lib/components/liquid_voice/liquid_voice.frag';
    await tester.runAsync(() => ui.FragmentProgram.fromAsset(asset));
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: const SizedBox(
              width: 320,
              child: LiquidVoiceWidget(animate: false),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final colors = await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      try {
        final data = (await image.toByteData())!;
        int rgb(int x, int y) => data.getUint32((y * image.width + x) * 4) >> 8;
        return [rgb(30, 40), rgb(280, 140), rgb(170, 102)];
      } finally {
        image.dispose();
      }
    });
    expect(colors![0], isNot(colors[1]));
    expect(colors[2], 0x060606);
  });

  testWidgets('Liquid Voice accepts the center tap, cancel, send and stop', (
    tester,
  ) async {
    var sends = 0, cancels = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 320,
            child: LiquidVoiceWidget(
              onSend: (_) => sends++,
              onCancel: () => cancels++,
            ),
          ),
        ),
      ),
    );
    final center = tester.getCenter(find.byType(LiquidVoiceWidget));
    Future<void> frames(int count) async {
      for (int i = 0; i < count; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    await frames(60);
    await tester.tapAt(center);
    await frames(45);
    await tester.tapAt(center - const Offset(104, 0));
    expect(cancels, 1);
    await frames(55);
    await tester.tapAt(center);
    await frames(45);
    await tester.tapAt(center + const Offset(102, 0));
    expect(sends, 1);
    await frames(40);
    await tester.tapAt(center + const Offset(102, 0));
    expect(cancels, 2);
    await frames(220);
    await tester.tapAt(center);
    await frames(45);
    await tester.tapAt(center + const Offset(102, 0));
    await frames(300);
    await tester.tapAt(center);
    await frames(45);
    await tester.tapAt(center - const Offset(104, 0));
    expect(sends, 2);
    expect(cancels, 3);
    await frames(40);
    expect(tester.takeException(), isNull);
  });
}
