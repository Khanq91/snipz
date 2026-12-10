import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'morphing_popover.dart';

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

final morphingPopoverDemo = ComponentDemo(
  id: 'morphing_popover',
  builder: (context) => const _Preview(key: ValueKey('closed')),
  thumbnailBuilder: (context) => const _Preview(open: true, interactive: false),
  variants: [
    DemoVariant(
      id: 'closed',
      label: 'Closed',
      builder: (context) => const _Preview(key: ValueKey('closed')),
      frozenBuilder: (context) => const _Preview(interactive: false),
    ),
    DemoVariant(
      id: 'open',
      label: 'Open',
      builder: (context) => const _Preview(key: ValueKey('open'), open: true),
      frozenBuilder: (context) =>
          const _Preview(open: true, interactive: false),
    ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({super.key, this.open = false, this.interactive = true});

  final bool open;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xff07080d) : const Color(0xfff4f2ee),
      child: Center(
        child: LayoutBuilder(
          builder: (context, constraints) => FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: math.min(340, constraints.maxWidth),
              child: IgnorePointer(
                ignoring: !interactive,
                child: ExcludeFocus(
                  excluding: !interactive,
                  child: MorphingPopover(
                    actions: _actions,
                    initiallyOpen: open,
                    animate: interactive,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
