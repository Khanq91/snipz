// Lucian UX/UI Prompt #007 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#007
/// Play–pause morph
/// Origin: adapted from Lucian UX/UI Prompt #007
/// Deps: Flutter only
/// Flutter: 3.44.5
/// Entry file. Copy this file into another Flutter project to use it.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// A morphing playback button, progress ring, and seekable waveform.
class PlayPauseMorph extends StatefulWidget {
  const PlayPauseMorph({
    super.key,
    required this.title,
    required this.subtitle,
    this.duration = const Duration(seconds: 220),
    this.initialPosition = Duration.zero,
    this.initialPlaying = false,
    this.colorA = const Color(0xff8b6cff),
    this.colorB = const Color(0xffff6b8b),
    this.onPlayingChanged,
    this.onSeek,
    this.animate = true,
    this.frozenAt,
  });

  final String title;
  final String subtitle;
  final Duration duration;
  final Duration initialPosition;
  final bool initialPlaying;
  final Color colorA;
  final Color colorB;
  final ValueChanged<bool>? onPlayingChanged;
  final ValueChanged<Duration>? onSeek;
  final bool animate;

  /// Seconds from the initial playback state. Sampling disables interaction.
  final double? frozenAt;

  @override
  State<PlayPauseMorph> createState() => _PlayPauseMorphState();
}

const _barCount = 44;
const _morphMs = 420;
const _pulseMs = 2400;
const _fadeMs = 250;
const _eqMs = 900;
const _spring = Cubic(.34, 1.45, .64, 1);
const _ease = Cubic(.2, .8, .2, 1);
const _eqEase = Cubic(.42, 0, .58, 1);
const _tabular = [ui.FontFeature.tabularFigures()];

final _heights = List<double>.unmodifiable(
  List.generate(_barCount, (index) {
    final height =
        30 + (math.sin(index * .9) * 46 + math.sin(index * .37) * 24).abs();
    return math.min(100, height).round() * .4;
  }),
);

double _phase(double time, int duration, Curve curve) =>
    curve.transform((time / duration).clamp(0.0, 1.0));

double _shapeAt(double from, double to, double elapsed) {
  final tail = (elapsed / _morphMs).clamp(0.0, 1.0) - 1;
  final eased = 1 + 2.2 * tail * tail * tail + 1.2 * tail * tail;
  return from + (to - from) * eased;
}

typedef _PulsePose = ({double opacity, double radius});
typedef _BarPose = ({double height, bool active, double background});

_PulsePose _pulseAt(double elapsed) {
  final t = _phase(elapsed % _pulseMs, _pulseMs, _ease);
  return (opacity: .45 * (1 - t), radius: 74 * (.9 + .6 * t));
}

double _barHeightAt(int index, double? elapsed) {
  if (elapsed == null || index < 4) return _heights[index];
  final half = (elapsed + (index % 7) / 7 * 1000) % (2 * _eqMs);
  final t = half <= _eqMs ? half : 2 * _eqMs - half;
  return _heights[index] * (.82 + .24 * _phase(t, _eqMs, _eqEase));
}

class _WaveBarClock {
  _WaveBarClock(this.active) : _backgroundStart = active ? 0 : 1;

  bool active;
  double since = -_fadeMs.toDouble();
  double _backgroundStart;

  double backgroundAt(double time) => ui.lerpDouble(
    _backgroundStart,
    active ? 0 : 1,
    _phase(time - since, _fadeMs, _ease),
  )!;

  void update(bool next, double time, {required bool animate}) {
    _backgroundStart = animate
        ? backgroundAt(time)
        : next
        ? 0
        : 1;
    active = next;
    since = time;
  }

  void finishFade() => _backgroundStart = active ? 0 : 1;
}

String _clockText(double seconds) {
  final whole = seconds.floor();
  return '${whole ~/ 60}:${(whole % 60).toString().padLeft(2, '0')}';
}

String _seekText(double seconds) =>
    '${seconds.floor() ~/ 60} min ${seconds.floor() % 60} s';

class _PlayPauseMorphState extends State<PlayPauseMorph>
    with SingleTickerProviderStateMixin {
  Ticker? _ticker;
  Duration _lastTick = Duration.zero;
  bool _reduced = false;
  bool _tickerEnabled = true;
  late bool _playing;
  late double _position;
  late List<_WaveBarClock> _bars;
  double _clock = 0;
  double _playSince = 0;
  double _shapeStart = 0;
  double _morphSince = 0;
  double _fadeUntil = 0;

  bool get _frozen => widget.frozenAt != null;
  bool get _motion => !_reduced && widget.animate;
  double get _total => math.max(1.0, widget.duration.inMilliseconds / 1000);
  int _activeCount(double position) => (position / _total * _barCount).round();
  double get _shape => _motion
      ? _shapeAt(_shapeStart, _playing ? 1 : 0, _clock - _morphSince)
      : _playing
      ? 1
      : 0;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    _playing = widget.initialPlaying;
    _position = (widget.initialPosition.inMilliseconds / 1000).clamp(
      0.0,
      _total,
    );
    final active = _activeCount(_position);
    _bars = List.generate(_barCount, (index) => _WaveBarClock(index < active));
    _shapeStart = 0;
    _playSince = _fadeUntil = _clock;
    _morphSince = _playing ? _clock : _clock - _morphMs;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _finishIfReduced();
    _syncTicker();
  }

  @override
  void didUpdateWidget(PlayPauseMorph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration ||
        widget.initialPosition != oldWidget.initialPosition ||
        widget.initialPlaying != oldWidget.initialPlaying) {
      _reset();
    }
    _finishIfReduced();
    _syncTicker();
  }

  void _finishIfReduced() {
    if (_motion) return;
    _morphSince = _clock - _morphMs;
    _fadeUntil = _clock;
    for (final bar in _bars) {
      bar.finishFade();
    }
  }

  void _syncTicker() {
    final moving =
        _motion && (_clock - _morphSince < _morphMs || _clock < _fadeUntil);
    if (_frozen || !_tickerEnabled || !(_playing || moving)) {
      _ticker?.stop();
    } else if (!(_ticker?.isActive ?? false)) {
      _lastTick = Duration.zero;
      (_ticker ??= createTicker(_tick)).start();
    }
  }

  void _tick(Duration elapsed) {
    final delta = (elapsed - _lastTick).inMicroseconds.clamp(0, 64000) / 1000;
    _lastTick = elapsed;
    setState(() {
      _clock += delta;
      if (_playing) {
        final next = _position + delta / 1000;
        _setPosition(next >= _total ? 0 : next);
      }
    });
    _syncTicker();
  }

  void _toggle() {
    final from = _shape;
    setState(() {
      _playing = !_playing;
      _morphSince = _motion ? _clock : _clock - _morphMs;
      _shapeStart = from;
      if (_playing) _playSince = _clock;
    });
    _syncTicker();
    widget.onPlayingChanged?.call(_playing);
  }

  void _setPosition(double position) {
    final previous = _activeCount(_position);
    final next = _activeCount(position);
    _position = position;
    for (var i = math.min(previous, next); i < math.max(previous, next); i++) {
      _bars[i].update(i < next, _clock, animate: _motion);
    }
    if (_motion && next < previous) _fadeUntil = _clock + _fadeMs;
  }

  void _commitSeek() => widget.onSeek?.call(
    Duration(
      microseconds: (_position * Duration.microsecondsPerSecond).round(),
    ),
  );

  void _seekFraction(double fraction) {
    setState(() => _setPosition(fraction * _total));
    _syncTicker();
  }

  void _seekKey(LogicalKeyboardKey key) {
    final next = switch (key) {
      LogicalKeyboardKey.arrowRight ||
      LogicalKeyboardKey.arrowUp => _position + 5,
      LogicalKeyboardKey.arrowLeft ||
      LogicalKeyboardKey.arrowDown => _position - 5,
      LogicalKeyboardKey.home => 0.0,
      LogicalKeyboardKey.end => _total - 1,
      _ => _position,
    };
    setState(() => _setPosition(next.clamp(0.0, _total - 1)));
    _syncTicker();
    _commitSeek();
  }

  List<_BarPose> _liveWave() => List.generate(_barCount, (index) {
    final bar = _bars[index];
    final age = _playing && _motion && bar.active
        ? _clock - math.max(_playSince, bar.since)
        : null;
    return (
      height: _barHeightAt(index, age),
      active: bar.active,
      background: _motion ? bar.backgroundAt(_clock) : 1,
    );
  });

  List<_BarPose> _frozenWave(double elapsed, double position) {
    final active = _activeCount(position);
    final wrapped = _position + elapsed >= _total;
    return List.generate(_barCount, (index) {
      final threshold = (index + .5) * _total / _barCount;
      final age = !wrapped && _position >= threshold
          ? elapsed
          : math.max(0.0, position - threshold);
      return (
        height: _barHeightAt(
          index,
          _playing && index < active ? age * 1000 : null,
        ),
        active: index < active,
        background: 1,
      );
    });
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _MorphPalette(
      Theme.of(context).brightness == Brightness.dark,
      widget.colorA,
      widget.colorB,
    );
    final t = widget.frozenAt;
    final elapsed = t == null || !t.isFinite ? 0.0 : math.max(0.0, t);
    final position = _frozen && _playing
        ? (_position + elapsed) % _total
        : _position;
    final progress = (position / _total * 10000).round() / 10000;
    final pulse = _playing && (_motion || _frozen)
        ? _pulseAt(_frozen ? elapsed * 1000 : _clock - _playSince)
        : null;
    final shape = _frozen
        ? _shapeAt(0, _playing ? 1 : 0, elapsed * 1000)
        : _shape;
    return SizedBox.square(
      dimension: 320,
      child: IgnorePointer(
        ignoring: _frozen,
        child: ExcludeFocus(
          excluding: _frozen,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: 7,
                left: 12,
                right: 12,
                child: Column(
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 19,
                        height: 26 / 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.57,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: palette.muted,
                        fontSize: 13.5,
                        height: 18 / 13.5,
                        letterSpacing: -.135,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 80,
                top: 73,
                width: 160,
                height: 160,
                child: CustomPaint(
                  key: const ValueKey('play-pause-ring'),
                  painter: _RingPainter(palette, progress, pulse),
                  child: Center(
                    child: _PlayControl(
                      playing: _playing,
                      palette: palette,
                      shape: shape,
                      onPressed: _toggle,
                      animate: _motion && !_frozen,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 25,
                top: 249,
                width: 270,
                height: 40,
                child: _WaveSeek(
                  bars: _frozen ? _frozenWave(elapsed, position) : _liveWave(),
                  palette: palette,
                  position: position,
                  total: _total,
                  onFraction: _seekFraction,
                  onCommit: _commitSeek,
                  onKey: _seekKey,
                ),
              ),
              Positioned(
                left: 25,
                top: 297,
                width: 270,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _clockText(position),
                      style: TextStyle(
                        color: palette.secondary,
                        fontSize: 12.5,
                        height: 16 / 12.5,
                        fontWeight: FontWeight.w600,
                        fontFeatures: _tabular,
                      ),
                    ),
                    Text(
                      _clockText(_total),
                      style: TextStyle(
                        color: palette.muted,
                        fontSize: 12.5,
                        height: 16 / 12.5,
                        fontWeight: FontWeight.w600,
                        fontFeatures: _tabular,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MorphPalette {
  const _MorphPalette(this.dark, this.a, this.b);
  final bool dark;
  final Color a;
  final Color b;
  Color get ink => dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
  Color get secondary =>
      dark ? const Color(0xadf4f0e8) : const Color(0xff57535f);
  Color get muted => dark ? const Color(0x6bf4f0e8) : const Color(0xff8e8a97);
  Color get rail => dark ? const Color(0x29ffffff) : const Color(0x2b16151b);
  Color get accent => dark ? const Color(0xffb7a4ff) : const Color(0xff6a57f2);
}

ui.Shader _faceGradient(
  Rect rect,
  _MorphPalette palette, {
  double opacity = 1,
}) {
  const angle = 145 * math.pi / 180;
  final direction = Offset(math.sin(angle), -math.cos(angle));
  final radius = (rect.width * direction.dx + rect.height * direction.dy) / 2;
  return ui.Gradient.linear(
    rect.center - direction * radius,
    rect.center + direction * radius,
    [
      palette.a.withValues(alpha: palette.a.a * opacity),
      palette.b.withValues(alpha: palette.b.a * opacity),
    ],
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.palette, this.progress, this.pulse);
  final _MorphPalette palette;
  final double progress;
  final _PulsePose? pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    if (pulse case final p?) {
      final bounds = Rect.fromCircle(center: center, radius: p.radius);
      canvas.drawCircle(
        center,
        p.radius,
        Paint()..shader = _faceGradient(bounds, palette, opacity: p.opacity),
      );
    }
    final ring = Paint()
      ..color = palette.rail
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const radius = 72.0;
    canvas.drawCircle(center, radius, ring);
    final colors = ui.Gradient.linear(
      center + const Offset(-radius, radius),
      center + const Offset(radius, -radius),
      [palette.a, palette.b],
    );
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        452.4 / radius * progress,
        false,
        ring
          ..color = Colors.white
          ..shader = colors,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      pulse != oldDelegate.pulse ||
      palette.a != oldDelegate.palette.a ||
      palette.b != oldDelegate.palette.b ||
      palette.dark != oldDelegate.palette.dark;
}

class _PlayControl extends StatefulWidget {
  const _PlayControl({
    required this.playing,
    required this.palette,
    required this.shape,
    required this.onPressed,
    required this.animate,
  });

  final bool playing;
  final _MorphPalette palette;
  final double shape;
  final VoidCallback onPressed;
  final bool animate;

  @override
  State<_PlayControl> createState() => _PlayControlState();
}

class _PlayControlState extends State<_PlayControl> {
  final _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _states,
    child: CustomPaint(
      key: const ValueKey('play-pause-glyph'),
      size: const Size.square(46),
      painter: _GlyphPainter(widget.shape),
    ),
    builder: (context, states, glyph) {
      final scale = states.contains(WidgetState.pressed)
          ? .92
          : states.contains(WidgetState.hovered)
          ? 1.04
          : 1.0;
      final focusVisible =
          states.contains(WidgetState.focused) &&
          FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
      return AnimatedScale(
        duration: widget.animate
            ? const Duration(milliseconds: 500)
            : Duration.zero,
        curve: _spring,
        scale: scale,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: widget.palette.a.withValues(alpha: .8),
                offset: const Offset(0, 24),
                blurRadius: 44,
                spreadRadius: -20,
              ),
            ],
          ),
          child: Semantics(
            label: widget.playing ? 'Pause' : 'Play',
            toggled: widget.playing,
            child: TextButton(
              statesController: _states,
              onPressed: widget.onPressed,
              style: const ButtonStyle(
                fixedSize: WidgetStatePropertyAll(Size.square(112)),
                minimumSize: WidgetStatePropertyAll(Size.zero),
                padding: WidgetStatePropertyAll(EdgeInsets.zero),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.standard,
                shape: WidgetStatePropertyAll(CircleBorder()),
                backgroundColor: WidgetStatePropertyAll(Colors.transparent),
                overlayColor: WidgetStatePropertyAll(Colors.transparent),
                splashFactory: NoSplash.splashFactory,
              ),
              child: CustomPaint(
                painter: _ButtonFacePainter(widget.palette, focusVisible),
                child: Center(child: glyph),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _ButtonFacePainter extends CustomPainter {
  const _ButtonFacePainter(this.palette, this.focused);
  final _MorphPalette palette;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final circle = Path()..addOval(box);
    canvas.drawPath(circle, Paint()..shader = _faceGradient(box, palette));
    canvas.save();
    canvas.clipPath(circle);
    final shadow = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(box.inflate(24))
      ..addOval(box.inflate(10).shift(const Offset(0, -10)));
    canvas.drawPath(
      shadow,
      Paint()
        ..color = const Color(0x73280a50)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    final rim = Path.combine(
      PathOperation.difference,
      circle,
      Path()..addOval(box.shift(const Offset(0, 1.5))),
    );
    canvas.drawPath(rim, Paint()..color = const Color(0x66ffffff));
    canvas.restore();
    if (focused) {
      canvas.drawCircle(
        box.center,
        size.width / 2 + 7,
        Paint()
          ..color = palette.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_ButtonFacePainter oldDelegate) =>
      focused != oldDelegate.focused ||
      palette.a != oldDelegate.palette.a ||
      palette.b != oldDelegate.palette.b ||
      palette.dark != oldDelegate.palette.dark;
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.shape);
  final double shape;

  static const _play = [
    [Offset(13, 8), Offset(22.5, 13.6), Offset(22.5, 26.4), Offset(13, 32)],
    [Offset(22.5, 13.6), Offset(32, 20), Offset(32, 20), Offset(22.5, 26.4)],
  ];
  static const _pause = [
    [Offset(11, 9), Offset(17, 9), Offset(17, 31), Offset(11, 31)],
    [Offset(23, 9), Offset(29, 9), Offset(29, 31), Offset(23, 31)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = Colors.white;
    final outline = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.4
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.save();
    canvas.scale(size.width / 40, size.height / 40);
    for (var half = 0; half < _play.length; half++) {
      final points = List.generate(4, (i) {
        final point = Offset.lerp(_play[half][i], _pause[half][i], shape)!;
        return Offset(
          (point.dx * 100).roundToDouble() / 100,
          (point.dy * 100).roundToDouble() / 100,
        );
      });
      final path = Path()..addPolygon(points, true);
      canvas.drawPath(path, fill);
      canvas.drawPath(path, outline);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) => shape != oldDelegate.shape;
}

class _WaveSeek extends StatefulWidget {
  const _WaveSeek({
    required this.bars,
    required this.palette,
    required this.position,
    required this.total,
    required this.onFraction,
    required this.onCommit,
    required this.onKey,
  });

  final List<_BarPose> bars;
  final _MorphPalette palette;
  final double position;
  final double total;
  final ValueChanged<double> onFraction;
  final VoidCallback onCommit;
  final ValueChanged<LogicalKeyboardKey> onKey;

  @override
  State<_WaveSeek> createState() => _WaveSeekState();
}

class _WaveSeekState extends State<_WaveSeek> {
  final _focus = FocusNode(debugLabel: 'Playback position');
  bool _focused = false;
  int? _pointer;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowRight ||
          LogicalKeyboardKey.arrowLeft ||
          LogicalKeyboardKey.arrowUp ||
          LogicalKeyboardKey.arrowDown ||
          LogicalKeyboardKey.home ||
          LogicalKeyboardKey.end:
        widget.onKey(event.logicalKey);
        return KeyEventResult.handled;
      default:
        return KeyEventResult.ignored;
    }
  }

  @override
  Widget build(BuildContext context) {
    final focusVisible =
        _focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    String nudge(int delta) =>
        _seekText((widget.position + delta).clamp(0.0, widget.total - 1));
    return Semantics(
      slider: true,
      label: 'Playback position',
      value: _seekText(widget.position),
      increasedValue: nudge(5),
      decreasedValue: nudge(-5),
      onIncrease: () => widget.onKey(LogicalKeyboardKey.arrowRight),
      onDecrease: () => widget.onKey(LogicalKeyboardKey.arrowLeft),
      child: Focus(
        focusNode: _focus,
        onFocusChange: (value) => setState(() => _focused = value),
        onKeyEvent: _key,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: LayoutBuilder(
            builder: (context, constraints) {
              void seek(double dx) => widget.onFraction(
                (dx / constraints.maxWidth).clamp(0.0, 1.0),
              );
              return Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (event) {
                  if (_pointer != null ||
                      (event.buttons & kPrimaryButton) == 0) {
                    return;
                  }
                  _pointer = event.pointer;
                  _focus.requestFocus();
                  seek(event.localPosition.dx);
                },
                onPointerMove: (event) {
                  if (_pointer == event.pointer) seek(event.localPosition.dx);
                },
                onPointerUp: (event) {
                  if (_pointer != event.pointer) return;
                  _pointer = null;
                  widget.onCommit();
                },
                onPointerCancel: (event) {
                  if (_pointer == event.pointer) _pointer = null;
                },
                child: CustomPaint(
                  key: const ValueKey('play-pause-wave'),
                  painter: _WavePainter(
                    widget.bars,
                    widget.palette,
                    focusVisible,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter(this.bars, this.palette, this.focused);
  final List<_BarPose> bars;
  final _MorphPalette palette;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 3.0;
    final width = (size.width - gap * (bars.length - 1)) / bars.length;
    final paint = Paint();
    for (final (index, bar) in bars.indexed) {
      final box = Rect.fromLTWH(
        index * (width + gap),
        (size.height - bar.height) / 2,
        width,
        bar.height,
      );
      paint.shader = bar.active
          ? ui.Gradient.linear(box.topCenter, box.bottomCenter, [
              palette.a,
              palette.b,
            ])
          : null;
      paint.color = bar.active
          ? Colors.white
          : palette.rail.withValues(alpha: palette.rail.a * bar.background);
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(3)),
        paint,
      );
    }
    if (focused) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).inflate(5),
          const Radius.circular(13),
        ),
        Paint()
          ..color = palette.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) =>
      bars != oldDelegate.bars ||
      focused != oldDelegate.focused ||
      palette.a != oldDelegate.palette.a ||
      palette.b != oldDelegate.palette.b ||
      palette.dark != oldDelegate.palette.dark;
}
