// Lucian UX/UI Prompt #383 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#383
/// Liquid-wave onboarding
/// Origin: adapted from Lucian UX/UI Prompt #383
/// Deps: Flutter only
/// Flutter: 3.44.5
/// Entry file. Copy this file into another Flutter project to use it.
library;

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Content and background for one onboarding page.
@immutable
class LiquidOnboardingPage {
  const LiquidOnboardingPage({
    required this.title,
    required this.description,
    required this.color,
    required this.illustration,
  });

  final String title;
  final String description;
  final Color color;

  /// Decorative content displayed in a 170 × 170 box.
  final Widget illustration;
}

/// Pages that advance behind a rising wave of the next page's color.
class LiquidWaveOnboarding extends StatefulWidget {
  const LiquidWaveOnboarding({
    super.key,
    required this.pages,
    this.initialPage = 0,
    this.nextLabel = 'Next',
    this.skipLabel = 'Skip',
    this.getStartedLabel = 'Get started',
    this.onPageChanged,
    this.onGetStarted,
    this.animate = true,
    this.frozenAt,
  });

  final List<LiquidOnboardingPage> pages;
  final int initialPage;
  final String nextLabel;
  final String skipLabel;
  final String getStartedLabel;
  final ValueChanged<int>? onPageChanged;
  final VoidCallback? onGetStarted;
  final bool animate;

  /// Seconds into one Next transition from [initialPage]. Sampling is static.
  final double? frozenAt;

  @override
  State<LiquidWaveOnboarding> createState() => _LiquidWaveOnboardingState();
}

const _waveMs = 1100;
const _settleMs = 820;
const _delays = [0, 60, 120];
const _spring = Cubic(.34, 1.45, .64, 1);
const _ease = Cubic(.25, .1, .25, 1);
const _rest = (opacity: 1.0, dy: 0.0);
typedef _Pose = ({double opacity, double dy});

double _phase(double elapsed, int duration, Curve curve) =>
    curve.transform((elapsed / duration).clamp(0.0, 1.0));

List<double> _crestAt(double elapsed) {
  final k = (elapsed / _waveMs).clamp(0.0, 1.0);
  final tail = 1 - k;
  final eased = k < .5 ? 2 * k * k : 1 - 2 * tail * tail;
  final base = 520 - eased * 600;
  final amplitude = 26 * math.sin(k * math.pi);
  return List.generate(31, (index) {
    final x = index * 10;
    final y =
        base +
        math.sin(x / 38 + k * 9) * amplitude +
        math.sin(x / 17 - k * 6) * amplitude * .35;
    return (y * 10).roundToDouble() / 10;
  });
}

class _OnboardingFrame {
  const _OnboardingFrame({
    required this.page,
    required this.previousPage,
    required this.sinceLanding,
    this.waveTo,
    this.waveElapsed = 0,
    this.outgoingStart = const [_rest, _rest, _rest],
    this.reduced = false,
  });

  final int page;
  final int previousPage;
  final double sinceLanding;
  final int? waveTo;
  final double waveElapsed;
  final List<_Pose> outgoingStart;
  final bool reduced;

  _Pose pose(int item) {
    if (waveTo != null) {
      final start = outgoingStart[item];
      final elapsed = waveElapsed - _delays[item];
      return (
        opacity: start.opacity * (1 - _phase(elapsed, 450, _ease)),
        dy: lerpDouble(start.dy, -20, _phase(elapsed, 700, _spring))!,
      );
    }
    final elapsed = sinceLanding - _delays[item];
    if (reduced) return (opacity: elapsed >= 0 ? 1 : 0, dy: 0);
    return (
      opacity: _phase(elapsed, 450, _ease),
      dy: 30 * (1 - _phase(elapsed, 700, _spring)),
    );
  }

  double dotWidth(int index) => lerpDouble(
    index == previousPage ? 24 : 8,
    index == page ? 24 : 8,
    reduced ? 1 : _phase(sinceLanding, 450, _spring),
  )!;

  Color dotColor(int index) => Color.lerp(
    index == previousPage ? Colors.white : const Color(0x66ffffff),
    index == page ? Colors.white : const Color(0x66ffffff),
    reduced ? 1 : _phase(sinceLanding, 300, _ease),
  )!;

  Color buttonColor(List<LiquidOnboardingPage> pages) => Color.lerp(
    pages[previousPage].color,
    pages[page].color,
    reduced ? 1 : _phase(sinceLanding, 400, _ease),
  )!;
}

class _LiquidWaveOnboardingState extends State<LiquidWaveOnboarding>
    with SingleTickerProviderStateMixin {
  late int _page;
  late int _previousPage;
  int? _waveTo;
  double _waveElapsed = 0;
  double _sinceLanding = _settleMs.toDouble();
  List<_Pose> _outgoingStart = const [_rest, _rest, _rest];
  Ticker? _ticker;
  Duration _lastTick = Duration.zero;
  bool _tickerEnabled = true;
  bool _reduced = false;

  bool get _frozen => widget.frozenAt != null;
  bool get _motion => widget.animate && !_reduced;
  int get _initial =>
      widget.initialPage.clamp(0, math.max(0, widget.pages.length - 1));
  int get _settleTime => !widget.animate
      ? 0
      : _reduced
      ? _delays.last
      : _settleMs;

  @override
  void initState() {
    super.initState();
    _page = _previousPage = _initial;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced && !reduced) _sinceLanding = _settleMs.toDouble();
    _reduced = reduced;
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _updateMotionPreference();
  }

  @override
  void didUpdateWidget(LiquidWaveOnboarding oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pages.length != widget.pages.length ||
        oldWidget.initialPage != widget.initialPage) {
      _page = _previousPage = _initial;
      _waveTo = null;
      _sinceLanding = _settleMs.toDouble();
    }
    _updateMotionPreference();
  }

  void _updateMotionPreference() {
    if (!_motion && !_frozen) {
      if (_waveTo case final destination?) {
        _land(destination, 0);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onPageChanged?.call(destination);
        });
      }
      if (!widget.animate) _sinceLanding = _settleMs.toDouble();
    }
    _syncTicker();
  }

  _OnboardingFrame get _frame {
    if (widget.frozenAt case final t? when widget.pages.length > 1) {
      final elapsed = t.isNaN ? 0.0 : (t * 1000).clamp(0.0, double.infinity);
      final next = (_initial + 1) % widget.pages.length;
      return elapsed < _waveMs
          ? _OnboardingFrame(
              page: _initial,
              previousPage: _initial,
              sinceLanding: _settleMs.toDouble(),
              waveTo: next,
              waveElapsed: elapsed,
            )
          : _OnboardingFrame(
              page: next,
              previousPage: _initial,
              sinceLanding: elapsed - _waveMs,
            );
    }
    return _OnboardingFrame(
      page: _page,
      previousPage: _previousPage,
      sinceLanding: _sinceLanding,
      waveTo: _waveTo,
      waveElapsed: _waveElapsed,
      outgoingStart: _outgoingStart,
      reduced: !_motion,
    );
  }

  void _syncTicker() {
    if (_frozen ||
        !_tickerEnabled ||
        (_waveTo == null && _sinceLanding >= _settleTime)) {
      _ticker?.stop();
    } else if (!(_ticker?.isActive ?? false)) {
      _lastTick = Duration.zero;
      (_ticker ??= createTicker(_tick)).start();
    }
  }

  void _tick(Duration elapsed) {
    final delta = (elapsed - _lastTick).inMicroseconds.clamp(0, 64000) / 1000;
    _lastTick = elapsed;
    int? changed;
    setState(() {
      _sinceLanding = math.min(_settleMs.toDouble(), _sinceLanding + delta);
      if (_waveTo case final destination?) {
        _waveElapsed += delta;
        if (_waveElapsed >= _waveMs) {
          _land(destination, _waveElapsed - _waveMs);
          changed = destination;
        }
      }
    });
    _syncTicker();
    if (changed case final page?) widget.onPageChanged?.call(page);
  }

  void _land(int destination, double elapsed) {
    _previousPage = _page;
    _page = destination;
    _waveTo = null;
    _sinceLanding = widget.animate ? elapsed : _settleMs.toDouble();
  }

  void _go(int destination) {
    if (_frozen || _waveTo != null || _page == destination) return;
    if (!_motion) {
      setState(() => _land(destination, 0));
      _syncTicker();
      widget.onPageChanged?.call(destination);
      return;
    }
    final visible = _frame;
    setState(() {
      _outgoingStart = List.generate(_delays.length, visible.pose);
      _waveTo = destination;
      _waveElapsed = 0;
    });
    _syncTicker();
  }

  void _next() {
    if (_frozen || _waveTo != null) return;
    final last = _page == widget.pages.length - 1;
    _go((_page + 1) % widget.pages.length);
    if (last) widget.onGetStarted?.call();
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.pages.isEmpty) return const SizedBox.shrink();
    final frame = _frame;
    final page = widget.pages[frame.page];
    final dark = Theme.of(context).brightness == Brightness.dark;
    const radius = BorderRadius.all(Radius.circular(36));
    return SizedBox(
      width: 300,
      height: 500,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: page.color,
          boxShadow: [
            BoxShadow(
              color: dark ? const Color(0x14ffffff) : const Color(0x1716151b),
              spreadRadius: 1,
            ),
            BoxShadow(
              color: dark ? const Color(0xb8000000) : const Color(0x4d281e50),
              offset: const Offset(0, 30),
              blurRadius: 60,
              spreadRadius: -36,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: IgnorePointer(
            ignoring: _frozen,
            child: ExcludeFocus(
              excluding: _frozen,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (frame.waveTo case final to?)
                    CustomPaint(
                      painter: _WavePainter(
                        _crestAt(frame.waveElapsed),
                        widget.pages[to].color,
                      ),
                    ),
                  Positioned(
                    top: 70,
                    left: 26,
                    right: 26,
                    child: _PageContent(page: page, frame: frame),
                  ),
                  Positioned(
                    top: 18,
                    right: 18,
                    child: _OnboardingButton(
                      label: widget.skipLabel,
                      onPressed: () => _go(widget.pages.length - 1),
                    ),
                  ),
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 26,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: _PageDots(
                            frame: frame,
                            count: widget.pages.length,
                          ),
                        ),
                        _OnboardingButton(
                          label: frame.page == widget.pages.length - 1
                              ? widget.getStartedLabel
                              : widget.nextLabel,
                          color: frame.buttonColor(widget.pages),
                          animate: _motion && !_frozen,
                          onPressed: _next,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PageContent extends StatelessWidget {
  const _PageContent({required this.page, required this.frame});

  final LiquidOnboardingPage page;
  final _OnboardingFrame frame;

  Widget _move(int index, Widget child) {
    final pose = frame.pose(index);
    return Transform.translate(
      offset: Offset(0, pose.dy),
      child: Opacity(opacity: pose.opacity, child: child),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    label: '${page.title}. ${page.description}',
    child: ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _move(
            0,
            ExcludeFocus(
              child: IgnorePointer(
                child: SizedBox.square(
                  dimension: 170,
                  child: page.illustration,
                ),
              ),
            ),
          ),
          const SizedBox(height: 30),
          _move(
            1,
            Text(
              page.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                height: 32 / 24,
                fontWeight: FontWeight.w900,
                letterSpacing: -.96,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _move(
            2,
            Text(
              page.description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xd9ffffff),
                fontSize: 14.5,
                height: 1.6,
                fontWeight: FontWeight.w400,
                letterSpacing: -.145,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.frame, required this.count});

  final _OnboardingFrame frame;
  final int count;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        for (var i = 0; i < count; i++)
          Container(
            width: frame.dotWidth(i),
            height: 8,
            decoration: BoxDecoration(
              color: frame.dotColor(i),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    ),
  );
}

class _OnboardingButton extends StatefulWidget {
  const _OnboardingButton({
    required this.label,
    required this.onPressed,
    this.color,
    this.animate = false,
  });

  final String label;
  final VoidCallback onPressed;
  final Color? color;
  final bool animate;

  @override
  State<_OnboardingButton> createState() => _OnboardingButtonState();
}

class _OnboardingButtonState extends State<_OnboardingButton> {
  final _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = widget.color != null;
    final colors = Theme.of(context);
    final focusColor = colors.brightness == Brightness.dark
        ? const Color(0xffb7a4ff)
        : const Color(0xff6a57f2);
    final button = TextButton(
      statesController: _states,
      onPressed: widget.onPressed,
      style: ButtonStyle(
        padding: WidgetStatePropertyAll(
          primary
              ? const EdgeInsets.symmetric(horizontal: 22)
              : const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        ),
        minimumSize: WidgetStatePropertyAll(Size(0, primary ? 46 : 0)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
        backgroundColor: WidgetStatePropertyAll(
          primary ? Colors.white : Colors.transparent,
        ),
        foregroundColor: WidgetStatePropertyAll(
          widget.color ?? const Color(0xccffffff),
        ),
        textStyle: WidgetStatePropertyAll(
          TextStyle(
            fontFamily: colors.textTheme.labelLarge?.fontFamily,
            fontSize: primary ? 14 : 13,
            height: primary ? 1.35 : 17 / 13,
            fontWeight: primary ? FontWeight.w800 : FontWeight.w700,
            letterSpacing: primary ? -.14 : 0,
          ),
        ),
        shape: WidgetStatePropertyAll(
          primary
              ? const StadiumBorder()
              : const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(3)),
                ),
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        side: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.focused) &&
                  FocusManager.instance.highlightMode ==
                      FocusHighlightMode.traditional
              ? BorderSide(color: focusColor, width: 2)
              : BorderSide.none,
        ),
        splashFactory: NoSplash.splashFactory,
        animationDuration: Duration.zero,
      ),
      child: Text(widget.label, maxLines: 1),
    );
    if (!primary) return button;
    return ValueListenableBuilder(
      valueListenable: _states,
      child: button,
      builder: (context, states, child) => AnimatedScale(
        scale: states.contains(WidgetState.pressed) ? .94 : 1,
        duration: widget.animate
            ? const Duration(milliseconds: 350)
            : Duration.zero,
        curve: _spring,
        child: child,
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter(this.crest, this.color);

  final List<double> crest;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 300, size.height / 500);
    final path = Path()..moveTo(0, 520);
    for (var i = 0; i < crest.length; i++) {
      path.lineTo(i * 10.0, crest[i]);
    }
    path
      ..lineTo(300, 520)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) =>
      crest != oldDelegate.crest || color != oldDelegate.color;
}
