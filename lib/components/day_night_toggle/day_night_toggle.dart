// Lucian UX/UI Prompt #447 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#447
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// A controlled Dark mode switch with the day and night scenes inside it.
class DayNightToggle extends StatefulWidget {
  const DayNightToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel = 'Dark mode',
    this.animate = true,
    this.frozenAt,
  }) : assert(
         frozenAt == null || (frozenAt >= 0 && frozenAt < double.infinity),
       );

  /// True shows the moon and stars.
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;
  final bool animate;

  /// Shows the settled scene with its ambient motion sampled at these seconds.
  final double? frozenAt;

  @override
  State<DayNightToggle> createState() => _DayNightToggleState();
}

class _DayNightToggleState extends State<DayNightToggle>
    with TickerProviderStateMixin {
  late final AnimationController _transition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
    value: 1,
  );
  late final AnimationController _press = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );
  final ValueNotifier<double> _ambientSeconds = ValueNotifier(0);
  late final Ticker _ambientTicker = createTicker(_advanceAmbient);
  late final Listenable _repaint = Listenable.merge([
    _transition,
    _press,
    _ambientSeconds,
  ]);

  _SwitchFrame _from = _SwitchFrame.day;
  Duration? _previousTick;
  bool _reduceMotion = false;
  bool _showFocus = false;

  bool get _playsMotion =>
      widget.animate && widget.frozenAt == null && !_reduceMotion;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _syncMotion();
  }

  @override
  void didUpdateWidget(DayNightToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _playsMotion) {
      _from = _sample(oldWidget.value);
      _transition.forward(from: 0);
    }
    if (oldWidget.onChanged != null && widget.onChanged == null) {
      _press.value = 1;
    }
    _syncMotion();
  }

  void _syncMotion() {
    if (_playsMotion) {
      if (!_ambientTicker.isActive) _ambientTicker.start();
    } else {
      _ambientTicker.stop();
      _previousTick = null;
      _ambientSeconds.value = 0;
      _transition.value = 1;
      _press.value = 1;
    }
  }

  void _advanceAmbient(Duration elapsed) {
    final Duration? previous = _previousTick;
    _previousTick = elapsed;
    if (previous == null) return;
    // Cap suspended time when the viewer unmutes tickers or the app resumes.
    final int micros = math.min((elapsed - previous).inMicroseconds, 64000);
    _ambientSeconds.value += micros / Duration.microsecondsPerSecond;
  }

  _SwitchFrame _sample(bool night) {
    final _SwitchFrame target = night ? _SwitchFrame.night : _SwitchFrame.day;
    if (_transition.value == 1) return target;
    return _from.toward(target, _transition.value * 750, night: night);
  }

  void _setPressed(bool pressed) {
    if (!_playsMotion) return;
    _press.animateTo(
      pressed ? 0.97 : 1,
      duration: const Duration(milliseconds: 450),
      curve: _spring,
    );
  }

  void _toggle() => widget.onChanged?.call(!widget.value);

  @override
  void dispose() {
    _ambientTicker.dispose();
    _ambientSeconds.dispose();
    _press.dispose();
    _transition.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.onChanged != null;
    final Color? focusColor = enabled && _showFocus
        ? Theme.of(context).colorScheme.primary
        : null;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Semantics(
        label: widget.semanticLabel,
        enabled: enabled,
        toggled: widget.value,
        onTap: enabled ? _toggle : null,
        child: FocusableActionDetector(
          enabled: enabled,
          mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
          onShowFocusHighlight: (show) => setState(() => _showFocus = show),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                _toggle();
                return null;
              },
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: enabled ? _toggle : null,
            onTapCancel: enabled ? () => _setPressed(false) : null,
            child: Listener(
              onPointerDown: enabled
                  ? (event) {
                      if (event.buttons & kPrimaryButton != 0) {
                        _setPressed(true);
                      }
                    }
                  : null,
              onPointerUp: enabled ? (_) => _setPressed(false) : null,
              onPointerCancel: enabled ? (_) => _setPressed(false) : null,
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _repaint,
                  builder: (context, _) => CustomPaint(
                    size: const Size(176, 74),
                    painter: _ScenePainter(
                      frame: _sample(widget.value),
                      ambient: _AmbientFrame.sample(
                        widget.frozenAt ?? _ambientSeconds.value,
                        still:
                            _reduceMotion ||
                            (!widget.animate && widget.frozenAt == null),
                      ),
                      pressScale: _press.value,
                      focusColor: focusColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const Cubic _spring = Cubic(0.34, 1.45, 0.64, 1);
const Cubic _ease = Cubic(0.2, 0.8, 0.2, 1);

typedef _CraterFrame = ({double opacity, double scale});

/// Each CSS property keeps its own curve, duration and delay. Sampling the
/// current frame as the starting point also keeps rapid reversals continuous.
class _SwitchFrame {
  const _SwitchFrame({
    required this.knob,
    required this.sky,
    required this.stars,
    required this.starSlide,
    required this.cloudSlide,
    required this.moon,
    required this.craters,
  });

  final double knob;
  final double sky;
  final double stars;
  final double starSlide;
  final double cloudSlide;
  final double moon;
  final List<_CraterFrame> craters;

  static const _hidden = (opacity: 0.0, scale: 0.0);
  static const _shown = (opacity: 1.0, scale: 1.0);
  static const day = _SwitchFrame(
    knob: 0,
    sky: 0,
    stars: 0,
    starSlide: 0,
    cloudSlide: 0,
    moon: 0,
    craters: [_hidden, _hidden, _hidden],
  );
  static const night = _SwitchFrame(
    knob: 1,
    sky: 1,
    stars: 1,
    starSlide: 1,
    cloudSlide: 1,
    moon: 1,
    craters: [_shown, _shown, _shown],
  );

  _SwitchFrame toward(_SwitchFrame target, double ms, {required bool night}) {
    double tween(
      double from,
      double to,
      int duration, {
      int delay = 0,
      Curve curve = Curves.ease,
    }) {
      final double t = ((ms - delay) / duration).clamp(0.0, 1.0);
      return ui.lerpDouble(from, to, curve.transform(t))!;
    }

    final int starDelay = night ? 150 : 0;
    return _SwitchFrame(
      knob: tween(knob, target.knob, 750, curve: _spring),
      sky: tween(sky, target.sky, 600),
      stars: tween(stars, target.stars, 400, delay: starDelay),
      starSlide: tween(
        starSlide,
        target.starSlide,
        600,
        delay: starDelay,
        curve: _ease,
      ),
      cloudSlide: tween(
        cloudSlide,
        target.cloudSlide,
        600,
        delay: night ? 0 : 50,
        curve: _ease,
      ),
      moon: tween(moon, target.moon, 450, delay: 100),
      craters: List.generate(3, (index) {
        final _CraterFrame from = craters[index];
        final _CraterFrame to = target.craters[index];
        final int delay = night ? 250 : index * 60;
        return (
          opacity: tween(from.opacity, to.opacity, 300, delay: delay),
          scale: tween(from.scale, to.scale, 500, delay: delay, curve: _spring),
        );
      }),
    );
  }
}

class _AmbientFrame {
  const _AmbientFrame(this.backCloudX, this.frontCloudX, this.twinkle);

  final double backCloudX;
  final double frontCloudX;
  final List<double> twinkle;

  static const steady = _AmbientFrame(0, 0, [0, 0, 0, 0, 0, 0, 0, 0, 0]);

  factory _AmbientFrame.sample(double seconds, {required bool still}) {
    if (still) return steady;

    double easeAlternate(double fraction) {
      final double phase = fraction % 2;
      return Curves.easeInOut.transform(phase <= 1 ? phase : 2 - phase);
    }

    return _AmbientFrame(
      -5 * easeAlternate(seconds / 7),
      -5 * easeAlternate(seconds / 5.5),
      List.generate(9, (index) {
        final int child = index + 1;
        final double delay = child % 3 == 0 ? 1.6 : (child.isEven ? 0.8 : 0);
        return easeAlternate((seconds + delay) / 1.2);
      }),
    );
  }
}

typedef _Disc = ({double x, double y, double radius});

class _ScenePainter extends CustomPainter {
  const _ScenePainter({
    required this.frame,
    required this.ambient,
    required this.pressScale,
    required this.focusColor,
  });

  final _SwitchFrame frame;
  final _AmbientFrame ambient;
  final double pressScale;
  final Color? focusColor;

  static const _track = RRect.fromLTRBXY(0, 0, 176, 74, 37, 37);
  static const _thumb = RRect.fromLTRBXY(0, 0, 62, 62, 31, 31);
  static const _thumbCenter = Offset(31, 31);
  static const _daySky = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF3E97EC), Color(0xFF86C8FF)],
  );
  static const _nightSky = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF151840), Color(0xFF2C3170)],
  );
  static const _backClouds = <_Disc>[
    (x: 34, y: 46, radius: 18),
    (x: 58, y: 36, radius: 20),
    (x: 86, y: 40, radius: 18),
    (x: 110, y: 28, radius: 21),
    (x: 132, y: 40, radius: 18),
  ];
  static const _frontClouds = <_Disc>[
    (x: 22, y: 60, radius: 16),
    (x: 46, y: 52, radius: 18),
    (x: 74, y: 56, radius: 18),
    (x: 98, y: 46, radius: 19),
    (x: 124, y: 54, radius: 19),
  ];
  static const _starDots = <_Disc>[
    (x: 7, y: 31, radius: 1.3),
    (x: 50, y: 42, radius: 1.1),
    (x: 68, y: 10, radius: 1.3),
    (x: 36, y: 51, radius: 1),
    (x: 76, y: 38, radius: 1),
  ];
  static const _craters = <_Disc>[
    (x: 22, y: 24, radius: 6.5),
    (x: 40, y: 38, radius: 8),
    (x: 39, y: 18, radius: 3.6),
  ];
  static final _starPaths = [
    _star(14, 14, 5),
    _star(42, 10, 4),
    _star(28, 35, 4),
    _star(60, 26, 3),
  ];

  static Path _star(double x, double y, double r) => Path()
    ..moveTo(x, y - r)
    ..quadraticBezierTo(x, y, x + r, y)
    ..quadraticBezierTo(x, y, x, y + r)
    ..quadraticBezierTo(x, y, x - r, y)
    ..quadraticBezierTo(x, y, x, y - r)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final Rect bounds = _track.outerRect;
    canvas.save();
    canvas.translate(bounds.center.dx, bounds.center.dy);
    canvas.scale(pressScale);
    canvas.translate(-bounds.center.dx, -bounds.center.dy);

    final Paint paint = Paint();
    canvas.drawRRect(
      _track.deflate(14).shift(const Offset(0, 10)),
      paint
        ..color = const Color.fromRGBO(20, 40, 90, 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawRRect(
      _track.inflate(1),
      paint
        ..color = const Color.fromRGBO(0, 0, 0, 0.06)
        ..maskFilter = null,
    );

    canvas.save();
    canvas.clipRRect(_track);
    canvas.saveLayer(bounds, Paint());
    canvas.drawRect(bounds, Paint()..shader = _daySky.createShader(bounds));
    if (frame.sky > 0) {
      canvas.drawRect(
        bounds,
        Paint()
          ..color = Colors.white.withValues(alpha: frame.sky)
          ..shader = _nightSky.createShader(bounds),
      );
    }
    if (frame.stars > 0) _drawStars(canvas);

    final double x = 37 + 102 * frame.knob;
    final Offset haloCenter = Offset(x, 37);
    canvas.drawCircle(
      haloCenter,
      48,
      paint..color = const Color.fromRGBO(255, 255, 255, 0.12),
    );
    canvas.drawCircle(
      haloCenter,
      66,
      paint..color = const Color.fromRGBO(255, 255, 255, 0.09),
    );
    canvas.drawCircle(
      haloCenter,
      85,
      paint..color = const Color.fromRGBO(255, 255, 255, 0.06),
    );
    _drawClouds(canvas);
    _drawThumb(canvas, x);
    canvas.restore();
    canvas.restore();

    if (focusColor case final Color color) {
      canvas.drawRRect(
        _track.inflate(5),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    canvas.restore();
  }

  void _drawStars(Canvas canvas) {
    canvas.save();
    canvas.translate(16, 8 - 36 * (1 - frame.starSlide));
    final Paint paint = Paint();
    for (int i = 0; i < _starPaths.length; i += 1) {
      final Path path = _starPaths[i];
      final Offset center = path.getBounds().center;
      final double pulse = ambient.twinkle[i];
      final double scale = 1 - 0.3 * pulse;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.scale(scale);
      canvas.translate(-center.dx, -center.dy);
      canvas.drawPath(path, paint..color = _starColor(pulse));
      canvas.restore();
    }
    for (int i = 0; i < _starDots.length; i += 1) {
      final _Disc dot = _starDots[i];
      final double pulse = ambient.twinkle[i + _starPaths.length];
      canvas.drawCircle(
        Offset(dot.x, dot.y),
        dot.radius * (1 - 0.3 * pulse),
        paint..color = _starColor(pulse),
      );
    }
    canvas.restore();
  }

  Color _starColor(double pulse) =>
      Colors.white.withValues(alpha: frame.stars * (1 - 0.55 * pulse));

  void _drawClouds(Canvas canvas) {
    final double y = 22 + 56 * frame.cloudSlide;
    if (y >= _track.height) return;
    final Paint paint = Paint()..color = const Color(0xFFCFE7FF);
    for (final _Disc cloud in _backClouds) {
      canvas.drawCircle(
        Offset(54 + ambient.backCloudX + cloud.x, y + cloud.y),
        cloud.radius,
        paint,
      );
    }
    paint.color = Colors.white;
    for (final _Disc cloud in _frontClouds) {
      canvas.drawCircle(
        Offset(54 + ambient.frontCloudX + cloud.x, y + cloud.y),
        cloud.radius,
        paint,
      );
    }
  }

  void _drawThumb(Canvas canvas, double x) {
    canvas.save();
    canvas.translate(x, 37);
    canvas.rotate(frame.knob * 200 * math.pi / 180);
    canvas.translate(-_thumbCenter.dx, -_thumbCenter.dy);

    canvas.drawRRect(
      _thumb.shift(const Offset(0, 4)),
      Paint()
        ..color = const Color.fromRGBO(0, 0, 0, 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.save();
    canvas.clipRRect(_thumb);
    canvas.saveLayer(_thumb.outerRect, Paint());
    _paintOrb(canvas, night: false);
    if (frame.moon > 0) {
      final bool crossfading = frame.moon < 1;
      if (crossfading) {
        canvas.saveLayer(
          _thumb.outerRect,
          Paint()..color = Colors.white.withValues(alpha: frame.moon),
        );
      }
      _paintOrb(canvas, night: true);
      if (crossfading) canvas.restore();
    }
    for (int i = 0; i < _craters.length; i += 1) {
      final _CraterFrame crater = frame.craters[i];
      if (crater.opacity == 0 || crater.scale <= 0) continue;
      final _Disc disc = _craters[i];
      canvas.drawCircle(
        Offset(disc.x, disc.y),
        disc.radius * crater.scale,
        Paint()
          ..color = const Color(0xFFA9A4C4).withValues(alpha: crater.opacity),
      );
    }
    canvas.restore();
    canvas.restore();
    canvas.restore();
  }

  void _paintOrb(Canvas canvas, {required bool night}) {
    const Offset center = Offset(21.7, 18.6); // CSS 35% 30%, farthest-corner.
    final double radius = (const Offset(62, 62) - center).distance;
    canvas.drawRect(
      _thumb.outerRect,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          radius,
          night
              ? const [Color(0xFFF4F3FA), Color(0xFFD6D3E6), Color(0xFFB9B5CF)]
              : const [Color(0xFFFFE27A), Color(0xFFFFC21F), Color(0xFFF2A900)],
          [0, night ? 0.65 : 0.60, 1],
        ),
    );
    _insetShadow(
      canvas,
      offset: const Offset(3, 3),
      sigma: 2.5,
      color: Colors.white.withValues(alpha: night ? 0.6 : 0.45),
    );
    _insetShadow(
      canvas,
      offset: const Offset(-3, -4),
      sigma: 3,
      color: night
          ? const Color.fromRGBO(70, 64, 110, 0.35)
          : const Color.fromRGBO(190, 110, 0, 0.35),
    );
  }

  void _insetShadow(
    Canvas canvas, {
    required Offset offset,
    required double sigma,
    required Color color,
  }) {
    final Path shadow = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(_thumb.outerRect.inflate(20))
      ..addRRect(_thumb.shift(offset));
    canvas.drawPath(
      shadow,
      Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
    );
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) =>
      frame != oldDelegate.frame ||
      ambient != oldDelegate.ambient ||
      pressScale != oldDelegate.pressScale ||
      focusColor != oldDelegate.focusColor;
}
