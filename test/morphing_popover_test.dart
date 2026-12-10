import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snipz/components/morphing_popover/morphing_popover.dart';
import 'package:snipz/registry.dart';

const _actions = [
  MorphingPopoverAction(
    label: 'New document',
    confirmation: 'Document created',
    glyph: MorphingPopoverGlyph.document,
  ),
  MorphingPopoverAction(
    label: 'New folder',
    confirmation: 'Folder created',
    glyph: MorphingPopoverGlyph.folder,
  ),
  MorphingPopoverAction(
    label: 'Upload files',
    confirmation: 'Files uploaded',
    glyph: MorphingPopoverGlyph.upload,
  ),
  MorphingPopoverAction(
    label: 'From a template',
    confirmation: 'Template opened',
    glyph: MorphingPopoverGlyph.template,
  ),
];

Widget _host({
  bool reduce = false,
  Brightness brightness = Brightness.light,
  VoidCallback? onFolder,
  Widget? child,
}) => MaterialApp(
  theme: ThemeData(brightness: brightness),
  home: Builder(
    builder: (context) => Scaffold(
      body: MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
        child: Center(
          child: SizedBox(
            width: 280,
            height: 352,
            child:
                child ??
                Column(
                  children: [
                    MorphingPopover(
                      actions: [
                        _actions.first,
                        MorphingPopoverAction(
                          label: _actions[1].label,
                          confirmation: _actions[1].confirmation,
                          glyph: _actions[1].glyph,
                          onSelected: onFolder,
                        ),
                        ..._actions.skip(2),
                      ],
                    ),
                    TextButton(onPressed: () {}, child: const Text('Outside')),
                  ],
                ),
          ),
        ),
      ),
    ),
  ),
);

Finder _surface() => find.descendant(
  of: find.byType(MorphingPopover),
  matching: find.byWidgetPredicate((widget) {
    final decoration = widget is DecoratedBox ? widget.decoration : null;
    return decoration is BoxDecoration && decoration.boxShadow?.length == 3;
  }),
);

double _rowOpacity(WidgetTester tester, String label) => tester
    .widget<Opacity>(
      find.ancestor(of: find.text(label), matching: find.byType(Opacity)).first,
    )
    .opacity;

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
}

void main() {
  testWidgets('morphs one surface and staggers the menu at 45 ms', (
    tester,
  ) async {
    await tester.pumpWidget(_host());
    expect(tester.getSize(_surface()).height, 44);
    await tester.tap(find.text('New'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    expect(_rowOpacity(tester, 'New document'), 0);
    await tester.pump(const Duration(milliseconds: 2));
    expect(_rowOpacity(tester, 'New document'), greaterThan(0));
    expect(_rowOpacity(tester, 'New folder'), 0);
    await tester.pump(const Duration(milliseconds: 44));
    expect(_rowOpacity(tester, 'New folder'), greaterThan(0));
    expect(_rowOpacity(tester, 'Upload files'), 0);
    await tester.pump(const Duration(milliseconds: 94));
    expect(_rowOpacity(tester, 'Upload files'), greaterThan(0));
    expect(_rowOpacity(tester, 'From a template'), greaterThan(0));
    expect(tester.getSize(_surface()).width, greaterThan(236));
    await tester.pumpAndSettle();
    expect(tester.getSize(_surface()), const Size(236, 228));
    await tester.tap(find.text('Outside'));
    await tester.pumpAndSettle();
    expect(find.text('New document'), findsNothing);
    expect(tester.getSize(_surface()).height, 44);
  });

  testWidgets('keyboard navigation, confirmation and return to the trigger', (
    tester,
  ) async {
    var selections = 0;
    await tester.pumpWidget(_host(onFolder: () => selections++));
    await _key(tester, LogicalKeyboardKey.tab);
    await _key(tester, LogicalKeyboardKey.arrowDown);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump();
    await _key(tester, LogicalKeyboardKey.arrowUp);
    await _key(tester, LogicalKeyboardKey.home);
    await _key(tester, LogicalKeyboardKey.end);
    await _key(tester, LogicalKeyboardKey.arrowDown);
    await _key(tester, LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    final folder = tester.getSemantics(find.bySemanticsLabel('New folder'));
    expect(folder.getSemanticsData().role, ui.SemanticsRole.menuItem);
    expect(
      folder.getSemanticsData().flagsCollection.isFocused,
      ui.Tristate.isTrue,
    );
    await _key(tester, LogicalKeyboardKey.enter);
    expect(selections, 1);
    await tester.pump(const Duration(milliseconds: 419));
    expect(find.text('New'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('Folder created'), findsOneWidget);
    final trigger = tester.getSemantics(
      find.bySemanticsLabel('Folder created'),
    );
    expect(
      trigger.getSemanticsData().flagsCollection.isFocused,
      ui.Tristate.isTrue,
    );
    await tester.pump(const Duration(milliseconds: 1739));
    expect(find.text('Folder created'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('New'), findsOneWidget);
    await tester.pumpAndSettle();

    await _key(tester, LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    await _key(tester, LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('New document'), findsNothing);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('New'))
          .getSemanticsData()
          .flagsCollection
          .isFocused,
      ui.Tristate.isTrue,
    );

    await _key(tester, LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await _key(tester, LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(find.text('New document'), findsNothing);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Outside'))
          .getSemanticsData()
          .flagsCollection
          .isFocused,
      ui.Tristate.isTrue,
    );
  });

  testWidgets(
    'reduced motion snaps the surface and holds feedback for 1400 ms',
    (tester) async {
      await tester.pumpWidget(_host(reduce: true, brightness: Brightness.dark));
      await _key(tester, LogicalKeyboardKey.tab);
      await _key(tester, LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(tester.getSize(_surface()), const Size(236, 228));
      await _key(tester, LogicalKeyboardKey.end);
      await _key(tester, LogicalKeyboardKey.space);
      expect(tester.getSize(_surface()).height, 44);
      expect(find.text('Template opened'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1399));
      expect(find.text('Template opened'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('New'), findsOneWidget);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets('Gallery demo has a narrow ${brightness.name} viewport', (
      tester,
    ) async {
      final demo = componentRegistry['morphing_popover']!;
      final variant = demo.variants.singleWhere(
        (variant) => variant.id == 'open',
      );
      await tester.pumpWidget(
        _host(
          brightness: brightness,
          child: Builder(builder: variant.builder),
        ),
      );
      expect(tester.getSize(_surface()), const Size(236, 228));
      final surface =
          tester.widget<DecoratedBox>(_surface()).decoration as BoxDecoration;
      expect(
        surface.color,
        brightness == Brightness.dark ? const Color(0xff1a1b25) : Colors.white,
      );
      expect(find.text('From a template'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
