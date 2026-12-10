// Lucian UX/UI Prompt #343 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#343
/// Rocket back-to-top button. Copy this file into another Flutter project.
/// Origin: adapted from Lucian Labs. Deps: Flutter only. Flutter: 3.44.5.
library;

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _threshold = 120.0;
const _flightMs = 900;
const _holdMs = 200;
const _ease = Cubic(.25, .1, .25, 1);
const _spring = Cubic(.34, 1.45, .64, 1);
const _lift = Cubic(.6, 0, .8, .4);

/// A scrollable article with a reading-progress ring and a rocket shortcut.
class RocketBackToTopButton extends StatefulWidget {
  const RocketBackToTopButton({
    super.key,
    required this.child,
    this.articleLabel = 'Article, scroll to read',
    this.buttonLabel = 'Back to top',
    this.initialScrollOffset = 0,
    this.animate = true,
    this.frozenAt,
  }) : assert(
         initialScrollOffset >= 0 && initialScrollOffset < double.infinity,
       ),
       assert(
         frozenAt == null || (frozenAt >= 0 && frozenAt < double.infinity),
       );

  /// Article contents, placed inside the original panel padding.
  final Widget child;
  final String articleLabel;
  final String buttonLabel;
  final double initialScrollOffset;
  final bool animate;

  /// A non-interactive still of the launch in seconds, from [initialScrollOffset].
  final double? frozenAt;

  @override
  State<RocketBackToTopButton> createState() => _RocketBackToTopButtonState();
}

class _RocketBackToTopButtonState extends State<RocketBackToTopButton>
    with SingleTickerProviderStateMixin {
  late final _scroll = ScrollController(
    initialScrollOffset:
        widget.initialScrollOffset * (_still?.remainingScroll ?? 1),
    keepScrollOffset: false,
  );
  late final _flight =
      AnimationController(
          vsync: this,
          animationBehavior: AnimationBehavior.preserve,
          duration: const Duration(milliseconds: _flightMs + _holdMs),
        )
        ..addListener(_updateScroll)
        ..addStatusListener(_finishFlight);
  late final _updates = Listenable.merge([_scroll, _flight]);
  final _articleFocus = FocusNode();
  final _buttonFocus = FocusNode();
  double? _launchOffset;
  bool _reducedFlight = false;
  bool _focusHighlight = false;

  _LaunchFrame? get _still =>
      widget.frozenAt == null ? null : _LaunchFrame(widget.frozenAt! * 1000);

  _LaunchFrame get _liveFrame {
    final elapsed =
        _flight.lastElapsedDuration ??
        (_flight.value == 1 ? _flight.duration! : Duration.zero);
    return _LaunchFrame(
      elapsed.inMicroseconds / Duration.microsecondsPerMillisecond,
      reduced: _reducedFlight,
    );
  }

  bool get _hasMetrics =>
      _scroll.hasClients && _scroll.position.hasContentDimensions;

  @override
  void didUpdateWidget(RocketBackToTopButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.frozenAt != oldWidget.frozenAt ||
        (widget.frozenAt != null &&
            widget.initialScrollOffset != oldWidget.initialScrollOffset)) {
      _queueStill();
    }
    if (_launchOffset != null && (!widget.animate || widget.frozenAt != null)) {
      _flight.stop();
      _launchOffset = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.frozenAt == null && _hasMetrics) {
          _scroll.jumpTo(0);
          _restoreArticleFocus();
        }
      });
    }
  }

  void _queueStill() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final still = _still;
      if (still == null || !_hasMetrics) return;
      final start = math.min(
        widget.initialScrollOffset,
        _scroll.position.maxScrollExtent,
      );
      final target = start * still.remainingScroll;
      if (target != _scroll.offset) _scroll.jumpTo(target);
    });
  }

  void _activate(bool reduced) {
    if (_launchOffset != null ||
        widget.frozenAt != null ||
        !_hasMetrics ||
        _scroll.offset <= _threshold) {
      return;
    }
    if (!widget.animate) {
      _scroll.jumpTo(0);
      _restoreArticleFocus();
      return;
    }
    setState(() {
      _launchOffset = _scroll.offset;
      _reducedFlight = reduced;
    });
    _flight.duration = Duration(
      milliseconds: reduced ? _holdMs : _flightMs + _holdMs,
    );
    _flight.forward(from: 0);
  }

  void _updateScroll() {
    final start = _launchOffset;
    if (start == null || !_hasMetrics) return;
    final target = math.min(
      start * _liveFrame.remainingScroll,
      _scroll.position.maxScrollExtent,
    );
    if (target != _scroll.offset) _scroll.jumpTo(target);
  }

  void _finishFlight(AnimationStatus status) {
    if (status != AnimationStatus.completed || _launchOffset == null) return;
    setState(() => _launchOffset = null);
    if (_hasMetrics && _scroll.offset <= _threshold) _restoreArticleFocus();
  }

  void _restoreArticleFocus() {
    if (_buttonFocus.hasFocus) _articleFocus.requestFocus();
  }

  KeyEventResult _scrollWithKeyboard(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || !_hasMetrics) return KeyEventResult.ignored;
    final position = _scroll.position;
    final page = position.viewportDimension * .875;
    final delta = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => -40.0,
      LogicalKeyboardKey.arrowDown => 40.0,
      LogicalKeyboardKey.pageUp => -page,
      LogicalKeyboardKey.pageDown => page,
      LogicalKeyboardKey.space =>
        HardwareKeyboard.instance.isShiftPressed ? -page : page,
      LogicalKeyboardKey.home => -position.pixels,
      LogicalKeyboardKey.end => position.maxScrollExtent - position.pixels,
      _ => null,
    };
    if (delta == null) return KeyEventResult.ignored;
    if (_launchOffset == null) {
      final target = (position.pixels + delta).clamp(
        0.0,
        position.maxScrollExtent,
      );
      if (target != position.pixels) _scroll.jumpTo(target);
    }
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _flight.dispose();
    _scroll.dispose();
    _articleFocus.dispose();
    _buttonFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final still = _still;
    final shadow = dark ? const Color(0xb8000000) : const Color(0x4d281e50);
    const radius = BorderRadius.all(Radius.circular(28));
    return SizedBox(
      width: 340,
      height: 340,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? const Color(0xff13141c) : Colors.white,
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: dark ? const Color(0x14ffffff) : const Color(0x1716151b),
              spreadRadius: 1,
            ),
            BoxShadow(
              color: shadow,
              offset: const Offset(0, 30),
              blurRadius: 60,
              spreadRadius: -36,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                container: true,
                label: widget.articleLabel,
                child: ExcludeFocus(
                  excluding: still != null,
                  child: Focus(
                    focusNode: _articleFocus,
                    onKeyEvent: _scrollWithKeyboard,
                    child: NotificationListener<ScrollMetricsNotification>(
                      onNotification: (notification) {
                        if (notification.depth == 0) {
                          setState(() {});
                          if (still != null) _queueStill();
                        }
                        return false;
                      },
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(
                          context,
                        ).copyWith(scrollbars: false, overscroll: false),
                        child: SingleChildScrollView(
                          controller: _scroll,
                          physics: _launchOffset != null || still != null
                              ? const NeverScrollableScrollPhysics()
                              : const ClampingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(22, 22, 22, 60),
                          child: widget.child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 16,
                bottom: 16,
                child: AnimatedBuilder(
                  animation: _updates,
                  builder: (context, _) =>
                      _buildButton(dark, reduced, still, shadow),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildButton(
    bool dark,
    bool reduced,
    _LaunchFrame? still,
    Color shadow,
  ) {
    final max = _hasMetrics ? _scroll.position.maxScrollExtent : 0.0;
    final pixels = _hasMetrics ? _scroll.offset : 0.0;
    final frame = still ?? _liveFrame;
    final flying =
        _launchOffset != null ||
        (still != null &&
            frame.flying &&
            math.min(max, widget.initialScrollOffset) > _threshold);
    final showing = flying || pixels > _threshold;
    final interactive = still == null && showing;
    final animate = widget.animate && !reduced && still == null;
    final ink = dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
    final page = dark ? const Color(0xff07080d) : const Color(0xfff4f2ee);
    final accent = dark ? const Color(0xffb7a4ff) : const Color(0xff6a57f2);

    final face = TweenAnimationBuilder<double>(
      tween: Tween(end: flying ? (still?.arrowOpacity ?? 0.0) : 1.0),
      duration: Duration(milliseconds: animate ? 200 : 0),
      curve: _ease,
      builder: (context, arrow, _) => CustomPaint(
        size: const Size.square(52),
        painter: _RocketPainter(
          progress: max > 0 ? (pixels / max).clamp(0.0, 1.0) : 0,
          ink: ink,
          icon: page,
          accent: accent,
          shadow: shadow,
          focused: _focusHighlight,
          arrowOpacity: arrow,
          rocket: flying ? frame : null,
        ),
      ),
    );
    void activate() => _activate(reduced);

    final button = FocusableActionDetector(
      focusNode: _buttonFocus,
      mouseCursor: SystemMouseCursors.click,
      onShowFocusHighlight: (show) => setState(() => _focusHighlight = show),
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) => activate(),
        ),
      },
      child: Semantics(
        button: interactive,
        label: interactive ? widget.buttonLabel : null,
        onTap: interactive ? activate : null,
        child: GestureDetector(
          excludeFromSemantics: true,
          onTap: activate,
          child: face,
        ),
      ),
    );
    return ExcludeSemantics(
      excluding: !interactive,
      child: ExcludeFocus(
        excluding: !interactive,
        child: IgnorePointer(
          ignoring: !interactive,
          child: AnimatedOpacity(
            opacity: showing ? 1 : 0,
            alwaysIncludeSemantics: showing,
            duration: Duration(milliseconds: animate ? 300 : 0),
            curve: _ease,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: showing ? 1.0 : 0.0),
              duration: Duration(milliseconds: animate ? 500 : 0),
              curve: _spring,
              builder: (context, reveal, child) => Transform.translate(
                offset: Offset(0, 20 * (1 - reveal)),
                child: Transform.scale(scale: .6 + .4 * reveal, child: child),
              ),
              child: button,
            ),
          ),
        ),
      ),
    );
  }
}

class _LaunchFrame {
  const _LaunchFrame(this.ms, {this.reduced = false});

  final double ms;
  final bool reduced;

  bool get flying => ms < (reduced ? _holdMs : _flightMs + _holdMs);

  double get remainingScroll {
    if (reduced || ms >= _flightMs) return 0;
    final t = ms / _flightMs;
    if (t < .5) return 1 - 4 * t * t * t;
    final end = 1 - t;
    return 4 * end * end * end;
  }

  double get arrowOpacity => 1 - _ease.transform((ms / 200).clamp(0.0, 1.0));

  double get rocketY {
    if (reduced || ms >= _flightMs) return 0;
    final t = _lift.transform(ms / _flightMs);
    return t < .15 ? 4 * t / .15 : lerpDouble(4, -260, (t - .15) / .85)!;
  }

  double get flameScale {
    if (reduced) return 1;
    final t = (ms / 120) % 2;
    return 1 + .6 * (t <= 1 ? t : 2 - t);
  }
}

class _RocketPainter extends CustomPainter {
  const _RocketPainter({
    required this.progress,
    required this.ink,
    required this.icon,
    required this.accent,
    required this.shadow,
    required this.focused,
    required this.arrowOpacity,
    required this.rocket,
  });

  final double progress;
  final Color ink;
  final Color icon;
  final Color accent;
  final Color shadow;
  final bool focused;
  final double arrowOpacity;
  final _LaunchFrame? rocket;

  @override
  void paint(Canvas canvas, Size size) {
    const center = Offset(26, 26);
    final paint = Paint();
    canvas.drawCircle(
      center.translate(0, 12),
      16,
      paint
        ..color = shadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    paint.maskFilter = null;
    canvas.drawCircle(center, 26, paint..color = ink);
    if (progress > 0) {
      // The SVG rounds its dash offset to a tenth of a pixel.
      const circumference = 48 * math.pi;
      final dashOffset = (circumference * (1 - progress) * 10).round() / 10;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 24),
        -math.pi / 2,
        math.max(0, 1 - dashOffset / circumference) * 2 * math.pi,
        false,
        paint
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
    if (focused) {
      canvas.drawCircle(
        center,
        30,
        paint
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    if (arrowOpacity > 0) {
      canvas.drawPath(
        Path()
          ..moveTo(26, 34)
          ..lineTo(26, 18)
          ..moveTo(19, 25)
          ..lineTo(26, 18)
          ..lineTo(33, 25),
        paint
          ..color = icon.withValues(alpha: arrowOpacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    final frame = rocket;
    if (frame == null) return;
    canvas.save();
    canvas.translate(0, frame.rocketY);
    canvas.drawPath(
      Path()
        ..moveTo(23, 33)
        ..lineTo(29, 33)
        ..lineTo(26, 33 + 7 * frame.flameScale)
        ..close(),
      paint
        ..style = PaintingStyle.fill
        ..color = const Color(0xffff922b),
    );
    canvas.drawPath(
      Path()
        ..moveTo(26, 13)
        ..cubicTo(30, 16, 31, 22, 30, 29)
        ..lineTo(22, 29)
        ..cubicTo(21, 22, 22, 16, 26, 13)
        ..close()
        ..moveTo(22, 26)
        ..lineTo(19, 32)
        ..lineTo(23, 32)
        ..close()
        ..moveTo(30, 26)
        ..lineTo(33, 32)
        ..lineTo(29, 32)
        ..close(),
      paint..color = icon,
    );
    canvas.drawCircle(const Offset(26, 22), 2.2, paint..color = accent);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RocketPainter old) =>
      progress != old.progress ||
      ink != old.ink ||
      icon != old.icon ||
      accent != old.accent ||
      shadow != old.shadow ||
      focused != old.focused ||
      arrowOpacity != old.arrowOpacity ||
      rocket?.ms != old.rocket?.ms ||
      rocket?.reduced != old.rocket?.reduced;
}
