/// Liquid Voice
/// Origin: reimplemented — ported from Pin-UI LiquidVoice (React/WebGL)
/// Deps: flutter only
/// Flutter: 3.44.5
/// Entry file. Copy the whole folder into another project and import this file.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Public API
// ─────────────────────────────────────────────────────────────────────────────

enum LiquidVoiceTheme { light, dark }

/// A voice-input pill made of liquid glass.
///
/// Idle: a 72×72 frosted-glass pill with a mic button.
/// Recording: stretches (spring) to 300×84, shows waveform bars + cancel/send.
/// Processing: bars gather, 3-dot spinner appears.
/// Done: checkmark draws itself, pill returns to idle.
///
/// No real microphone — waveform is simulated.
class LiquidVoiceWidget extends StatefulWidget {
  const LiquidVoiceWidget({
    super.key,
    this.theme = LiquidVoiceTheme.light,
    this.fill = false,
    this.onSend,
    this.onCancel,
    this.animate = true,
  });

  final LiquidVoiceTheme theme;

  /// Fill the container edge-to-edge; otherwise 16:10 box.
  final bool fill;

  /// Called when a take is sent, with how long it was recorded.
  final void Function(Duration recordDuration)? onSend;

  /// Called when a take is cancelled.
  final VoidCallback? onCancel;

  /// Set false to freeze all animation (TickerMode-compatible).
  final bool animate;

  @override
  State<LiquidVoiceWidget> createState() => _LiquidVoiceWidgetState();
}

// ─────────────────────────────────────────────────────────────────────────────
// State machine
// ─────────────────────────────────────────────────────────────────────────────

enum _VoiceState { idle, recording, processing, done }

class _LiquidVoiceWidgetState extends State<LiquidVoiceWidget>
    with TickerProviderStateMixin {
  // ── pill size (spring-animated) ──────────────────────────────────────────
  static const _idleW = 72.0;
  static const _idleH = 72.0;
  static const _openW = 300.0;
  static const _openH = 84.0;

  late final AnimationController _pillW;
  late final AnimationController _pillH;
  // For spring physics we drive manually with a SpringSimulation
  _SpringDrive? _pillWDrive;
  _SpringDrive? _pillHDrive;

  // ── sky / theme reveal ───────────────────────────────────────────────────
  late final Ticker _skyTicker;
  double _elapsedSky = 0;
  Duration _skyLast = Duration.zero;

  // theme reveal: expanding circle from pill center
  double _revealFrom = 0; // 0=day, 1=night
  double _revealTo = 0;
  double _revealR = 0; // current radius (pixels)
  double _revealMaxR = 1000;
  late final AnimationController _revealAnim;

  // ── bars ─────────────────────────────────────────────────────────────────
  static const _bars = 15;
  final _barLevels = List.filled(_bars, 0.2);
  final _barIn = List.filled(_bars, 0.0); // 0..1 presence spring
  final _barInDrives = <_SpringDrive?>[];
  bool _waveLive = false;

  // ── UI controls fade ─────────────────────────────────────────────────────
  late final AnimationController _micOpacity;
  late final AnimationController _cancelOpacity;
  late final AnimationController _actionOpacity;
  late final AnimationController _dotsOpacity;
  late final AnimationController _doneOpacity;
  late final AnimationController _checkAnim; // 0..1 stroke dash progress

  // action icon: 0=send, 1=stop-square
  late final AnimationController _stopIcoOpacity;

  // button press scale
  final _micScale = _SpringValue(1.0);
  final _cancelScale = _SpringValue(1.0);
  final _actionScale = _SpringValue(1.0);

  // spinner rotation (continuous)
  late final AnimationController _spinner;
  Timer? _micIntroTimer;

  // vertical breathe on send
  double _pillY = 0;
  double _breathStart = -1;

  // ── machine state ────────────────────────────────────────────────────────
  _VoiceState _state = _VoiceState.idle;
  int _token = 0;
  DateTime? _startedAt;

  // waveform ticker
  late final Ticker _waveTicker;
  double _waveT = 0;
  Duration _waveLast = Duration.zero;

  // ── jelly squash ─────────────────────────────────────────────────────────
  double _sceneWidth = _openW + 24;
  ui.FragmentShader? _glass;
  Future<void> _loadGlass() async {
    final program = await ui.FragmentProgram.fromAsset(
      'lib/components/liquid_voice/liquid_voice.frag',
    );
    if (mounted) setState(() => _glass = program.fragmentShader());
  }

  double _squash = 0;

  @override
  void initState() {
    super.initState();

    // init bar drives list
    for (int i = 0; i < _bars; i++) {
      _barInDrives.add(null);
    }

    // ── pill spring controllers (1-tick, we use SpringDrive) ──────────────
    _pillW = AnimationController.unbounded(vsync: this, value: _idleW);
    _pillH = AnimationController.unbounded(vsync: this, value: _idleH);

    // ── sky ticker ────────────────────────────────────────────────────────
    _loadGlass();
    _skyTicker = createTicker(_onSkyTick);
    if (widget.animate) _skyTicker.start();

    // ── reveal ────────────────────────────────────────────────────────────
    final dark0 = widget.theme == LiquidVoiceTheme.dark ? 1.0 : 0.0;
    _revealFrom = dark0;
    _revealTo = dark0;
    _revealR = 1e6; // start fully revealed
    _revealAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _revealAnim.addListener(() {
      _revealR = _revealAnim.value * _revealMaxR;
    });

    // ── bars opacity springs ───────────────────────────────────────────────
    _waveTicker = createTicker(_onWaveTick);

    // ── control animators ─────────────────────────────────────────────────
    _micOpacity = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..value = 0;
    _cancelOpacity = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..value = 0;
    _actionOpacity = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..value = 0;
    _dotsOpacity = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..value = 0;
    _doneOpacity = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..value = 0;
    _checkAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..value = 0;
    _stopIcoOpacity = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..value = 0;
    _spinner = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    if (!widget.animate) {
      _micOpacity.value = 1;
      return;
    }
    // Entrance: pill grows from small
    _pillW.value = 16;
    _pillH.value = 16;
    _drivePillTo(_idleW, _idleH, stiffness: 180, damping: 14);
    _micIntroTimer = Timer(const Duration(milliseconds: 200), () {
      _micIntroTimer = null;
      if (!mounted) return;
      _micOpacity.forward();
    });
  }

  @override
  void didUpdateWidget(LiquidVoiceWidget old) {
    super.didUpdateWidget(old);
    if (old.theme != widget.theme) {
      _setTheme(widget.theme == LiquidVoiceTheme.dark);
    }
    if (old.animate != widget.animate) {
      if (widget.animate) {
        _waveLast = Duration.zero;
        _skyLast = Duration.zero;
        _skyTicker.start();
        if (_waveLive) _waveTicker.start();
      } else {
        _skyTicker.stop();
        _waveTicker.stop();
      }
    }
  }

  @override
  void dispose() {
    _glass?.dispose();
    _micIntroTimer?.cancel();
    _skyTicker.dispose();
    _waveTicker.dispose();
    _pillW.dispose();
    _pillH.dispose();
    _revealAnim.dispose();
    _micOpacity.dispose();
    _cancelOpacity.dispose();
    _actionOpacity.dispose();
    _dotsOpacity.dispose();
    _doneOpacity.dispose();
    _checkAnim.dispose();
    _stopIcoOpacity.dispose();
    _spinner.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Sky tick
  // ─────────────────────────────────────────────────────────────────────────

  void _onSkyTick(Duration elapsed) {
    if (!widget.animate) return;
    final dt = _skyLast == Duration.zero
        ? 1 / 60
        : math.min((elapsed - _skyLast).inMicroseconds / 1e6, 0.064);
    _skyLast = elapsed;
    _elapsedSky += dt;
    final phase = ((_elapsedSky - _breathStart) / 0.45).clamp(0.0, 1.0);
    _pillY = 2.5 * Curves.easeOut.transform(1 - (2 * phase - 1).abs());

    // drive pill springs
    _tickPillSpring(dt);
    // drive bar springs
    _tickBarSprings(dt);
    // drive button scales
    _micScale.tick(dt);
    _cancelScale.tick(dt);
    _actionScale.tick(dt);

    if (mounted) setState(() {});
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Wave tick
  // ─────────────────────────────────────────────────────────────────────────

  void _onWaveTick(Duration elapsed) {
    if (!widget.animate) return;
    if (!_waveLive) return;
    final dt = _waveLast == Duration.zero
        ? 1 / 60
        : math.min((elapsed - _waveLast).inMicroseconds / 1e6, 0.064);
    _waveLast = elapsed;
    _waveT += dt;

    final t = _waveT;
    final syll = 0.55 + 0.45 * math.sin(t * 5.3) * math.sin(t * 1.7 + 1);
    final pause = math.sin(t * 0.9) > 0.82 ? 0.25 : 1.0;
    for (int i = 0; i < _bars; i++) {
      final n =
          0.5 + 0.5 * math.sin(t * 9 + i * 1.9) * math.cos(t * 4.1 - i * 0.7);
      final v = math.max(0.12, syll * pause * (0.35 + 0.65 * n));
      _barLevels[i] += (v - _barLevels[i]) * 0.22;
    }
    // barIn is driven by springs in _tickBarSprings (sky ticker)
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Spring helpers
  // ─────────────────────────────────────────────────────────────────────────

  void _drivePillTo(
    double w,
    double h, {
    double stiffness = 260,
    double damping = 24,
  }) {
    _pillWDrive = _SpringDrive(
      from: _pillW.value,
      to: w,
      velocity: _pillWDrive?.velocity ?? 0,
      stiffness: stiffness,
      damping: damping,
    );
    _pillHDrive = _SpringDrive(
      from: _pillH.value,
      to: h,
      velocity: _pillHDrive?.velocity ?? 0,
      stiffness: stiffness,
      damping: damping,
    );
  }

  void _tickPillSpring(double dt) {
    if (_pillWDrive != null) {
      _pillWDrive!.tick(dt);
      _pillW.value = _pillWDrive!.value;
      if (_pillWDrive!.done) _pillWDrive = null;
    }
    if (_pillHDrive != null) {
      _pillHDrive!.tick(dt);
      _pillH.value = _pillHDrive!.value;
      if (_pillHDrive!.done) _pillHDrive = null;
    }

    // compute squash from velocity
    final wVel = _pillWDrive?.velocity ?? 0;
    _squash = (wVel / 5200 * 1.0).clamp(-0.14, 0.14);
  }

  void _tickBarSprings(double dt) {
    for (int i = 0; i < _bars; i++) {
      final d = _barInDrives[i];
      if (d != null) {
        d.tick(dt);
        _barIn[i] = d.value.clamp(0.0, 1.0);
        if (d.done) _barInDrives[i] = null;
      }
    }
  }

  void _driveBarIn(
    int i,
    double target, {
    double delay = 0,
    double stiffness = 260,
    double damping = 26,
  }) {
    final token = _token;
    Future<void>.delayed(Duration(milliseconds: (delay * 1000).round()), () {
      if (!mounted || token != _token) return;
      _barInDrives[i] = _SpringDrive(
        from: _barIn[i],
        to: target,
        velocity: _barInDrives[i]?.velocity ?? 0,
        stiffness: stiffness,
        damping: damping,
      );
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Theme
  // ─────────────────────────────────────────────────────────────────────────

  void _setTheme(bool isDark) {
    final target = isDark ? 1.0 : 0.0;
    if (!widget.animate) {
      _revealAnim.stop();
      _revealFrom = _revealTo = target;
      _revealR = _revealMaxR;
      return;
    }
    if (target == _revealTo) return;
    final p = (_revealR / _revealMaxR).clamp(0.0, 1.0);
    _revealFrom = _revealFrom + (_revealTo - _revealFrom) * p;
    _revealTo = target;
    _revealR = 0;
    _revealAnim
      ..stop()
      ..value = 0
      ..animateTo(1.0, curve: const Cubic(0.65, 0, 0.35, 1));
  }

  // ─────────────────────────────────────────────────────────────────────────
  // State machine
  // ─────────────────────────────────────────────────────────────────────────

  static int _fromCentreVal(int i) => (i - (_bars - 1) / 2).abs().round();

  void _open() {
    if (!widget.animate || _state != _VoiceState.idle) return;
    final token = ++_token;
    _state = _VoiceState.recording;
    _startedAt = DateTime.now();

    _micOpacity.animateTo(
      0,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeIn,
    );

    _drivePillTo((_sceneWidth - 24).clamp(260, _openW), _openH);

    _stopIcoOpacity.value = 0;
    Future<void>.delayed(const Duration(milliseconds: 120), () {
      if (mounted && _state != _VoiceState.idle && token == _token) {
        _cancelOpacity.animateTo(
          1,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
    Future<void>.delayed(const Duration(milliseconds: 180), () {
      if (mounted && _state != _VoiceState.idle && token == _token) {
        _actionOpacity.animateTo(
          1,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });

    for (int i = 0; i < _bars; i++) {
      _barLevels[i] = 0.2;
      final delay = 0.16 + _fromCentreVal(i) * 0.02;
      _driveBarIn(i, 1.0, delay: delay);
    }
    _waveLive = true;
    _waveLast = Duration.zero;
    _waveT = 0;
    if (widget.animate && !_waveTicker.isActive) _waveTicker.start();
  }

  void _cancel() {
    if (_state == _VoiceState.idle) return;
    _token++;
    widget.onCancel?.call();
    _closeToIdle();
  }

  void _closeToIdle() {
    _spinner.stop();
    _state = _VoiceState.idle;
    _cancelOpacity.animateTo(0, duration: const Duration(milliseconds: 160));
    _actionOpacity.animateTo(0, duration: const Duration(milliseconds: 160));
    unawaited(
      _dotsOpacity.animateTo(0, duration: const Duration(milliseconds: 160)),
    );
    unawaited(
      _doneOpacity.animateTo(0, duration: const Duration(milliseconds: 160)),
    );
    _checkAnim.value = 0;
    for (int i = 0; i < _bars; i++) {
      _barInDrives[i] = _SpringDrive(
        from: _barIn[i],
        to: 0,
        velocity: 0,
        stiffness: 260,
        damping: 26,
      );
    }
    Future<void>.delayed(const Duration(milliseconds: 160), () {
      if (!mounted || _state != _VoiceState.idle) return;
      _waveLive = false;
      _waveTicker.stop();
    });

    Future<void>.delayed(const Duration(milliseconds: 60), () {
      if (!mounted || _state != _VoiceState.idle) return;
      _drivePillTo(_idleW, _idleH);
    });
    Future<void>.delayed(const Duration(milliseconds: 180), () {
      if (!mounted || _state != _VoiceState.idle) return;
      _micOpacity.animateTo(
        1,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    if (_state != _VoiceState.recording) return;
    final t = ++_token;
    _state = _VoiceState.processing;

    final dur = _startedAt != null
        ? DateTime.now().difference(_startedAt!)
        : Duration.zero;
    widget.onSend?.call(dur);

    // breathe: subtle Y wobble
    setState(() => _pillY = 0);
    _breathStart = _elapsedSky;

    // bars gather toward center then fade
    final max = (_bars - 1) / 2;
    for (int i = 0; i < _bars; i++) {
      final delay = (max - _fromCentreVal(i)) * 0.012;
      _driveBarIn(i, 0, delay: delay, stiffness: 400, damping: 30);
    }
    await Future<void>.delayed(const Duration(milliseconds: 304));
    if (_token != t || !mounted) return;

    _waveLive = false;
    _waveTicker.stop();
    unawaited(_spinner.repeat());
    unawaited(
      _dotsOpacity.animateTo(1, duration: const Duration(milliseconds: 180)),
    );
    unawaited(
      _stopIcoOpacity.animateTo(1, duration: const Duration(milliseconds: 180)),
    );
    _actionOpacity.value = 1;

    await Future<void>.delayed(const Duration(milliseconds: 2600));
    if (_token != t || !mounted) return;

    _state = _VoiceState.done;
    _spinner.stop();
    unawaited(
      _dotsOpacity.animateTo(0, duration: const Duration(milliseconds: 180)),
    );
    unawaited(
      _doneOpacity.animateTo(1, duration: const Duration(milliseconds: 180)),
    );
    Future<void>.delayed(const Duration(milliseconds: 80), () {
      if (!mounted || t != _token) return;
      _checkAnim.forward(from: 0);
    });

    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (_token != t || !mounted) return;
    _closeToIdle();
  }

  void _onAction() {
    if (_state == _VoiceState.recording) {
      _send();
    } else if (_state == _VoiceState.processing) {
      _cancel();
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = widget.theme == LiquidVoiceTheme.dark;
    final w = _pillW.value;
    final h = _pillH.value;
    final sqX = _squash * 0.25;
    final sqY = _squash;
    final visW = w * (1 + sqX);
    final visH = h * (1 - sqY);

    // Sky background + pill overlay
    final Widget body = LayoutBuilder(
      builder: (context, constraints) {
        _sceneWidth = constraints.maxWidth;
        _revealMaxR =
            math.sqrt(
                  constraints.maxWidth * constraints.maxWidth +
                      constraints.maxHeight * constraints.maxHeight,
                ) /
                2 +
            90;

        final cx = constraints.maxWidth / 2;
        final cy = constraints.maxHeight / 2 + _pillY;

        return Stack(
          children: [
            // Sky background
            Positioned.fill(
              child: CustomPaint(
                painter: _GlassPainter(
                  _glass,
                  Rect.fromCenter(
                    center: Offset(cx, cy),
                    width: visW,
                    height: visH,
                  ),
                  _elapsedSky,
                  _revealFrom,
                  _revealTo,
                  _revealR,
                  View.of(context).devicePixelRatio,
                ),
              ),
            ),
            // Glass pill
            Positioned(
              left: cx - visW / 2,
              top: cy - visH / 2,
              width: visW,
              height: visH,
              child: _PillContents(
                state: _state,
                bars: _bars,
                barLevels: _barLevels,
                barIn: _barIn,
                micOpacity: _micOpacity,
                cancelOpacity: _cancelOpacity,
                actionOpacity: _actionOpacity,
                dotsOpacity: _dotsOpacity,
                doneOpacity: _doneOpacity,
                checkProgress: _checkAnim.value,
                stopProgress: _stopIcoOpacity.value,
                spinAngle: _spinner.value * 2 * math.pi,
                micScale: _micScale.value,
                cancelScale: _cancelScale.value,
                actionScale: _actionScale.value,
                isDark: isDark,
                onMic: _open,
                onCancel: _cancel,
                onAction: _onAction,
                onMicPressDown: () => _micScale.target = 0.92,
                onMicPressUp: () => _micScale.target = 1.0,
                onCancelPressDown: () => _cancelScale.target = 0.92,
                onCancelPressUp: () => _cancelScale.target = 1.0,
                onActionPressDown: () => _actionScale.target = 0.92,
                onActionPressUp: () => _actionScale.target = 1.0,
              ),
            ),
          ],
        );
      },
    );

    if (widget.fill) {
      return SizedBox.expand(child: body);
    } else {
      return AspectRatio(
        aspectRatio: 16 / 10,
        child: ClipRRect(borderRadius: BorderRadius.circular(14), child: body),
      );
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sky painter (deterministic sum-of-sines sky)
// ─────────────────────────────────────────────────────────────────────────────

class _GlassPainter extends CustomPainter {
  const _GlassPainter(
    this.shader,
    this.rect,
    this.time,
    this.from,
    this.to,
    this.radius,
    this.dpr,
  );
  final ui.FragmentShader? shader;
  final Rect rect;
  final double time, from, to, radius, dpr;

  @override
  void paint(Canvas canvas, Size size) {
    final glass = shader;
    if (glass == null) {
      canvas.drawColor(
        Color.lerp(const Color(0xff2889c9), const Color(0xff101e40), to)!,
        BlendMode.srcOver,
      );
      return;
    }
    final values = [
      size.width,
      size.height,
      rect.center.dx,
      rect.center.dy,
      rect.width / 2,
      rect.height / 2,
      time,
      from,
      to,
      radius,
      from + (to - from) * (radius / 180).clamp(0.0, 1.0),
      dpr,
    ];
    for (int i = 0; i < values.length; i++) {
      glass.setFloat(i, values[i]);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = glass);
  }

  @override
  bool shouldRepaint(_GlassPainter old) =>
      shader != old.shader ||
      rect != old.rect ||
      time != old.time ||
      from != old.from ||
      to != old.to ||
      radius != old.radius ||
      dpr != old.dpr;
}

class _PillContents extends StatelessWidget {
  final _VoiceState state;
  const _PillContents({
    required this.state,
    required this.bars,
    required this.barLevels,
    required this.barIn,
    required this.micOpacity,
    required this.cancelOpacity,
    required this.actionOpacity,
    required this.dotsOpacity,
    required this.doneOpacity,
    required this.checkProgress,
    required this.stopProgress,
    required this.spinAngle,
    required this.micScale,
    required this.cancelScale,
    required this.actionScale,
    required this.isDark,
    required this.onMic,
    required this.onCancel,
    required this.onAction,
    required this.onMicPressDown,
    required this.onMicPressUp,
    required this.onCancelPressDown,
    required this.onCancelPressUp,
    required this.onActionPressDown,
    required this.onActionPressUp,
  });

  final int bars;
  final List<double> barLevels;
  final List<double> barIn;
  final AnimationController micOpacity;
  final AnimationController cancelOpacity;
  final AnimationController actionOpacity;
  final AnimationController dotsOpacity;
  final AnimationController doneOpacity;
  final double checkProgress;
  final double stopProgress;
  final double spinAngle;
  final double micScale;
  final double cancelScale;
  final double actionScale;
  final bool isDark;
  final VoidCallback onMic;
  final VoidCallback onCancel;
  final VoidCallback onAction;
  final VoidCallback onMicPressDown;
  final VoidCallback onMicPressUp;
  final VoidCallback onCancelPressDown;
  final VoidCallback onCancelPressUp;
  final VoidCallback onActionPressDown;
  final VoidCallback onActionPressUp;

  // bar color
  Color get _barColor =>
      isDark ? const Color(0xffe9f2ff) : const Color(0xff050b14);
  // X button colors
  Color get _xBg => isDark ? const Color(0xffeef4ff) : const Color(0xff060606);
  Color get _xInk => isDark ? const Color(0xff07101f) : const Color(0xffffffff);
  // action button
  Color get _actBg =>
      isDark ? const Color(0x1fffffff) : const Color(0x4cffffff);
  Color get _actInk =>
      isDark ? const Color(0xffdce9ff) : const Color(0xff0b2440);

  static final _envelope = List.generate(
    _LiquidVoiceWidgetState._bars,
    (i) =>
        0.45 +
        0.55 * math.sin(math.pi * (i + 0.5) / _LiquidVoiceWidgetState._bars),
  );

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // ── mic button (center, idle) ──────────────────────────────────────
        Positioned.fill(
          child: Center(
            child: AnimatedBuilder(
              animation: micOpacity,
              builder: (_, child) => IgnorePointer(
                ignoring: state != _VoiceState.idle || micOpacity.value == 0,
                child: Opacity(
                  opacity: micOpacity.value,
                  child: Transform.scale(
                    scale: micScale * (0.6 + 0.4 * micOpacity.value),
                    child: _XButton(
                      size: 46,
                      bg: _xBg,
                      ink: _xInk,
                      onTap: onMic,
                      onPressDown: onMicPressDown,
                      onPressUp: onMicPressUp,
                      child: const _MicIcon(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // ── cancel button (left) ───────────────────────────────────────────
        Positioned(
          left: 19,
          top: 0,
          bottom: 0,
          child: Center(
            child: AnimatedBuilder(
              animation: cancelOpacity,
              builder: (_, child) => IgnorePointer(
                ignoring: state == _VoiceState.idle || cancelOpacity.value == 0,
                child: Opacity(
                  opacity: cancelOpacity.value,
                  child: Transform(
                    alignment: Alignment.center,
                    transform:
                        Matrix4.translationValues(
                          -12 * (1 - cancelOpacity.value),
                          0,
                          0,
                        )..scaleByDouble(
                          cancelScale * (0.6 + 0.4 * cancelOpacity.value),
                          cancelScale * (0.6 + 0.4 * cancelOpacity.value),
                          1,
                          1,
                        ),
                    child: _XButton(
                      size: 46,
                      bg: _xBg,
                      ink: _xInk,
                      onTap: onCancel,
                      onPressDown: onCancelPressDown,
                      onPressUp: onCancelPressUp,
                      child: const _XIcon(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // ── waveform bars (center) ─────────────────────────────────────────
        Positioned.fill(
          child: IgnorePointer(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: 140,
                  height: 28,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: List.generate(bars, (i) {
                      final k = barIn[i];
                      final envH = 3.5 + _envelope[i] * barLevels[i] * 24 * k;
                      return Container(
                        width: 2.2,
                        height: envH.clamp(2.0, 28.0),
                        margin: const EdgeInsets.symmetric(horizontal: 1.75),
                        decoration: BoxDecoration(
                          color: _barColor.withValues(
                            alpha: math.min(1.0, k * 1.4),
                          ),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),

        // ── 3-dot spinner (center) ─────────────────────────────────────────
        Positioned.fill(
          child: IgnorePointer(
            child: Center(
              child: AnimatedBuilder(
                animation: dotsOpacity,
                builder: (_, child) => Opacity(
                  opacity: dotsOpacity.value,
                  child: Transform.rotate(
                    angle: spinAngle,
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CustomPaint(
                        painter: _DotsSpinnerPainter(color: _barColor),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // ── done / checkmark (center) ──────────────────────────────────────
        Positioned.fill(
          child: IgnorePointer(
            child: Center(
              child: AnimatedBuilder(
                animation: doneOpacity,
                builder: (_, child) => Opacity(
                  opacity: doneOpacity.value,
                  child: SizedBox(
                    width: 21,
                    height: 21,
                    child: CustomPaint(
                      painter: _CheckPainter(
                        progress: checkProgress,
                        color: _barColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // ── action button (right) ──────────────────────────────────────────
        Positioned(
          right: 27,
          top: 0,
          bottom: 0,
          child: Center(
            child: AnimatedBuilder(
              animation: actionOpacity,
              builder: (_, child) => IgnorePointer(
                ignoring:
                    state == _VoiceState.idle ||
                    state == _VoiceState.done ||
                    actionOpacity.value == 0,
                child: Opacity(
                  opacity: actionOpacity.value,
                  child: Transform(
                    alignment: Alignment.center,
                    transform:
                        Matrix4.translationValues(
                          12 * (1 - actionOpacity.value),
                          0,
                          0,
                        )..scaleByDouble(
                          actionScale * (0.6 + 0.4 * actionOpacity.value),
                          actionScale * (0.6 + 0.4 * actionOpacity.value),
                          1,
                          1,
                        ),
                    child: GestureDetector(
                      onTap: onAction,
                      onTapDown: (_) => onActionPressDown(),
                      onTapUp: (_) => onActionPressUp(),
                      onTapCancel: onActionPressUp,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: _actBg,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDark
                                ? const Color(0x47ffffff)
                                : const Color(0x8cffffff),
                            width: 1,
                          ),
                        ),
                        child: Center(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Opacity(
                                opacity: 1 - stopProgress,
                                child: Transform.rotate(
                                  angle: math.pi * stopProgress / 2,
                                  child: Transform.scale(
                                    scale: 1 - 0.5 * stopProgress,
                                    child: _SendIcon(color: _actInk),
                                  ),
                                ),
                              ),
                              Opacity(
                                opacity: stopProgress,
                                child: Transform.scale(
                                  scale: 0.5 + 0.5 * stopProgress,
                                  child: _StopIcon(color: _actInk),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Small widgets / painters
// ─────────────────────────────────────────────────────────────────────────────

class _XButton extends StatelessWidget {
  const _XButton({
    required this.size,
    required this.bg,
    required this.ink,
    required this.onTap,
    required this.onPressDown,
    required this.onPressUp,
    required this.child,
  });
  final double size;
  final Color bg;
  final Color ink;
  final VoidCallback onTap;
  final VoidCallback onPressDown;
  final VoidCallback onPressUp;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onTapDown: (_) => onPressDown(),
      onTapUp: (_) => onPressUp(),
      onTapCancel: onPressUp,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Center(
          child: IconTheme(
            data: IconThemeData(color: ink),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _MicIcon extends StatelessWidget {
  const _MicIcon();
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(20, 20),
      painter: _MicPainter(color: IconTheme.of(context).color ?? Colors.white),
    );
  }
}

class _MicPainter extends CustomPainter {
  const _MicPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final sx = size.width / 24;
    final sy = size.height / 24;

    // mic body rect(9,2.5,6,12,rx3)
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(9 * sx, 2.5 * sy, 6 * sx, 12 * sy),
      Radius.circular(3 * math.min(sx, sy)),
    );
    canvas.drawRRect(bodyRect, paint);

    // arc path: M5 11a7 7 0 0 0 14 0
    final arcPath = Path();
    arcPath.moveTo(5 * sx, 11 * sy);
    arcPath.arcToPoint(
      Offset(19 * sx, 11 * sy),
      radius: Radius.circular(7 * math.min(sx, sy)),
      clockwise: false,
    );
    // M12 18v3.5
    arcPath.moveTo(12 * sx, 18 * sy);
    arcPath.lineTo(12 * sx, 21.5 * sy);
    canvas.drawPath(arcPath, paint);
  }

  @override
  bool shouldRepaint(_MicPainter old) => old.color != color;
}

class _XIcon extends StatelessWidget {
  const _XIcon();
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(21, 21),
      painter: _XPainter(color: IconTheme.of(context).color ?? Colors.white),
    );
  }
}

class _XPainter extends CustomPainter {
  const _XPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final sx = size.width / 24;
    final sy = size.height / 24;
    canvas.drawLine(Offset(6 * sx, 6 * sy), Offset(18 * sx, 18 * sy), paint);
    canvas.drawLine(Offset(18 * sx, 6 * sy), Offset(6 * sx, 18 * sy), paint);
  }

  @override
  bool shouldRepaint(_XPainter old) => old.color != color;
}

class _SendIcon extends StatelessWidget {
  const _SendIcon({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(18, 18),
    painter: _SendPainter(color: color),
  );
}

class _SendPainter extends CustomPainter {
  const _SendPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final sx = size.width / 24;
    final sy = size.height / 24;
    final path = Path();
    // M12 19V5
    path.moveTo(12 * sx, 19 * sy);
    path.lineTo(12 * sx, 5 * sy);
    // M6 11l6-6 6 6
    path.moveTo(6 * sx, 11 * sy);
    path.lineTo(12 * sx, 5 * sy);
    path.lineTo(18 * sx, 11 * sy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SendPainter old) => old.color != color;
}

class _StopIcon extends StatelessWidget {
  const _StopIcon({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(18, 18),
    painter: _StopPainter(color: color),
  );
}

class _StopPainter extends CustomPainter {
  const _StopPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;
    final sx = size.width / 24;
    final sy = size.height / 24;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(5.5 * sx, 5.5 * sy, 13 * sx, 13 * sy),
        Radius.circular(2.5 * math.min(sx, sy)),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_StopPainter old) => old.color != color;
}

class _DotsSpinnerPainter extends CustomPainter {
  const _DotsSpinnerPainter({required this.color});
  final Color color;

  static const _dots = [
    (angle: -120.0, size: 4.4),
    (angle: -78.0, size: 3.7),
    (angle: -36.0, size: 4.4),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    const r = 6.6;

    for (final d in _dots) {
      final rad = d.angle * math.pi / 180;
      final x = cx + math.cos(rad) * r;
      final y = cy + math.sin(rad) * r;
      canvas.drawCircle(Offset(x, y), d.size / 2, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_DotsSpinnerPainter old) => old.color != color;
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final sx = size.width / 24;
    final sy = size.height / 24;

    // d="M5 12.5l4.5 4.5L19 7.5"
    final fullPath = Path();
    fullPath.moveTo(5 * sx, 12.5 * sy);
    fullPath.lineTo(9.5 * sx, 17 * sy);
    fullPath.lineTo(19 * sx, 7.5 * sy);

    final metrics = fullPath.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final total = metrics.fold(0.0, (s, m) => s + m.length);
    final drawn = total * progress;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    var remaining = drawn;
    for (final metric in metrics) {
      final extract = math.min(remaining, metric.length);
      if (extract > 0) {
        canvas.drawPath(metric.extractPath(0, extract), paint);
      }
      remaining -= extract;
      if (remaining <= 0) break;
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.progress != progress || old.color != color;
}

// ─────────────────────────────────────────────────────────────────────────────
// Spring physics helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Lightweight spring drive — integrates a SpringSimulation each tick.
class _SpringDrive {
  _SpringDrive({
    required double from,
    required double to,
    required double velocity,
    double stiffness = 260,
    double damping = 24,
  }) : _target = to {
    _sim = SpringSimulation(
      SpringDescription(mass: 1, stiffness: stiffness, damping: damping),
      from,
      to,
      velocity,
    );
  }

  final double _target;
  late final SpringSimulation _sim;
  double _t = 0;
  bool done = false;

  double get value => done ? _target : _sim.x(_t);
  double get velocity => done ? 0 : _sim.dx(_t);

  void tick(double dt) {
    if (done) return;
    _t += dt;
    if (_sim.isDone(_t)) done = true;
  }
}

/// A value that springs toward a target — for button press scale.
class _SpringValue {
  _SpringValue(double initial) : value = initial, _target = initial;

  double value;
  double _target;
  _SpringDrive? _drive;

  set target(double t) {
    if (t == _target) return;
    _target = t;
    _drive = _SpringDrive(
      from: value,
      to: t,
      velocity: _drive?.velocity ?? 0,
      stiffness: 500,
      damping: 28,
    );
  }

  void tick(double dt) {
    final d = _drive;
    if (d == null) return;
    d.tick(dt);
    value = d.value;
    if (d.done) _drive = null;
  }
}
