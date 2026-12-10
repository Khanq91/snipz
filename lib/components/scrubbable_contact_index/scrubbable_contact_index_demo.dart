import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'scrubbable_contact_index.dart';

const _contacts = [
  ScrubbableContactGroup('A', ['Aaron Kim', 'Ada Park', 'Alex Han', 'Amy Lee']),
  ScrubbableContactGroup('B', ['Ben Cho', 'Bora Yun']),
  ScrubbableContactGroup('C', ['Chloe Do', 'Chris Seo']),
  ScrubbableContactGroup('D', ['Dami Ryu', 'Daniel Ra']),
  ScrubbableContactGroup('E', ['Eli Moon', 'Emma Min', 'Evan Ma']),
  ScrubbableContactGroup('G', ['Grace Park', 'Gwen Bae', 'Gyu Baek']),
  ScrubbableContactGroup('H', ['Hana Seo', 'Harin Song', 'Hugo Shin']),
  ScrubbableContactGroup('J', ['Jay Oh', 'Jia Yun', 'Jin Lee', 'June Lim']),
  ScrubbableContactGroup('K', ['Kai Jang', 'Kate Jung', 'Kevin Jo']),
  ScrubbableContactGroup('L', ['Lena Cha', 'Leo Choi']),
  ScrubbableContactGroup('M', ['Mia Koo', 'Milo Kang']),
  ScrubbableContactGroup('N', ['Nate Tae', 'Nora Tak']),
  ScrubbableContactGroup('P', ['Paul Pyo', 'Penny Pyeon']),
  ScrubbableContactGroup('S', ['Sam Han', 'Sofia Hong', 'Sora Heo']),
];

final scrubbableContactIndexDemo = ComponentDemo(
  id: 'scrubbable_contact_index',
  builder: (_) => const _Preview(),
  thumbnailBuilder: (_) => const _Preview(frozenAt: 0),
  scrubDuration: .85,
  scrubBuilder: (_, seconds) =>
      _Preview(frozenAt: seconds, sampleScrubFraction: .59),
  variants: [
    DemoVariant(
      id: 'start',
      label: 'Start of list',
      builder: (_) => const _Preview(key: ValueKey('start')),
      frozenBuilder: (_) => const _Preview(frozenAt: 0),
    ),
    DemoVariant(
      id: 'scrub',
      label: 'Scrubbing',
      builder: (_) => const _Preview(frozenAt: .42, sampleScrubFraction: .59),
      frozenBuilder: (_) =>
          const _Preview(frozenAt: .42, sampleScrubFraction: .59),
    ),
    DemoVariant(
      id: 'released',
      label: 'After release',
      builder: (_) => const _Preview(key: ValueKey('released'), group: 8),
      frozenBuilder: (_) => const _Preview(group: 8, frozenAt: 0),
    ),
    DemoVariant(
      id: 'end',
      label: 'End of list',
      builder: (_) => const _Preview(key: ValueKey('end'), group: 13),
      frozenBuilder: (_) => const _Preview(group: 13, frozenAt: 0),
    ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({
    super.key,
    this.group = 0,
    this.frozenAt,
    this.sampleScrubFraction,
  });

  final int group;
  final double? frozenAt;
  final double? sampleScrubFraction;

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
            child: ScrubbableContactIndex(
              groups: _contacts,
              initialGroup: group,
              frozenAt: frozenAt,
              sampleScrubFraction: sampleScrubFraction,
            ),
          ),
        ),
      ),
    );
  }
}
