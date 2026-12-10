import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'thumbnail_to_lightbox_zoom.dart';

const _photos = [
  LightboxZoomPhoto(
    title: 'Seongsan Peak',
    subtitle: 'Day 1, morning',
    artwork: _seongsan,
  ),
  LightboxZoomPhoto(
    title: 'Hyeopjae Beach',
    subtitle: 'Day 2, afternoon',
    artwork: _hyeopjae,
  ),
  LightboxZoomPhoto(
    title: 'Camellia trail',
    subtitle: 'Day 2, evening',
    artwork: _camellia,
  ),
  LightboxZoomPhoto(
    title: 'Hallasan ridge',
    subtitle: 'Day 3, dawn',
    artwork: _hallasan,
  ),
  LightboxZoomPhoto(
    title: 'Tangerine farm café',
    subtitle: 'Day 4, lunch',
    artwork: _tangerine,
  ),
];

Widget _seongsan(BuildContext context) => const _Landscape((
  Color(0xffffb547),
  Color(0xffff6b8b),
  Color(0xff3b2f9e),
), sunX: 210);
Widget _hyeopjae(BuildContext context) => const _Landscape((
  Color(0xff7de3f0),
  Color(0xff22c3a6),
  Color(0xff0e5e63),
), sunX: 80);
Widget _camellia(BuildContext context) => const _Landscape((
  Color(0xffff9ba8),
  Color(0xffe5484d),
  Color(0xff5b1530),
), sunX: 210);
Widget _hallasan(BuildContext context) => const _Landscape((
  Color(0xffb7a4ff),
  Color(0xff5b8cff),
  Color(0xff1a1b4a),
), sunX: 210);
Widget _tangerine(BuildContext context) => const _Landscape((
  Color(0xffffe2b8),
  Color(0xffffb547),
  Color(0xffd2702a),
), sunX: 80);

final thumbnailToLightboxZoomDemo = ComponentDemo(
  id: 'thumbnail_to_lightbox_zoom',
  builder: (_) => const _Preview(),
  thumbnailBuilder: (_) => const _Preview(interactive: false),
  variants: [
    DemoVariant(
      id: 'thumbnails',
      label: 'Thumbnails',
      builder: (_) => const _Preview(key: ValueKey('thumbnails')),
      frozenBuilder: (_) => const _Preview(interactive: false),
    ),
    DemoVariant(
      id: 'viewer',
      label: 'Photo viewer',
      builder: (_) => const _Preview(key: ValueKey('viewer'), index: 0),
      frozenBuilder: (_) => const _Preview(index: 0, interactive: false),
    ),
    DemoVariant(
      id: 'zoomed',
      label: 'Zoomed photo',
      builder: (_) =>
          const _Preview(key: ValueKey('zoomed'), index: 0, zoom: 2),
      frozenBuilder: (_) =>
          const _Preview(index: 0, zoom: 2, interactive: false),
    ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({
    super.key,
    this.index,
    this.zoom = 1,
    this.interactive = true,
  });

  final int? index;
  final double zoom;
  final bool interactive;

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
            child: ExcludeFocus(
              excluding: !interactive,
              child: IgnorePointer(
                ignoring: !interactive,
                child: ThumbnailToLightboxZoom(
                  title: 'Jeju, 4 days',
                  photos: _photos,
                  initialIndex: index,
                  initialZoom: zoom,
                  animate: interactive,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Landscape extends StatelessWidget {
  const _Landscape(this.colors, {required this.sunX});

  final (Color, Color, Color) colors;
  final double sunX;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _LandscapePainter(colors, sunX));
}

class _LandscapePainter extends CustomPainter {
  const _LandscapePainter(this.colors, this.sunX);

  final (Color, Color, Color) colors;
  final double sunX;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    const art = Rect.fromLTWH(0, 0, 300, 400);
    final scale = math.max(size.width / art.width, size.height / art.height);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(
      (size.width - art.width * scale) / 2,
      (size.height - art.height * scale) / 2,
    );
    canvas.scale(scale);
    canvas.drawRect(
      art,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.$1, colors.$2, colors.$3],
          stops: const [0, .6, 1],
        ).createShader(art),
    );
    canvas.drawCircle(
      Offset(sunX, 150),
      46,
      Paint()..color = const Color(0x8cffffff),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 270)
        ..cubicTo(70, 220, 130, 250, 190, 230)
        ..cubicTo(250, 210, 270, 210, 300, 240)
        ..lineTo(300, 400)
        ..lineTo(0, 400)
        ..close(),
      Paint()..color = colors.$3.withValues(alpha: .55),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 310)
        ..cubicTo(80, 280, 150, 320, 220, 300)
        ..cubicTo(290, 280, 290, 290, 300, 300)
        ..lineTo(300, 400)
        ..lineTo(0, 400)
        ..close(),
      Paint()..color = colors.$3.withValues(alpha: .85),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LandscapePainter oldDelegate) =>
      colors != oldDelegate.colors || sunX != oldDelegate.sunX;
}
