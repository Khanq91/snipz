import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'type_the_name_delete_confirmation.dart';

final typeTheNameDeleteConfirmationDemo = ComponentDemo(
  id: 'type_the_name_delete_confirmation',
  builder: (_) => const _Preview(),
  thumbnailBuilder: (_) => const _Preview(animate: false),
  scrubDuration: 6.45,
  scrubBuilder: (_, seconds) => _Preview(frozenAt: seconds),
  variants: [
    DemoVariant(
      id: 'settings',
      label: 'Settings',
      builder: (_) => const _Preview(key: ValueKey('settings')),
      frozenBuilder: (_) => const _Preview(animate: false),
    ),
    DemoVariant(
      id: 'confirm',
      label: 'Confirm',
      builder: (_) => const _Preview(key: ValueKey('confirm'), open: true),
      frozenBuilder: (_) => const _Preview(open: true, frozenAt: 0),
    ),
    DemoVariant(
      id: 'name-match',
      label: 'Name matches',
      builder: (_) => const _Preview(
        key: ValueKey('name-match'),
        open: true,
        input: 'my-landing',
      ),
      frozenBuilder: (_) =>
          const _Preview(open: true, input: 'my-landing', frozenAt: 0),
    ),
    DemoVariant(
      id: 'shatter',
      label: 'Fragments',
      builder: (_) => const _Preview(frozenAt: .48),
      frozenBuilder: (_) => const _Preview(frozenAt: .48),
    ),
    DemoVariant(
      id: 'undo',
      label: 'Undo available',
      builder: (_) => const _Preview(frozenAt: 2),
      frozenBuilder: (_) => const _Preview(frozenAt: 2),
    ),
    DemoVariant(
      id: 'expired',
      label: 'Undo expired',
      builder: (_) => const _Preview(frozenAt: 6.45),
      frozenBuilder: (_) => const _Preview(frozenAt: 6.45),
    ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({
    super.key,
    this.open = false,
    this.input = '',
    this.animate = true,
    this.frozenAt,
  });

  final bool open;
  final String input;
  final bool animate;
  final double? frozenAt;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xff07080d) : const Color(0xfff4f2ee),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: TypeTheNameDeleteConfirmation(
              key: ValueKey((open, frozenAt != null)),
              projectName: 'my-landing',
              projectDetails: 'Deployed 3 min ago · 12k visits',
              initiallyOpen: open,
              initialInput: input,
              animate: animate,
              frozenAt: frozenAt,
            ),
          ),
        ),
      ),
    );
  }
}
