import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'day_night_toggle.dart';

final dayNightToggleDemo = ComponentDemo(
  id: 'day_night_toggle',
  builder: (context) => const _Preview(),
  thumbnailBuilder: (context) => _still(night: false),
  variants: [
    DemoVariant(
      id: 'day',
      label: 'Day',
      builder: (context) => const _Preview(key: ValueKey('day')),
      frozenBuilder: (context) => _still(night: false),
    ),
    DemoVariant(
      id: 'night',
      label: 'Night',
      builder: (context) => const _Preview(key: ValueKey('night'), night: true),
      frozenBuilder: (context) => _still(night: true),
    ),
  ],
);

Widget _still({required bool night}) => Center(
  child: Padding(
    padding: const EdgeInsets.all(8),
    child: DayNightToggle(value: night, onChanged: null, frozenAt: 0),
  ),
);

class _Preview extends StatefulWidget {
  const _Preview({super.key, this.night = false});

  final bool night;

  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  late bool _night = widget.night;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: DayNightToggle(
        value: _night,
        onChanged: (night) => setState(() => _night = night),
      ),
    ),
  );
}
