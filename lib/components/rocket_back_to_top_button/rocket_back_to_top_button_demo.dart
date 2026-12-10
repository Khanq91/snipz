import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'rocket_back_to_top_button.dart';

const _readingOffset = 180.0;

final rocketBackToTopButtonDemo = ComponentDemo(
  id: 'rocket_back_to_top_button',
  builder: (_) => const _Preview(),
  thumbnailBuilder: (_) =>
      const _Preview(offset: _readingOffset, interactive: false),
  variants: [
    DemoVariant(
      id: 'article',
      label: 'Article',
      builder: (_) => const _Preview(key: ValueKey('article')),
      frozenBuilder: (_) => const _Preview(interactive: false),
    ),
    DemoVariant(
      id: 'progress',
      label: 'Reading progress',
      builder: (_) =>
          const _Preview(key: ValueKey('progress'), offset: _readingOffset),
      frozenBuilder: (_) =>
          const _Preview(offset: _readingOffset, interactive: false),
    ),
  ],
  scrubDuration: 1.1,
  scrubBuilder: (_, t) => _Preview(
    key: ValueKey(t),
    offset: _readingOffset,
    frozenAt: t,
    interactive: false,
  ),
);

class _Preview extends StatelessWidget {
  const _Preview({
    super.key,
    this.offset = 0,
    this.frozenAt,
    this.interactive = true,
  });

  final double offset;
  final double? frozenAt;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xff07080d) : const Color(0xfff4f2ee),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: ExcludeFocus(
            excluding: !interactive,
            child: IgnorePointer(
              ignoring: !interactive,
              child: RocketBackToTopButton(
                initialScrollOffset: offset,
                animate: interactive,
                frozenAt: frozenAt,
                child: const _Article(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Article extends StatelessWidget {
  const _Article();

  static const _paragraphs = [
    'Pick one tiny thing to do at the same time every day. A glass of water, one page of a book, a single stretch is enough.',
    'For the first week, focus only on not skipping it rather than on results. Once you keep a log, you will hate leaving a gap.',
    'In the second week, grow it just a little. One page becomes two, one glass becomes two.',
    'After a month, your body remembers the habit before your willpower does. That is the time to add one more.',
    'What matters is not starting big. Start small and it lasts.',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final base = theme.textTheme.bodyMedium!;
    final paragraphStyle = base.copyWith(
      color: dark ? const Color(0xadf4f0e8) : const Color(0xff57535f),
      fontSize: 14.5,
      fontWeight: FontWeight.w400,
      height: 1.75,
      letterSpacing: -.145,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'How small habits add up',
            style: base.copyWith(
              color: dark ? const Color(0xfff4f0e8) : const Color(0xff16151b),
              fontSize: 22,
              fontWeight: FontWeight.w900,
              height: 30 / 22,
              letterSpacing: -.88,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '4 min read',
          style: base.copyWith(
            color: dark ? const Color(0x6bf4f0e8) : const Color(0xff8e8a97),
            fontSize: 12,
            fontWeight: FontWeight.w700,
            height: 14 / 12,
            letterSpacing: -.12,
          ),
        ),
        const SizedBox(height: 14),
        for (final (index, paragraph) in _paragraphs.indexed) ...[
          Text(paragraph, style: paragraphStyle),
          const SizedBox(height: 14),
          if (index == 1) ...[
            const SizedBox(
              width: double.infinity,
              height: 110,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xffffe3e3), Color(0xffe5dbff)],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
        ],
      ],
    );
  }
}
