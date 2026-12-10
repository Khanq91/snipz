import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'count_up_site_preloader.dart';

// The first run with seed 256 counts for 1.68 s, then holds for 300 ms.
const _counting = .9;
const _opening = 2.52;
const _end = 3.43;

final countUpSitePreloaderDemo = ComponentDemo(
  id: 'count_up_site_preloader',
  builder: (_) => const _StudioPreview(),
  thumbnailBuilder: (_) => const _StudioPreview(frozenAt: _counting),
  scrubBuilder: (_, time) => _StudioPreview(frozenAt: time),
  scrubDuration: _end,
  variants: [
    DemoVariant(
      id: 'live',
      label: 'Live count-up',
      builder: (_) => const _StudioPreview(key: ValueKey('live')),
      frozenBuilder: (_) => const _StudioPreview(frozenAt: _counting),
    ),
    DemoVariant(
      id: 'opening',
      label: 'Curtain opening',
      builder: (_) =>
          const _StudioPreview(key: ValueKey('opening'), frozenAt: _opening),
      frozenBuilder: (_) => const _StudioPreview(frozenAt: _opening),
    ),
    DemoVariant(
      id: 'revealed',
      label: 'Portfolio revealed',
      builder: (_) =>
          const _StudioPreview(key: ValueKey('revealed'), frozenAt: _end),
      frozenBuilder: (_) => const _StudioPreview(frozenAt: _end),
    ),
  ],
);

class _StudioPreview extends StatelessWidget {
  const _StudioPreview({super.key, this.frozenAt});

  final double? frozenAt;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xff07080d) : const Color(0xfff4f2ee),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: CountUpSitePreloader(
              brand: 'Studio Nara',
              headline: 'We build spaces\nand brands together',
              caption: 'Seoul · since 2016',
              navigationLabels: const ['Work', 'About', 'Contact'],
              frozenAt: frozenAt,
            ),
          ),
        ),
      ),
    );
  }
}
