// Lucian UX/UI Prompt #256 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#256
/// Count-up site preloader
/// Origin: adapted from Lucian UX/UI Prompt #256
/// Deps: Flutter only
/// Flutter: 3.44.5
/// Entry file. Copy this file into another Flutter project to use it.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Counts to 100 and opens a split curtain over a staggered portfolio reveal.
class CountUpSitePreloader extends StatefulWidget {
  const CountUpSitePreloader({
    super.key,
    required this.brand,
    required this.headline,
    required this.caption,
    this.navigationLabels = const [],
    this.hero,
    this.loadingLabel = 'Loading work',
    this.reloadLabel = 'Reload',
    this.showReload = true,
    this.onReload,
    this.seed = 256,
    this.animate = true,
    this.frozenAt,
  });

  final String brand;
  final String headline;
  final String caption;
  final List<String> navigationLabels;
  final Widget? hero;
  final String loadingLabel;
  final String reloadLabel;
  final bool showReload;
  final VoidCallback? onReload;
  final int seed;
  final bool animate;

  /// Samples the initial seeded timeline at this many seconds, without a ticker.
  final double? frozenAt;

  @override
  State<CountUpSitePreloader> createState() => _CountUpSitePreloaderState();
}

const _paper = Color(0xfff4f1ea);
const _ink = Color(0xff1c1a17);
const _radius = BorderRadius.all(Radius.circular(30));
const _ease = Cubic(.25, .1, .25, 1);
const _siteEase = Cubic(.2, .8, .2, 1);
const _curtainEase = Cubic(.76, 0, .24, 1);
const _reloadDelay = 600;

class _CountSequence {
  _CountSequence(int seed) {
    // Park–Miller uses integer products that are also exact on the web.
    const modulus = 2147483647;
    var state = (seed - 1) % (modulus - 1) + 1;
    double next() {
      state = state * 16807 % modulus;
      return state / modulus;
    }

    var time = 0;
    var value = 0;
    while (value < 100) {
      if (next() >= .18) {
        value = math.min(
          100,
          value + 2 + (next() * (value > 80 ? 4 : 9)).floor(),
        );
      }
      steps.add((time: time, value: value));
      if (value < 100) time += next() < .12 ? 260 : 45;
    }
  }

  final steps = <({int time, int value})>[];

  int get revealAt => steps.last.time + 300;
  int get endAt => revealAt + 1450;

  _PreloaderFrame sample(double time) => _PreloaderFrame(
    progress: steps.lastWhere((step) => step.time <= time).value,
    sinceReveal: time - revealAt,
  );
}

// Time values are milliseconds relative to the start of the curtain reveal.
class _PreloaderFrame {
  const _PreloaderFrame({
    required this.progress,
    required this.sinceReveal,
    this.snapped = false,
  });

  final int progress;
  final double sinceReveal;
  final bool snapped;

  bool get opened => sinceReveal >= 0;
  double get curtain => _phase(0, 900, _curtainEase);
  double get counterOpacity => 1 - _phase(0, 300, _ease);
  double get photoScale => 1 + .08 * (1 - _phase(250, 1200, _siteEase));
  double get photoInset => 1 - _phase(250, 1100, _siteEase);
  double get reloadOpacity {
    if (sinceReveal < _reloadDelay) return 0;
    return snapped ? 1 : _phase(_reloadDelay, 300, _ease);
  }

  double opacityAt(int delay) => _phase(delay, 600, _ease);
  double offsetAt(int delay) => 16 * (1 - _phase(delay, 800, _siteEase));

  double _phase(int delay, int duration, Curve curve) => snapped
      ? 1
      : curve.transform(((sinceReveal - delay) / duration).clamp(0.0, 1.0));
}

class _CountUpSitePreloaderState extends State<CountUpSitePreloader>
    with SingleTickerProviderStateMixin {
  late _CountSequence _sequence;
  late _CountSequence _initialSequence;
  Ticker? _ticker;
  Duration _lastTick = Duration.zero;
  int _run = 0;
  double _elapsedMs = 0;
  bool _reducedMotion = false;
  bool _tickerEnabled = true;

  bool get _frozen => widget.frozenAt != null;
  int get _endAt {
    if (!widget.animate) return 0;
    if (_reducedMotion) return widget.showReload ? _reloadDelay : 0;
    return _sequence.endAt;
  }

  _PreloaderFrame get _frame {
    if (widget.frozenAt case final time?) {
      final ms = time.isNaN ? 0.0 : (time * 1000).clamp(0.0, double.infinity);
      return _initialSequence.sample(ms);
    }
    if (!widget.animate || _reducedMotion) {
      return _PreloaderFrame(
        progress: 100,
        sinceReveal: widget.animate ? _elapsedMs : _reloadDelay.toDouble(),
        snapped: true,
      );
    }
    return _sequence.sample(_elapsedMs);
  }

  @override
  void initState() {
    super.initState();
    _sequence = _initialSequence = _CountSequence(widget.seed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (_reducedMotion && !reduced) _elapsedMs = _sequence.endAt.toDouble();
    _reducedMotion = reduced;
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _syncTicker();
  }

  @override
  void didUpdateWidget(CountUpSitePreloader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.seed != oldWidget.seed) {
      _run = 0;
      _sequence = _initialSequence = _CountSequence(widget.seed);
      _elapsedMs = 0;
    } else if (!oldWidget.animate && widget.animate) {
      _elapsedMs = _sequence.endAt.toDouble();
    }
    _syncTicker();
  }

  void _syncTicker() {
    if (_frozen || !_tickerEnabled || _elapsedMs >= _endAt) {
      _ticker?.stop();
    } else if (!(_ticker?.isActive ?? false)) {
      _lastTick = Duration.zero;
      (_ticker ??= createTicker(_tick)).start();
    }
  }

  void _tick(Duration elapsed) {
    final delta = (elapsed - _lastTick).inMicroseconds.clamp(0, 64000) / 1000;
    _lastTick = elapsed;
    final end = _endAt.toDouble();
    setState(() => _elapsedMs = math.min(end, _elapsedMs + delta));
    if (_elapsedMs >= end) _ticker?.stop();
  }

  void _reload() {
    _ticker?.stop();
    setState(() {
      _run++;
      _sequence = _CountSequence(widget.seed + _run);
      _elapsedMs = 0;
    });
    _syncTicker();
    widget.onReload?.call();
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frame = _frame;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final canReload = !_frozen && frame.reloadOpacity > 0;
    return SizedBox.square(
      dimension: 340,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _paper,
          borderRadius: _radius,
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
          borderRadius: _radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                ignoring: !frame.opened,
                child: _Portfolio(
                  frame: frame,
                  brand: widget.brand,
                  headline: widget.headline,
                  caption: widget.caption,
                  navigationLabels: widget.navigationLabels,
                  hero: widget.hero,
                ),
              ),
              if (frame.curtain < 1)
                _Curtain(
                  frame: frame,
                  brand: widget.brand,
                  label: widget.loadingLabel,
                ),
              if (widget.showReload)
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: Opacity(
                    opacity: frame.reloadOpacity,
                    child: ExcludeFocus(
                      excluding: !canReload,
                      child: ExcludeSemantics(
                        excluding: !canReload,
                        child: IgnorePointer(
                          ignoring: !canReload,
                          child: _ReloadButton(
                            label: widget.reloadLabel,
                            onPressed: _reload,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Portfolio extends StatelessWidget {
  const _Portfolio({
    required this.frame,
    required this.brand,
    required this.headline,
    required this.caption,
    required this.navigationLabels,
    required this.hero,
  });

  final _PreloaderFrame frame;
  final String brand;
  final String headline;
  final String caption;
  final List<String> navigationLabels;
  final Widget? hero;

  Widget _entrance(int delay, Widget child) => Transform.translate(
    offset: Offset(0, frame.offsetAt(delay)),
    child: Opacity(opacity: frame.opacityAt(delay), child: child),
  );

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        top: 18,
        left: 18,
        right: 18,
        child: _entrance(
          150,
          Row(
            children: [
              Expanded(
                child: Text(
                  brand,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text(13, FontWeight.w900, tracking: -.26),
                ),
              ),
              for (final label in navigationLabels)
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    label,
                    style: _text(
                      11,
                      FontWeight.w800,
                      color: const Color(0xff5e5a52),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      Positioned(
        top: 52,
        left: 18,
        right: 18,
        height: 150,
        child: Opacity(
          opacity: frame.opacityAt(250),
          child: Transform.scale(
            scale: frame.photoScale,
            child: ClipRRect(
              clipper: _PhotoClip(frame.photoInset),
              child: hero ?? const CustomPaint(painter: _PortfolioArt()),
            ),
          ),
        ),
      ),
      Positioned(
        top: 214,
        left: 18,
        right: 18,
        child: _entrance(
          450,
          Semantics(
            header: true,
            child: Text(
              headline,
              style: _text(26, FontWeight.w900, tracking: -1.04, height: 1.12),
            ),
          ),
        ),
      ),
      Positioned(
        bottom: 20,
        left: 18,
        child: _entrance(
          600,
          Text(
            caption,
            style: _text(10.5, FontWeight.w700, color: const Color(0xff7a746a)),
          ),
        ),
      ),
    ],
  );
}

class _PhotoClip extends CustomClipper<RRect> {
  const _PhotoClip(this.inset);

  final double inset;

  @override
  RRect getClip(Size size) => RRect.fromRectAndRadius(
    Rect.fromLTWH(
      size.width * .08 * inset,
      size.height * .12 * inset,
      size.width * (1 - .16 * inset),
      size.height * (1 - .24 * inset),
    ),
    const Radius.circular(14),
  );

  @override
  bool shouldReclip(_PhotoClip oldClipper) => inset != oldClipper.inset;
}

class _PortfolioArt extends CustomPainter {
  const _PortfolioArt();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    const angle = 160 * math.pi / 180;
    final direction = Offset(math.sin(angle), -math.cos(angle));
    final radius = (size.width * direction.dx + size.height * direction.dy) / 2;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.linear(
          bounds.center - direction * radius,
          bounds.center + direction * radius,
          const [Color(0xffd8c3a5), Color(0xff8e7c68), Color(0xff4b4037)],
          const [0, .6, 1],
        ),
    );
    final arch = Rect.fromLTWH(
      size.width * .18,
      size.height * .22,
      size.width * .4,
      size.height * .78,
    );
    final curve = Radius.circular(math.min(80, arch.width / 2));
    final shape = RRect.fromRectAndCorners(
      arch,
      topLeft: curve,
      topRight: curve,
    );
    canvas.drawRRect(
      shape.deflate(6).shift(const Offset(60, 20)),
      Paint()..color = const Color(0xffb9a386),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = ui.Gradient.linear(arch.topCenter, arch.bottomCenter, const [
          Color(0xffefe6d8),
          Color(0xffcdbba2),
        ]),
    );
    canvas.drawCircle(
      Offset(size.width * .88 - 17, size.height * .16 + 17),
      17,
      Paint()..color = const Color(0xfff7ebd3).withValues(alpha: .9),
    );
  }

  @override
  bool shouldRepaint(_PortfolioArt oldDelegate) => false;
}

class _Curtain extends StatelessWidget {
  const _Curtain({
    required this.frame,
    required this.brand,
    required this.label,
  });

  final _PreloaderFrame frame;
  final String brand;
  final String label;

  Widget _half(Alignment alignment, double direction) => Align(
    alignment: alignment,
    child: FractionallySizedBox(
      widthFactor: 1,
      heightFactor: .505,
      child: FractionalTranslation(
        translation: Offset(0, direction * 1.01 * frame.curtain),
        child: const ColoredBox(color: _ink),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      excluding: frame.opened,
      child: Semantics(
        container: true,
        role: ui.SemanticsRole.progressBar,
        label: label,
        value: '${frame.progress}',
        minValue: '0',
        maxValue: '100',
        child: ExcludeSemantics(
          child: Stack(
            fit: StackFit.expand,
            children: [
              _half(Alignment.topCenter, -1),
              _half(Alignment.bottomCenter, 1),
              Positioned(
                top: 20,
                left: 20,
                right: 20,
                child: Opacity(
                  opacity: frame.counterOpacity,
                  child: Text(
                    brand,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _text(13, FontWeight.w900, color: _paper),
                  ),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 26,
                child: Opacity(
                  opacity: frame.counterOpacity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: _text(
                          10.5,
                          FontWeight.w700,
                          color: const Color(0xffa8a196),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Transform.translate(
                            // Align the digits to the browser's inline baseline.
                            offset: const Offset(0, 8),
                            child: Text(
                              '${frame.progress}',
                              style:
                                  _text(
                                    74,
                                    FontWeight.w900,
                                    color: _paper,
                                    height: .9,
                                    tracking: 0,
                                  ).copyWith(
                                    fontFeatures: const [
                                      ui.FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '%',
                            style: _text(
                              24,
                              FontWeight.w900,
                              color: _paper,
                              height: 1.02,
                              tracking: -3.7,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 2,
                        child: ColoredBox(
                          color: const Color(0x2ef4f1ea),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: frame.progress / 100,
                              heightFactor: 1,
                              child: const ColoredBox(color: _paper),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ReloadButton extends StatelessWidget {
  const _ReloadButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: ButtonStyle(
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      ),
      minimumSize: const WidgetStatePropertyAll(Size.zero),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
      backgroundColor: const WidgetStatePropertyAll(_ink),
      foregroundColor: const WidgetStatePropertyAll(_paper),
      textStyle: WidgetStatePropertyAll(
        _text(10.5, FontWeight.w800).copyWith(
          fontFamily: Theme.of(context).textTheme.labelLarge?.fontFamily,
        ),
      ),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      side: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.focused) &&
                FocusManager.instance.highlightMode ==
                    FocusHighlightMode.traditional
            ? const BorderSide(color: _paper, width: 2)
            : BorderSide.none,
      ),
      splashFactory: NoSplash.splashFactory,
    ),
    child: Text(label),
  );
}

TextStyle _text(
  double size,
  FontWeight weight, {
  Color color = _ink,
  double height = 1.33,
  double? tracking,
}) => TextStyle(
  color: color,
  fontSize: size,
  height: height,
  fontWeight: weight,
  letterSpacing: tracking ?? -size * .01,
);
