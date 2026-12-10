import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'liquid_wave_onboarding.dart';

const _pages = [
  LiquidOnboardingPage(
    title: 'Start calmly',
    description: 'Begin with ten minutes a day to catch your breath.',
    color: Color(0xff5f3dc4),
    illustration: CustomPaint(painter: _OnboardingArt(0)),
  ),
  LiquidOnboardingPage(
    title: 'Watch it add up',
    description: 'Look back on your mood and sleep at a glance.',
    color: Color(0xff0c8599),
    illustration: CustomPaint(painter: _OnboardingArt(1)),
  ),
  LiquidOnboardingPage(
    title: 'Keep going together',
    description: 'Share small goals with friends and cheer each other on.',
    color: Color(0xffe8590c),
    illustration: CustomPaint(painter: _OnboardingArt(2)),
  ),
];

final liquidWaveOnboardingDemo = ComponentDemo(
  id: 'liquid_wave_onboarding',
  builder: (_) => const _Preview(),
  thumbnailBuilder: (_) => const _Preview(interactive: false),
  scrubBuilder: (_, time) => _Preview(frozenAt: time),
  scrubDuration: 1.92,
  variants: [
    for (final (index, id) in ['calm', 'insights', 'together'].indexed)
      DemoVariant(
        id: id,
        label: _pages[index].title,
        builder: (_) => _Preview(key: ValueKey(id), page: index),
        frozenBuilder: (_) => _Preview(page: index, interactive: false),
      ),
    DemoVariant(
      id: 'rising-wave',
      label: 'Rising wave',
      builder: (_) =>
          const _Preview(key: ValueKey('rising-wave'), frozenAt: .6),
      frozenBuilder: (_) => const _Preview(frozenAt: .6),
    ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({
    super.key,
    this.page = 0,
    this.interactive = true,
    this.frozenAt,
  });

  final int page;
  final bool interactive;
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
            child: ExcludeFocus(
              excluding: !interactive,
              child: IgnorePointer(
                ignoring: !interactive,
                child: LiquidWaveOnboarding(
                  pages: _pages,
                  initialPage: page,
                  animate: interactive,
                  frozenAt: frozenAt,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingArt extends CustomPainter {
  const _OnboardingArt(this.page);

  final int page;

  static const _shapes = [
    [
      Rect.fromLTWH(60, 60, 50, 50),
      Rect.fromLTWH(20, 30, 24, 24),
      Rect.fromLTWH(118, 110, 30, 30),
    ],
    [
      Rect.fromLTWH(20, 100, 26, 50),
      Rect.fromLTWH(56, 70, 26, 80),
      Rect.fromLTWH(92, 40, 26, 110),
      Rect.fromLTWH(128, 86, 26, 64),
    ],
    [
      Rect.fromLTWH(30, 50, 60, 60),
      Rect.fromLTWH(80, 50, 60, 60),
      Rect.fromLTWH(62, 112, 46, 46),
    ],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 170, size.height / 170);
    final paint = Paint();
    for (final (index, rect) in _shapes[page].indexed) {
      paint.color = Colors.white.withValues(alpha: .9 * (1 - index * .2));
      if (page == 1) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(10)),
          paint,
        );
      } else {
        canvas.drawOval(rect, paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OnboardingArt oldDelegate) => page != oldDelegate.page;
}
