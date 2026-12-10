import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'collapsing_large_title.dart';

const _mail = [
  CollapsingTitleMail(
    sender: 'Design team',
    subject: 'Sharing the Friday review deck',
    time: '9:12 AM',
    unread: true,
  ),
  CollapsingTitleMail(
    sender: 'Bank alerts',
    subject: 'This month’s card statement',
    time: '8:40 AM',
    unread: true,
  ),
  CollapsingTitleMail(
    sender: 'Jiyun',
    subject: 'Free this weekend?',
    time: 'Yesterday',
    unread: true,
  ),
  CollapsingTitleMail(
    sender: 'Bookstore',
    subject: 'Your book order has shipped',
    time: 'Yesterday',
  ),
  CollapsingTitleMail(
    sender: 'Minho',
    subject: 'I tidied up the minutes',
    time: 'Tuesday',
  ),
  CollapsingTitleMail(
    sender: 'Yoga studio',
    subject: 'Next week’s class schedule',
    time: 'Tuesday',
  ),
  CollapsingTitleMail(
    sender: 'Sua',
    subject: 'Sending the photos!',
    time: 'Monday',
  ),
  CollapsingTitleMail(
    sender: 'Airline',
    subject: 'Your boarding pass is ready',
    time: 'Monday',
  ),
  CollapsingTitleMail(
    sender: 'Newsletter',
    subject: '5 reads for this week',
    time: 'Sunday',
  ),
];

final collapsingLargeTitleDemo = ComponentDemo(
  id: 'collapsing_large_title',
  builder: (_) => const _Preview(),
  thumbnailBuilder: (_) => const _Preview(frozenAt: 0),
  scrubDuration: 1,
  scrubBuilder: (_, seconds) => _Preview(frozenAt: seconds),
  variants: [
    DemoVariant(
      id: 'expanded',
      label: 'Expanded',
      builder: (_) => const _Preview(key: ValueKey('expanded')),
      frozenBuilder: (_) => const _Preview(frozenAt: 0),
    ),
    DemoVariant(
      id: 'fading',
      label: 'Search fading',
      builder: (_) => const _Preview(key: ValueKey('fading'), offset: 22),
      frozenBuilder: (_) => const _Preview(offset: 22, frozenAt: 0),
    ),
    DemoVariant(
      id: 'handoff',
      label: 'Title handoff',
      builder: (_) => const _Preview(key: ValueKey('handoff'), offset: 35),
      frozenBuilder: (_) => const _Preview(offset: 35, frozenAt: 0),
    ),
    DemoVariant(
      id: 'collapsed',
      label: 'Collapsed',
      builder: (_) => const _Preview(key: ValueKey('collapsed'), offset: 64),
      frozenBuilder: (_) => const _Preview(offset: 64, frozenAt: 0),
    ),
    DemoVariant(
      id: 'overscroll',
      label: 'Pull down',
      builder: (_) => const _Preview(offset: -36, frozenAt: 0),
      frozenBuilder: (_) => const _Preview(offset: -36, frozenAt: 0),
    ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({super.key, this.offset = 0, this.frozenAt});

  final double offset;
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
            child: CollapsingLargeTitle(
              messages: _mail,
              initialScrollOffset: offset,
              frozenAt: frozenAt,
            ),
          ),
        ),
      ),
    );
  }
}
