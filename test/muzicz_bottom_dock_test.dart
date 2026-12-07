import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:snipz/components/muzicz_bottom_dock/muzicz_bottom_dock.dart';
import 'package:snipz/components/muzicz_bottom_dock/muzicz_bottom_dock_demo.dart';
import 'package:snipz/core/index_loader.dart';
import 'package:snipz/features/detail/preview_stage.dart';

final _navigation = find.byKey(const ValueKey('muzicz-navigation-row'));
final _slot = find.byKey(const ValueKey('muzicz-player-slot'));
final _selectedTrack = find.byKey(const ValueKey('muzicz-current-track'));
final _swipe = find.byKey(const ValueKey('muzicz-demo-track-swipe'));
final _version = find.byKey(const ValueKey('muzicz-version-dropdown'));
final _surface = find.byKey(const ValueKey('muzicz-surface-dropdown'));

Finder _sampleTrack(int index) =>
    find.byKey(ValueKey('muzicz-sample-track-$index'));

String? _trackTitle(WidgetTester tester) =>
    tester.widget<Text>(_selectedTrack).data;

double _scale(WidgetTester tester, String key) =>
    tester.widget<Transform>(find.byKey(ValueKey(key))).transform.entry(0, 0);

Future<void> _openDemo(WidgetTester tester, {bool reduced = false}) async {
  tester.view.physicalSize = const Size(390, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final index = (await tester.runAsync(
    () => IndexLoader(rootBundle.loadString).loadIndex(),
  ))!;
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: PreviewStage(
              meta: index.components.singleWhere(
                (item) => item.id == 'muzicz_bottom_dock',
              ),
              demo: muziczBottomDockDemo,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _settleGesture(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 550));
  await tester.pump();
}

void main() {
  testWidgets('Gallery preview combines both tab, surface and theme modes', (
    tester,
  ) async {
    await _openDemo(tester);

    expect(find.text('Sample tracks'), findsOneWidget);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Sample tracks'), findsOneWidget);
    expect(find.text('Close mini player'), findsOneWidget);
    await tester.tap(find.byTooltip('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Close mini player'), findsNothing);

    await tester.tap(_version);
    await tester.pumpAndSettle();
    expect(find.text('Current dock + 2137976'), findsOneWidget);
    await tester.tap(find.text('Muzicz main').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    expect(find.text('Close mini player'), findsOneWidget);
    expect(_sampleTrack(0), findsNothing);
    await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Library'));
      await tester.pumpAndSettle();
      await tester.tap(_sampleTrack(1));
      await _settleGesture(tester);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();

    expect(find.byType(GlassCard), findsNothing);
    await tester.tap(_surface);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Liquid Glass').last);
    await tester.pumpAndSettle();
    final glass = find.byKey(const ValueKey('muzicz-liquid-glass-dock'));
    expect(tester.widget<GlassCard>(glass).quality, GlassQuality.premium);
    expect(tester.widget<GlassCard>(glass).settings!.lightIntensity, .25);

    await tester.tap(find.byTooltip('Switch to dark'));
    await tester.pumpAndSettle();
    expect(tester.widget<GlassCard>(glass).settings!.lightIntensity, .52);
      expect(_trackTitle(tester), 'Low Tide');
      expect(tester.getSize(_slot).height, MuziczBottomDock.playerHeight);
    await tester.tap(_surface);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Normal').last);
    await tester.pumpAndSettle();
    expect(find.byType(GlassCard), findsNothing);
    expect(Theme.of(tester.element(_navigation)).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'selecting, swiping, reopening and closing the player drive the dock',
    (tester) async {
      await _openDemo(tester);
      final settledBottom = tester.getBottomLeft(_navigation).dy;

      await tester.tap(_sampleTrack(0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.getSize(_slot).height,
        lessThan(MuziczBottomDock.playerHeight),
      );
      expect(tester.getBottomLeft(_navigation).dy, closeTo(settledBottom, .01));
      await _settleGesture(tester);
      expect(tester.getSize(_slot).height, MuziczBottomDock.playerHeight);
      expect(_trackTitle(tester), 'Afterglow');

      final short = await tester.startGesture(tester.getCenter(_swipe));
      await short.moveBy(const Offset(-22, 0));
      await short.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 120));
      expect(_scale(tester, 'muzicz-dock-interaction'), lessThan(1));
      await tester.pump(const Duration(milliseconds: 200));
      await short.up();
      await _settleGesture(tester);
      expect(_trackTitle(tester), 'Afterglow');

      await tester.drag(_swipe, const Offset(-130, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));
      await _settleGesture(tester);
      expect(_trackTitle(tester), 'Low Tide');
      expect(_scale(tester, 'muzicz-dock-interaction'), 1);

      await tester.tap(find.byTooltip('Close player'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      await tester.tap(_sampleTrack(2));
      await _settleGesture(tester);
      expect(_trackTitle(tester), 'Northbound');
      expect(tester.getSize(_slot).height, MuziczBottomDock.playerHeight);

      await tester.tap(find.byTooltip('Close player'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      expect(_scale(tester, 'muzicz-dock-collapse'), lessThan(1));
      await tester.pumpAndSettle();
      expect(_slot, findsNothing);
      expect(tester.getBottomLeft(_navigation).dy, closeTo(settledBottom, .01));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the player expands inside the preview and returns to the same dock',
    (tester) async {
      await _openDemo(tester);
      await tester.tap(_sampleTrack(0));
      await _settleGesture(tester);

      final drag = await tester.startGesture(tester.getCenter(_swipe));
      await drag.moveBy(const Offset(0, -20));
      await drag.moveBy(const Offset(0, -130));
      await tester.pump();
      await drag.up();
      await _settleGesture(tester);
      expect(find.text('Now playing'), findsOneWidget);
      await tester.tap(find.byTooltip('Next track'));
      await tester.pump();
      expect(find.text('Low Tide'), findsOneWidget);

      await tester.tap(find.byTooltip('Back to dock'));
      await _settleGesture(tester);
      expect(find.text('Now playing'), findsNothing);
      expect(_trackTitle(tester), 'Low Tide');

      await tester.tap(_selectedTrack);
      await _settleGesture(tester);
      expect(find.text('Now playing'), findsOneWidget);
      await tester.drag(find.text('Now playing'), const Offset(0, 240));
      await _settleGesture(tester);
      expect(_trackTitle(tester), 'Low Tide');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('reduced motion settles dock and tab changes immediately', (
    tester,
  ) async {
    await _openDemo(tester, reduced: true);
    await tester.tap(_sampleTrack(0));
    await tester.pump();
    expect(tester.getSize(_slot).height, MuziczBottomDock.playerHeight);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    expect(find.text('Sample tracks'), findsNothing);
    expect(_scale(tester, 'muzicz-dock-interaction'), 1);
    await tester.tap(find.byTooltip('Close player'));
    await tester.pump();
    expect(_slot, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
