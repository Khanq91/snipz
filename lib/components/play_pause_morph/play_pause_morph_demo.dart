import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'play_pause_morph.dart';

final playPauseMorphDemo = ComponentDemo(
  id: 'play_pause_morph',
  builder: (_) => const _Preview(),
  thumbnailBuilder: (_) => const _Preview(frozenAt: 0),
  scrubBuilder: (_, time) => _Preview(playing: true, frozenAt: time),
  scrubDuration: 2.4,
  variants: [
    DemoVariant(
      id: 'paused',
      label: 'Paused',
      builder: (_) => const _Preview(key: ValueKey('paused')),
      frozenBuilder: (_) => const _Preview(frozenAt: 0),
    ),
    DemoVariant(
      id: 'playing',
      label: 'Playing',
      builder: (_) => const _Preview(key: ValueKey('playing'), playing: true),
      frozenBuilder: (_) => const _Preview(playing: true, frozenAt: 1.2),
    ),
    DemoVariant(
      id: 'morphing',
      label: 'Mid-morph',
      builder: (_) => const _Preview(
        key: ValueKey('morphing'),
        playing: true,
        frozenAt: .105,
      ),
      frozenBuilder: (_) => const _Preview(playing: true, frozenAt: .105),
    ),
    DemoVariant(
      id: 'seeked',
      label: 'After seeking',
      builder: (_) => const _Preview(key: ValueKey('seeked'), position: 165),
      frozenBuilder: (_) => const _Preview(position: 165, frozenAt: 0),
    ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({
    super.key,
    this.playing = false,
    this.position = 72,
    this.frozenAt,
  });

  final bool playing;
  final int position;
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
            child: PlayPauseMorph(
              title: 'Midnight Drive',
              subtitle: 'Lumen · Synthwave',
              initialPosition: Duration(seconds: position),
              initialPlaying: playing,
              frozenAt: frozenAt,
            ),
          ),
        ),
      ),
    );
  }
}
