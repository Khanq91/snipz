import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/wallpaper_studio/wallpaper_studio.dart';
import 'package:snipz/registry.dart';

const picker = MethodChannel('snipz/wallpaper_studio');

Widget _frame(Widget child) => MaterialApp(
  home: Scaffold(
    body: Center(child: SizedBox(width: 340, height: 460, child: child)),
  ),
);

void main() {
  test('eight presets have distinct labels and palettes', () {
    final presets = WallpaperStudioPreset.values;
    expect(presets, hasLength(8));
    expect(presets.map((preset) => preset.label).toSet(), hasLength(8));
    expect(presets.map((preset) => preset.accent).toSet(), hasLength(8));
  });

  testWidgets('Gallery demo switches presets and all three previews', (
    tester,
  ) async {
    final demo = componentRegistry['wallpaper_studio']!;
    await tester.pumpWidget(_frame(Builder(builder: demo.builder)));
    WallpaperStudio preview() => tester.widget(find.byType(WallpaperStudio));

    expect(preview().mode, WallpaperStudioMode.wallpaper);
    await tester.tap(find.text('Rêu'));
    await tester.pump();
    expect(preview().preset, WallpaperStudioPreset.moss);

    await tester.tap(find.text('Chat mẫu'));
    await tester.pump();
    expect(preview().mode, WallpaperStudioMode.chat);
    expect(find.text('Được! Mình thích bảng màu này.'), findsOneWidget);

    await tester.tap(find.text('Component mẫu'));
    await tester.pump();
    expect(preview().mode, WallpaperStudioMode.components);
    await tester.tap(find.widgetWithText(FilledButton, 'Lưu mẫu'));
    await tester.pump();
    expect(find.widgetWithText(FilledButton, 'Đã lưu'), findsOneWidget);

    await tester.tap(find.text('Chỉ đổi nền'));
    await tester.pump();
    expect(preview().mode, WallpaperStudioMode.wallpaper);
    expect(find.text('Bảng ý tưởng'), findsNothing);
  });

  testWidgets('import, recreation and reset preserve the preset', (
    tester,
  ) async {
    final file = await tester.runAsync(() async {
      final folder = await Directory.systemTemp.createTemp(
        'snipz-wallpaper-test-',
      );
      addTearDown(() => folder.delete(recursive: true));
      return File('${folder.path}/preview.png').writeAsBytes(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aKioAAAAASUVORK5CYII=',
        ),
      );
    });
    String? selected;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(picker, (call) async {
      switch (call.method) {
        case 'current':
          return selected;
        case 'pick':
          return selected = file!.absolute.path;
        case 'remove':
          selected = null;
          return null;
        default:
          throw MissingPluginException(call.method);
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(picker, null));

    final demo = componentRegistry['wallpaper_studio']!;
    await tester.pumpWidget(_frame(Builder(builder: demo.builder)));
    await tester.pump();
    await tester.tap(find.text('Rêu'));
    await tester.tap(find.text('Nhập ảnh nền'));
    await tester.pump();
    await tester.pump();
    var studio = tester.widget<WallpaperStudio>(find.byType(WallpaperStudio));
    expect((studio.image as FileImage).file.path, file!.absolute.path);
    expect(studio.preset, WallpaperStudioPreset.moss);

    final firstImageKey = studio.key;
    await tester.tap(find.text('Đổi ảnh nền'));
    await tester.pump();
    await tester.pump();
    studio = tester.widget<WallpaperStudio>(find.byType(WallpaperStudio));
    expect((studio.image as FileImage).file.path, file.absolute.path);
    expect(studio.key, isNot(firstImageKey));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_frame(Builder(builder: demo.builder)));
    await tester.pump();
    expect(
      tester.widget<WallpaperStudio>(find.byType(WallpaperStudio)).image,
      isA<FileImage>(),
    );

    await tester.tap(find.byTooltip('Dùng lại nền preset'));
    await tester.pump();
    await tester.pump();
    studio = tester.widget<WallpaperStudio>(find.byType(WallpaperStudio));
    expect(studio.image, isNull);
    expect(selected, isNull);
  });
}
