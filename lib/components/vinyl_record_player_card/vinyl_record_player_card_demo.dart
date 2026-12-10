import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'vinyl_record_player_card.dart';

const _tracks = [
  VinylPlayerTrack(
    title: 'Soft Spring',
    subtitle: 'Lumen · 2026',
    duration: Duration(seconds: 220),
    sleeveText: 'SOFT\nSPRING',
    colorA: Color(0xffff8a65),
    colorB: Color(0xffb04fd0),
  ),
  VinylPlayerTrack(
    title: 'Blue Hour',
    subtitle: 'Sola · 2025',
    duration: Duration(seconds: 194),
    sleeveText: 'BLUE\nHOUR',
    colorA: Color(0xff5b8cff),
    colorB: Color(0xff22c3a6),
  ),
  VinylPlayerTrack(
    title: 'Paper Moon',
    subtitle: 'Haru · 2026',
    duration: Duration(seconds: 251),
    sleeveText: 'PAPER\nMOON',
    colorA: Color(0xffffc24b),
    colorB: Color(0xffe5484d),
  ),
];

final vinylRecordPlayerCardDemo = ComponentDemo(
  id: 'vinyl_record_player_card',
  builder: (_) => const _Preview(),
  thumbnailBuilder: (_) => const _Preview(playing: true, frozenAt: 1.35),
  scrubBuilder: (_, time) => _Preview(playing: true, frozenAt: time),
  scrubDuration: 2.2,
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
      frozenBuilder: (_) => const _Preview(playing: true, frozenAt: 1.35),
    ),
    DemoVariant(
      id: 'blue-hour',
      label: 'Blue Hour',
      builder: (_) =>
          const _Preview(key: ValueKey('blue-hour'), track: 1, playing: true),
      frozenBuilder: (_) =>
          const _Preview(track: 1, playing: true, frozenAt: 1.35),
    ),
    DemoVariant(
      id: 'liked',
      label: 'Liked',
      builder: (_) => const _Preview(key: ValueKey('liked'), liked: true),
      frozenBuilder: (_) => const _Preview(liked: true, frozenAt: 0),
    ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({
    super.key,
    this.track = 0,
    this.playing = false,
    this.liked = false,
    this.frozenAt,
  });

  final int track;
  final bool playing;
  final bool liked;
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
            child: VinylRecordPlayerCard(
              tracks: _tracks,
              initialTrack: track,
              initialPosition: track == 0
                  ? const Duration(seconds: 68)
                  : Duration.zero,
              initialPlaying: playing,
              initialLiked: liked,
              frozenAt: frozenAt,
            ),
          ),
        ),
      ),
    );
  }
}
