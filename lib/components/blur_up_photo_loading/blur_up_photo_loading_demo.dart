import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'blur_up_photo_loading.dart';

const _photos = [
  BlurUpPhoto(
    caption: 'Jeju hills',
    kilobytes: 212,
    image: CustomPaint(painter: _TripScene(0)),
  ),
  BlurUpPhoto(
    caption: 'Gangneung sea',
    kilobytes: 168,
    image: CustomPaint(painter: _TripScene(1)),
  ),
  BlurUpPhoto(
    caption: 'Seoul at night',
    kilobytes: 194,
    image: CustomPaint(painter: _TripScene(2)),
  ),
  BlurUpPhoto(
    caption: 'Seorak valley',
    kilobytes: 151,
    image: CustomPaint(painter: _TripScene(3)),
  ),
];

final blurUpPhotoLoadingDemo = ComponentDemo(
  id: 'blur_up_photo_loading',
  builder: (context) => const _Preview(),
  thumbnailBuilder: (context) => const _Preview(frozenAt: 6),
  scrubBuilder: (context, t) => _Preview(frozenAt: t),
  scrubDuration: 2.32,
  variants: [
    DemoVariant(
      id: 'normal',
      label: 'Normal network',
      builder: (context) => const _Preview(key: ValueKey('normal')),
      frozenBuilder: (context) => const _Preview(frozenAt: .2),
    ),
    DemoVariant(
      id: 'slow',
      label: 'Slow network',
      builder: (context) => const _Preview(key: ValueKey('slow'), slow: true),
      frozenBuilder: (context) => const _Preview(slow: true, frozenAt: 1.1),
    ),
    DemoVariant(
      id: 'loaded',
      label: 'Loaded',
      builder: (context) =>
          const _Preview(key: ValueKey('loaded'), frozenAt: 6),
      frozenBuilder: (context) => const _Preview(frozenAt: 6),
    ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({super.key, this.slow = false, this.frozenAt});

  final bool slow;
  final double? frozenAt;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: Color(dark ? 0xff07080d : 0xfff4f2ee),
      child: Center(
        child: IgnorePointer(
          ignoring: frozenAt != null,
          child: ExcludeFocus(
            excluding: frozenAt != null,
            child: BlurUpPhotoLoading(
              key: ValueKey(slow),
              photos: _photos,
              initialSlowNetwork: slow,
              frozenAt: frozenAt,
            ),
          ),
        ),
      ),
    );
  }
}

class _TripScene extends CustomPainter {
  const _TripScene(this.index);

  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    final viewHeight = index == 0 ? 160.0 : 100.0;
    final scale = math.max(size.width / 100, size.height / viewHeight);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(
      (size.width - 100 * scale) / 2,
      (size.height - viewHeight * scale) / 2,
    );
    canvas.scale(scale);
    switch (index) {
      case 0:
        _hills(canvas);
      case 1:
        _sea(canvas);
      case 2:
        _city(canvas);
      case 3:
        _valley(canvas);
    }
    canvas.restore();
  }

  void _hills(Canvas canvas) {
    _sky(
      canvas,
      160,
      const [Color(0xfffb923c), Color(0xfff472b6), Color(0xff7c3aed)],
      const [0, .55, 1],
    );
    canvas.drawCircle(
      const Offset(62, 62),
      15,
      Paint()..color = const Color(0xf2fef3c7),
    );
    _polygon(canvas, const Color(0xbf4c1d95), const [
      Offset(0, 104),
      Offset(22, 82),
      Offset(40, 96),
      Offset(62, 70),
      Offset(84, 92),
      Offset(100, 80),
      Offset(100, 160),
      Offset(0, 160),
    ]);
    _polygon(canvas, const Color(0xff2e1065), const [
      Offset(0, 122),
      Offset(28, 100),
      Offset(52, 116),
      Offset(76, 98),
      Offset(100, 112),
      Offset(100, 160),
      Offset(0, 160),
    ]);
    canvas.drawPath(
      Path()
        ..moveTo(0, 142)
        ..quadraticBezierTo(50, 128, 100, 140)
        ..lineTo(100, 160)
        ..lineTo(0, 160)
        ..close(),
      Paint()..color = const Color(0xff1e1b4b),
    );
  }

  void _sea(Canvas canvas) {
    _sky(canvas, 100, const [Color(0xff7dd3fc), Color(0xffe0f2fe)]);
    canvas.drawCircle(const Offset(76, 24), 9, Paint()..color = Colors.white);
    _rect(canvas, const Color(0xff0284c7), 0, 52, 100, 48);
    _waves(canvas, 60, const Color(0xff0369a1));
    _waves(canvas, 74, const Color(0xff075985));
    _polygon(canvas, Colors.white, const [
      Offset(40, 52),
      Offset(48, 30),
      Offset(48, 52),
    ]);
    _polygon(canvas, const Color(0xff7c2d12), const [
      Offset(38, 53),
      Offset(54, 53),
      Offset(51, 57),
      Offset(41, 57),
    ]);
  }

  void _city(Canvas canvas) {
    _rect(canvas, const Color(0xff0f172a), 0, 0, 100, 100);
    canvas.drawCircle(
      const Offset(80, 18),
      6,
      Paint()..color = const Color(0xfffde68a),
    );
    const buildings = [
      (4.0, 44.0, 18.0),
      (24.0, 30.0, 16.0),
      (42.0, 50.0, 20.0),
      (64.0, 36.0, 14.0),
      (80.0, 56.0, 18.0),
    ];
    for (final (x, y, width) in buildings) {
      _rect(canvas, const Color(0xff1e293b), x, y, width, 100 - y);
    }
    const windows = [
      Offset(8, 50),
      Offset(14, 58),
      Offset(28, 36),
      Offset(34, 46),
      Offset(28, 60),
      Offset(47, 56),
      Offset(54, 66),
      Offset(68, 42),
      Offset(72, 54),
      Offset(85, 62),
      Offset(90, 72),
    ];
    for (final window in windows) {
      _rect(canvas, const Color(0xfffbbf24), window.dx, window.dy, 3, 3);
    }
    _rect(canvas, const Color(0x801d4ed8), 0, 88, 100, 12);
  }

  void _valley(Canvas canvas) {
    _sky(canvas, 100, const [Color(0xffbbf7d0), Color(0xfff0fdf4)]);
    _polygon(canvas, const Color(0xff15803d), const [
      Offset(0, 50),
      Offset(18, 26),
      Offset(34, 44),
      Offset(54, 18),
      Offset(76, 42),
      Offset(100, 28),
      Offset(100, 100),
      Offset(0, 100),
    ]);
    canvas.drawPath(
      Path()
        ..moveTo(0, 62)
        ..quadraticBezierTo(30, 44, 58, 58)
        ..quadraticBezierTo(86, 72, 100, 52)
        ..lineTo(100, 100)
        ..lineTo(0, 100)
        ..close(),
      Paint()..color = const Color(0xff166534),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 76)
        ..quadraticBezierTo(40, 68, 100, 76)
        ..lineTo(100, 100)
        ..lineTo(0, 100)
        ..close(),
      Paint()..color = const Color(0xff38bdf8),
    );
    final ripples = Paint()
      ..color = const Color(0xffe0f2fe)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(8, 84), const Offset(38, 84), ripples);
    canvas.drawLine(const Offset(50, 90), const Offset(86, 90), ripples);
  }

  void _sky(
    Canvas canvas,
    double height,
    List<Color> colors, [
    List<double>? stops,
  ]) {
    final bounds = Rect.fromLTWH(0, 0, 100, height);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
          stops: stops,
        ).createShader(bounds),
    );
  }

  void _rect(
    Canvas canvas,
    Color color,
    double x,
    double y,
    double w,
    double h,
  ) => canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = color);

  void _polygon(Canvas canvas, Color color, List<Offset> points) =>
      canvas.drawPath(Path()..addPolygon(points, true), Paint()..color = color);

  void _waves(Canvas canvas, double y, Color color) => canvas.drawPath(
    Path()
      ..moveTo(0, y)
      ..quadraticBezierTo(12, y - 4, 25, y)
      ..quadraticBezierTo(38, y + 4, 50, y)
      ..quadraticBezierTo(62, y - 4, 75, y)
      ..quadraticBezierTo(88, y + 4, 100, y)
      ..lineTo(100, 100)
      ..lineTo(0, 100)
      ..close(),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_TripScene oldDelegate) => oldDelegate.index != index;
}
