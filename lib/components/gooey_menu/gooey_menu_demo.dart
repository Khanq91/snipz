import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'gooey_menu.dart';

Widget _preview(BuildContext context, {bool open = false, bool live = true}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return ColoredBox(
    color: dark ? const Color(0xff07080d) : const Color(0xfff4f2ee),
    child: Center(
      child: ExcludeFocus(
        excluding: !live,
        child: IgnorePointer(
          ignoring: !live,
          child: GooeyMenu(initiallyOpen: open, animate: live),
        ),
      ),
    ),
  );
}

final gooeyMenuDemo = ComponentDemo(
  id: 'gooey_menu',
  builder: _preview,
  thumbnailBuilder: (context) => _preview(context, open: true, live: false),
  variants: [
    DemoVariant(id: 'closed', label: 'Closed', builder: _preview),
    DemoVariant(
      id: 'open',
      label: 'Open',
      builder: (context) => KeyedSubtree(
        key: const ValueKey('open'),
        child: _preview(context, open: true),
      ),
      frozenBuilder: (context) => _preview(context, open: true, live: false),
    ),
  ],
);
