// Lucian UX/UI Prompt #258 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#258
/// Blur-up photo loading
/// Origin: adapted from Lucian Labs
/// Deps: flutter only
/// Flutter: 3.44.5
/// Entry file. Copy it into another Flutter project to use it.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class BlurUpPhoto {
  const BlurUpPhoto({
    required this.caption,
    required this.kilobytes,
    required this.image,
  }) : assert(kilobytes > 0);

  final String caption;
  final int kilobytes;

  /// Fills the tile. Use a cover fit for images with a fixed aspect ratio.
  final Widget image;
}

/// Four photos with simulated transfer progress and a blur-to-sharp reveal.
class BlurUpPhotoLoading extends StatefulWidget {
  const BlurUpPhotoLoading({
    super.key,
    required this.photos,
    this.title = 'Trip photos',
    this.initialSlowNetwork = false,
    this.animate = true,
    this.frozenAt,
  }) : assert(photos.length == 4);

  final List<BlurUpPhoto> photos;
  final String title;
  final bool initialSlowNetwork;
  final bool animate;

  /// Samples the initial load at this many seconds, without running a ticker.
  final double? frozenAt;

  @override
  State<BlurUpPhotoLoading> createState() => _BlurUpPhotoLoadingState();
}

const _ease = Cubic(.25, .1, .25, 1);
const _settle = Cubic(.2, .8, .2, 1);
const _toggle = Cubic(.3, 1.5, .5, 1);
const _spin = Cubic(.3, 1.3, .5, 1);

typedef _TileFrame = ({
  bool loading,
  double progress,
  double softness,
  double scale,
  double badgeOpacity,
  double barOpacity,
  double captionOpacity,
  double captionOffset,
  double shimmerPosition,
});

const _loadingFrame = (
  loading: true,
  progress: 0.0,
  softness: 1.0,
  scale: 1.15,
  badgeOpacity: 1.0,
  barOpacity: 1.0,
  captionOpacity: 0.0,
  captionOffset: 1.0,
  shimmerPosition: 1.3,
);

double _fraction(double elapsed, double duration) =>
    (elapsed / duration).clamp(0.0, 1.0);

double _transition({
  required double start,
  required double loadingValue,
  required double elapsed,
  required double completeAt,
  required double duration,
  double delay = 0,
  Cubic curve = _ease,
}) {
  double towardLoading(double time) {
    final t = curve.transform(_fraction(time - delay, duration));
    return start + (loadingValue - start) * t;
  }

  if (elapsed < completeAt) return towardLoading(elapsed);
  final from = towardLoading(completeAt);
  final ready = 1 - loadingValue;
  // CSS shortens a transition that reverses toward its starting endpoint.
  final reverseDuration = start == ready
      ? duration * (ready - from).abs()
      : duration;
  if (reverseDuration == 0) return ready;
  final t = curve.transform(
    _fraction(elapsed - completeAt - delay, reverseDuration),
  );
  return from + (ready - from) * t;
}

_TileFrame _sampleTile(
  int index,
  double ms, {
  required bool slow,
  required bool reduced,
  required _TileFrame start,
}) {
  final delay = (slow ? 150 : 60) * index.toDouble();
  final duration = slow
      ? 1800 + 900 * index.toDouble()
      : reduced
      ? 1.0
      : 420 + 240 * index.toDouble();
  final completeAt = delay + duration;
  final elapsed = ms - completeAt;
  final loading = elapsed < 0;
  final fraction = _fraction(ms - delay, duration);
  final progress = slow ? 1 - math.pow(1 - fraction, 1.6).toDouble() : fraction;
  return (
    loading: loading,
    progress: progress,
    softness: reduced
        ? (loading ? 1 : 0)
        : 1 - _ease.transform(_fraction(elapsed, 800)),
    scale:
        1 +
        .15 *
            (reduced
                ? (loading ? 1 : 0)
                : 1 - _settle.transform(_fraction(elapsed, 1000))),
    badgeOpacity: reduced
        ? (loading ? 1 : 0)
        : _transition(
            start: start.badgeOpacity,
            loadingValue: 1,
            elapsed: ms,
            completeAt: completeAt,
            duration: 300,
          ),
    barOpacity: _transition(
      start: start.barOpacity,
      loadingValue: 1,
      elapsed: ms,
      completeAt: completeAt,
      duration: reduced ? .001 : 300,
      delay: 300,
    ),
    captionOpacity: reduced
        ? (loading ? 0 : 1)
        : _transition(
            start: start.captionOpacity,
            loadingValue: 0,
            elapsed: ms,
            completeAt: completeAt,
            duration: 400,
            delay: 250,
          ),
    captionOffset: reduced
        ? (loading ? 1 : 0)
        : _transition(
            start: start.captionOffset,
            loadingValue: 1,
            elapsed: ms,
            completeAt: completeAt,
            duration: 500,
            delay: 250,
            curve: _settle,
          ),
    shimmerPosition: reduced ? 0 : 1.3 - 1.6 * (ms % 1400) / 1400,
  );
}

class _BlurUpPhotoLoadingState extends State<BlurUpPhotoLoading>
    with SingleTickerProviderStateMixin {
  Ticker? _ticker;
  late bool _slow = widget.initialSlowNetwork;
  late bool _slowForLoad = _slow;
  bool _reloadSpin = false;
  bool _reduced = false;
  double _ms = 0;
  Duration _lastTick = Duration.zero;
  List<_TileFrame>? _previousFrames;

  bool get _frozen => widget.frozenAt != null;
  bool get _selectedSlow => _frozen ? widget.initialSlowNetwork : _slow;
  bool get _live => widget.animate && !_frozen;
  double get _time => widget.frozenAt != null
      ? math.max(0, widget.frozenAt!) * 1000
      : widget.animate
      ? _ms
      : 6000;

  @override
  void initState() {
    super.initState();
    if (_live) (_ticker ??= createTicker(_tick)).start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(BlurUpPhotoLoading oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasLive = oldWidget.animate && oldWidget.frozenAt == null;
    if (wasLive && !_live) _ticker?.stop();
    if (!wasLive && _live) _beginLoad(spin: false);
  }

  void _tick(Duration elapsed) {
    // Avoid jumping across loading stages when the app or a preview resumes.
    final step = (elapsed - _lastTick).inMicroseconds / 1000;
    _lastTick = elapsed;
    setState(() => _ms += math.min(step, 64));
    final end = _slowForLoad ? 5950 : 2320;
    if (_ms >= end) _ticker?.stop();
  }

  _TileFrame _frame(int index) => _sampleTile(
    index,
    _time,
    slow: _frozen ? widget.initialSlowNetwork : _slowForLoad,
    reduced: _reduced,
    start: (_frozen ? null : _previousFrames?[index]) ?? _loadingFrame,
  );

  void _beginLoad({required bool spin}) {
    _previousFrames = spin ? List.generate(4, _frame) : null;
    _slowForLoad = _slow;
    _ms = 0;
    _lastTick = Duration.zero;
    _reloadSpin = spin;
    _ticker?.stop();
    if (_live) (_ticker ??= createTicker(_tick)).start();
  }

  double get _rotation {
    if (!_live || _reduced || !_reloadSpin) return 0;
    if (_ms <= 520) return _spin.transform(_fraction(_ms, 500));
    return 1 - _spin.transform(_fraction(_ms - 520, 500));
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = Color(dark ? 0xff13141c : 0xffffffff);
    final surface2 = Color(dark ? 0xff1a1b25 : 0xfff5f3ef);
    final surface3 = Color(dark ? 0xff252632 : 0xffeae7e1);
    final ink = Color(dark ? 0xfff4f0e8 : 0xff16151b);
    final ink2 = Color(dark ? 0xadf4f0e8 : 0xff57535f);
    final line = Color(dark ? 0x14ffffff : 0x1716151b);
    final accent = Color(dark ? 0xffb7a4ff : 0xff6a57f2);
    const radius = BorderRadius.all(Radius.circular(30));
    final motion = _live && !_reduced;

    Widget tile(int index) => _PhotoTile(
      photo: widget.photos[index],
      frame: _frame(index),
      background: surface2,
    );

    return SizedBox.square(
      dimension: 340,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox.square(
          dimension: 340,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(color: line, spreadRadius: 1),
                BoxShadow(
                  color: Color(dark ? 0xb8000000 : 0x4d281e50),
                  offset: const Offset(0, 30),
                  blurRadius: 60,
                  spreadRadius: -36,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: ColoredBox(
                color: surface,
                child: Stack(
                  children: [
                    Positioned(
                      top: 18,
                      left: 20,
                      right: 16,
                      height: 32,
                      child: Row(
                        spacing: 8,
                        children: [
                          Expanded(
                            child: Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: ink,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -.48,
                              ),
                            ),
                          ),
                          _PhotoButton(
                            label: 'Slow network',
                            toggled: _selectedSlow,
                            focusColor: accent,
                            onActivate: () => setState(() => _slow = !_slow),
                            child: Container(
                              height: 30,
                              padding: const EdgeInsets.fromLTRB(8, 0, 10, 0),
                              decoration: BoxDecoration(
                                color: surface2,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: line,
                                  strokeAlign: BorderSide.strokeAlignInside,
                                ),
                              ),
                              child: Row(
                                spacing: 6,
                                children: [
                                  _SlowTrack(
                                    slow: _selectedSlow,
                                    offColor: surface3,
                                    animate: motion,
                                  ),
                                  Text(
                                    'Slow network',
                                    style: TextStyle(
                                      color: ink2,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -.105,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _PhotoButton(
                            label: 'Reload',
                            focusColor: accent,
                            onActivate: () =>
                                setState(() => _beginLoad(spin: true)),
                            child: Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: ink,
                              ),
                              child: Transform.rotate(
                                angle: 2 * math.pi * _rotation,
                                child: CustomPaint(
                                  size: const Size.square(14),
                                  painter: _ReloadGlyph(surface),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 62,
                      bottom: 16,
                      left: 16,
                      right: 16,
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final rowHeight = (box.maxHeight - 16) / 2.78;
                          return Column(
                            spacing: 8,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: Row(
                                  spacing: 8,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(flex: 6, child: tile(0)),
                                    Expanded(
                                      flex: 5,
                                      child: Column(
                                        spacing: 8,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(child: tile(1)),
                                          Expanded(child: tile(2)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: rowHeight * .78, child: tile(3)),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.photo,
    required this.frame,
    required this.background,
  });

  final BlurUpPhoto photo;
  final _TileFrame frame;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final loaded = (photo.kilobytes * frame.progress).round();
    final transfer = '$loaded / ${photo.kilobytes}KB';
    final softened = frame.softness > 0;
    final image = ImageFiltered(
      enabled: softened,
      imageFilter: softened
          ? ui.ImageFilter.compose(
              outer: _saturation(1 - .25 * frame.softness),
              inner: ui.ImageFilter.blur(
                sigmaX: 12 * frame.softness,
                sigmaY: 12 * frame.softness,
              ),
            )
          : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
      child: RepaintBoundary(child: photo.image),
    );

    return Semantics(
      image: true,
      label: frame.loading ? '${photo.caption} loading' : photo.caption,
      value: frame.loading ? transfer : null,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ColoredBox(
          color: background,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Transform.scale(scale: frame.scale, child: image),
              Positioned(
                left: 10,
                right: 10,
                bottom: 9,
                height: 3,
                child: Opacity(
                  opacity: frame.barOpacity,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: ColoredBox(
                      color: const Color(0x59ffffff),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: (frame.progress * 1000).round() / 1000,
                        child: const ColoredBox(color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 9,
                child: Opacity(
                  opacity: frame.badgeOpacity,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x59000000),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      transfer,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.09,
                        fontFeatures: [ui.FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 11,
                right: 9,
                bottom: 9,
                child: Opacity(
                  opacity: frame.captionOpacity,
                  child: Transform.translate(
                    offset: Offset(0, 6 * frame.captionOffset),
                    child: Text(
                      photo.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.11,
                        shadows: [
                          Shadow(
                            color: Color(0x66000000),
                            offset: Offset(0, 1),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (frame.loading)
                IgnorePointer(
                  child: CustomPaint(painter: _Shimmer(frame.shimmerPosition)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

ColorFilter _saturation(double s) {
  // The luminance coefficients used by CSS saturate().
  final r = .213 * (1 - s);
  final g = .715 * (1 - s);
  final b = .072 * (1 - s);
  return ColorFilter.matrix([
    r + s,
    g,
    b,
    0,
    0,
    r,
    g + s,
    b,
    0,
    0,
    r,
    g,
    b + s,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]);
}

class _Shimmer extends CustomPainter {
  const _Shimmer(this.position);

  final double position;

  @override
  void paint(Canvas canvas, Size size) {
    const direction = Offset(.965925826, .258819045); // CSS 105 degrees.
    final width = 2.5 * size.width;
    final center = Offset(
      (size.width - width) * position + width / 2,
      size.height / 2,
    );
    final halfLength = (direction.dx * width + direction.dy * size.height) / 2;
    final edge = direction * halfLength;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          center - edge,
          center + edge,
          const [Color(0x00ffffff), Color(0x47ffffff), Color(0x00ffffff)],
          const [.35, .5, .65],
        ),
    );
  }

  @override
  bool shouldRepaint(_Shimmer oldDelegate) => oldDelegate.position != position;
}

class _SlowTrack extends StatelessWidget {
  const _SlowTrack({
    required this.slow,
    required this.offColor,
    required this.animate,
  });

  final bool slow;
  final Color offColor;
  final bool animate;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: Duration(milliseconds: animate ? 200 : 0),
    curve: _ease,
    width: 24,
    height: 14,
    decoration: BoxDecoration(
      color: slow ? const Color(0xfff59e0b) : offColor,
      borderRadius: BorderRadius.circular(7),
    ),
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedPositioned(
          duration: Duration(milliseconds: animate ? 250 : 0),
          curve: _toggle,
          left: slow ? 12 : 2,
          top: 2,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Color(0x40000000),
                  offset: Offset(0, 1),
                  blurRadius: 2,
                ),
              ],
            ),
            child: SizedBox.square(dimension: 10),
          ),
        ),
      ],
    ),
  );
}

class _PhotoButton extends StatefulWidget {
  const _PhotoButton({
    required this.label,
    required this.focusColor,
    required this.onActivate,
    required this.child,
    this.toggled,
  });

  final String label;
  final Color focusColor;
  final VoidCallback onActivate;
  final Widget child;
  final bool? toggled;

  @override
  State<_PhotoButton> createState() => _PhotoButtonState();
}

class _PhotoButtonState extends State<_PhotoButton> {
  final _focus = FocusNode();
  bool _showFocus = false;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Object? _activate(Intent intent) {
    widget.onActivate();
    return null;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    button: true,
    toggled: widget.toggled,
    onTap: widget.onActivate,
    child: FocusableActionDetector(
      focusNode: _focus,
      mouseCursor: SystemMouseCursors.click,
      onShowFocusHighlight: (show) => setState(() => _showFocus = show),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: _activate),
        ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
          onInvoke: _activate,
        ),
      },
      child: GestureDetector(
        excludeFromSemantics: true,
        onTap: () {
          _focus.requestFocus();
          widget.onActivate();
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ExcludeSemantics(child: widget.child),
            if (_showFocus)
              Positioned(
                top: -4,
                right: -4,
                bottom: -4,
                left: -4,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(color: widget.focusColor, width: 2),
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

class _ReloadGlyph extends CustomPainter {
  const _ReloadGlyph(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(11.6, 5.2)
      ..arcToPoint(
        const Offset(12, 8.4),
        radius: const Radius.circular(4.9),
        largeArc: true,
        clockwise: false,
      )
      ..moveTo(12.2, 1.8)
      ..lineTo(12.2, 5.4)
      ..lineTo(8.6, 5.4);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ReloadGlyph oldDelegate) => oldDelegate.color != color;
}
