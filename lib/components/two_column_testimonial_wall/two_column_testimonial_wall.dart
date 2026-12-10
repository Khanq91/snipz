// Lucian UX/UI Prompt #207 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#207
/// Two-column testimonial wall. Copy this file into another Flutter project.
/// Origin: adapted from Lucian Labs. Deps: Flutter only. Flutter: 3.44.5.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class WallTestimonial {
  const WallTestimonial({
    required this.name,
    required this.role,
    required this.highlight,
    this.before = '',
    this.after = '',
    this.avatarColor = const Color(0xff6366f1),
  });
  final String name;
  final String role;
  final String before;
  final String highlight;
  final String after;
  final Color avatarColor;
}

class TwoColumnTestimonialWall extends StatefulWidget {
  const TwoColumnTestimonialWall({
    super.key,
    required this.reviews,
    required this.rating,
    required this.reviewCount,
    this.heading = 'Loved by teams',
    this.animate = true,
    this.frozenAt,
  }) : assert(reviews.length >= 2),
       assert(frozenAt == null || frozenAt >= 0);

  final List<WallTestimonial> reviews;
  final String heading;
  final String rating;
  final String reviewCount;
  final bool animate;
  final double? frozenAt;

  @override
  State<TwoColumnTestimonialWall> createState() => _WallState();
}

class _WallState extends State<TwoColumnTestimonialWall>
    with SingleTickerProviderStateMixin {
  final _seconds = [ValueNotifier(0.0), ValueNotifier(0.0)];
  final _hover = [false, false];
  late final Ticker _ticker = createTicker(_tick);
  Duration? _last;
  bool _reduced = false;

  bool get _static => _reduced || !widget.animate;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    TickerMode.valuesOf(context);
    _last = null;
    _sync();
  }

  @override
  void didUpdateWidget(TwoColumnTestimonialWall oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final run = !_static && widget.frozenAt == null && _hover.contains(false);
    if (run && !_ticker.isActive) {
      _last = null;
      _ticker.start();
    } else if (!run && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _tick(Duration elapsed) {
    final dt = _last == null
        ? 0.0
        : math.min(64000, (elapsed - _last!).inMicroseconds) / 1000000;
    _last = elapsed;
    for (var i = 0; i < 2; i++) {
      if (!_hover[i]) _seconds[i].value += dt;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    for (final time in _seconds) {
      time.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _WallColors(
      Theme.of(context).brightness == Brightness.dark,
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 300,
        height: 480,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(color: palette.line, spreadRadius: 1),
              BoxShadow(
                color: palette.shadow,
                offset: const Offset(0, 30),
                blurRadius: 60,
                spreadRadius: -36,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: Stack(
              children: [
                Positioned(
                  top: 26,
                  left: 20,
                  right: 20,
                  child: Column(
                    children: [
                      Text(
                        widget.heading,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -.7,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const ExcludeSemantics(
                            child: CustomPaint(
                              size: Size(40, 12),
                              painter: _Stars(),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            widget.rating,
                            style: TextStyle(
                              color: palette.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              widget.reviewCount,
                              style: TextStyle(
                                color: palette.secondary,
                                fontSize: 11,
                                letterSpacing: -.11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 88,
                  left: 12,
                  right: 12,
                  bottom: 0,
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (rect) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black,
                        Colors.black,
                        Colors.transparent,
                      ],
                      stops: [0, .14, .82, 1],
                    ).createShader(rect),
                    child: _static && widget.frozenAt == null
                        ? SingleChildScrollView(
                            child: _columns(palette, scrolling: true),
                          )
                        : _columns(palette),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _columns(_WallColors colors, {bool scrolling = false}) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: _column(0, colors, scrolling)),
      const SizedBox(width: 9),
      Expanded(child: _column(1, colors, scrolling)),
    ],
  );

  Widget _column(int index, _WallColors colors, bool scrolling) {
    Widget cards() => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 9,
      children: [
        for (var i = index; i < widget.reviews.length; i += 2)
          _ReviewCard(
            review: widget.reviews[i],
            colors: colors,
            animate: !_static,
          ),
      ],
    );
    if (scrolling) return cards();
    void hover(bool value) {
      _hover[index] = value;
      _sync();
    }

    return MouseRegion(
      onEnter: (_) => hover(true),
      onExit: (_) => hover(false),
      child: Flow(
        delegate: _ReviewFlow(
          seconds: _seconds[index],
          fixed: widget.frozenAt,
          reverse: index == 1,
        ),
        children: [
          cards(),
          for (
            var copy = 1;
            copy <
                2 +
                    (392 / (72 * ((widget.reviews.length + 1 - index) ~/ 2)))
                        .ceil();
            copy++
          )
            ExcludeSemantics(child: cards()),
        ],
      ),
    );
  }
}

class _ReviewFlow extends FlowDelegate {
  _ReviewFlow({
    required this.seconds,
    required this.fixed,
    required this.reverse,
  }) : super(repaint: seconds);
  final ValueNotifier<double> seconds;
  final double? fixed;
  final bool reverse;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tightFor(width: constraints.maxWidth);

  @override
  void paintChildren(FlowPaintingContext context) {
    final height = context.getChildSize(0)!.height + 9;
    final elapsed = fixed ?? seconds.value;
    final phase = (elapsed / (reverse ? 30 : 24)) % 1;
    final offset = -height * (reverse ? 1 - phase : phase);
    for (var i = 0; i < context.childCount; i++) {
      final top = offset + i * height;
      if (top >= context.size.height) break;
      context.paintChild(i, transform: Matrix4.translationValues(0, top, 0));
    }
  }

  @override
  bool shouldRepaint(_ReviewFlow oldDelegate) =>
      fixed != oldDelegate.fixed ||
      reverse != oldDelegate.reverse ||
      seconds != oldDelegate.seconds;
}

class _Stars extends CustomPainter {
  const _Stars();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xfff59e0b);
    for (var i = 0; i < 5; i++) {
      final center = Offset((i + .5) * size.width / 5, size.height / 2);
      final path = Path();
      for (var point = 0; point < 10; point++) {
        final angle = point * math.pi / 5 - math.pi / 2;
        final radius = point.isEven ? 4.5 : 1.9;
        final at = center + Offset(math.cos(angle), math.sin(angle)) * radius;
        if (point == 0) {
          path.moveTo(at.dx, at.dy);
        } else {
          path.lineTo(at.dx, at.dy);
        }
      }
      canvas.drawPath(path..close(), paint);
    }
  }

  @override
  bool shouldRepaint(_Stars oldDelegate) => false;
}

class _ReviewCard extends StatefulWidget {
  const _ReviewCard({
    required this.review,
    required this.colors,
    required this.animate,
  });
  final WallTestimonial review;
  final _WallColors colors;
  final bool animate;
  @override
  State<_ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<_ReviewCard> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    final r = widget.review;
    final style = DefaultTextStyle.of(context).style.copyWith(
      fontSize: 11,
      letterSpacing: -.11,
      height: 1.5,
      color: c.secondary,
      fontWeight: FontWeight.w600,
    );
    final span = TextSpan(
      style: style,
      children: [
        TextSpan(text: r.before),
        TextSpan(
          text: r.highlight,
          style: TextStyle(color: c.ink, fontWeight: FontWeight.w800),
        ),
        TextSpan(text: r.after),
      ],
    );
    final duration = widget.animate
        ? const Duration(milliseconds: 300)
        : Duration.zero;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _hover ? 1 : 0),
        duration: duration,
        curve: const Cubic(.3, 1.4, .5, 1),
        builder: (context, t, child) => Transform.translate(
          offset: Offset(0, -3 * t),
          child: Transform.scale(scale: 1 + .02 * t, child: child),
        ),
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.ease,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.line),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: _hover ? c.surface : c.card,
            boxShadow: _hover
                ? [
                    BoxShadow(
                      color: c.shadow,
                      offset: const Offset(0, 14),
                      blurRadius: 26,
                      spreadRadius: -14,
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(
                child: CustomPaint(size: Size(40, 12), painter: _Stars()),
              ),
              const SizedBox(height: 5),
              CustomPaint(
                painter: _Highlight(
                  span,
                  r.before.length,
                  r.highlight.length,
                  Directionality.of(context),
                  MediaQuery.textScalerOf(context),
                ),
                child: Text.rich(span, textAlign: TextAlign.start),
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: r.avatarColor,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        r.name.characters.firstOrNull ?? '',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.name,
                          style: TextStyle(
                            color: c.ink,
                            fontSize: 10.5,
                            height: 1.2,
                            letterSpacing: -.105,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          r.role,
                          style: TextStyle(
                            color: c.muted,
                            fontSize: 9,
                            height: 1.2,
                            letterSpacing: -.09,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Highlight extends CustomPainter {
  const _Highlight(
    this.text,
    this.start,
    this.length,
    this.direction,
    this.scaler,
  );
  final TextSpan text;
  final int start, length;
  final TextDirection direction;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final painter = TextPainter(
      text: text,
      textDirection: direction,
      textScaler: scaler,
    )..layout(maxWidth: size.width);
    final paint = Paint()..color = const Color(0x73facc15);
    for (final box in painter.getBoxesForSelection(
      TextSelection(baseOffset: start, extentOffset: start + length),
    )) {
      canvas.drawRect(
        Rect.fromLTRB(
          box.left,
          box.top + (box.bottom - box.top) * .55,
          box.right,
          box.bottom,
        ),
        paint,
      );
    }
    painter.dispose();
  }

  @override
  bool shouldRepaint(_Highlight oldDelegate) =>
      text != oldDelegate.text ||
      start != oldDelegate.start ||
      length != oldDelegate.length ||
      direction != oldDelegate.direction ||
      scaler != oldDelegate.scaler;
}

class _WallColors {
  const _WallColors(this.dark);
  final bool dark;
  Color get surface => dark ? const Color(0xff13141c) : Colors.white;
  Color get card => dark ? const Color(0xff1a1b25) : const Color(0xfff5f3ef);
  Color get ink => dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
  Color get secondary =>
      dark ? ink.withValues(alpha: .68) : const Color(0xff57535f);
  Color get muted =>
      dark ? ink.withValues(alpha: .42) : const Color(0xff8e8a97);
  Color get line => dark ? const Color(0x14ffffff) : const Color(0x1716151b);
  Color get shadow => dark ? const Color(0xb8000000) : const Color(0x4d281e50);
}
