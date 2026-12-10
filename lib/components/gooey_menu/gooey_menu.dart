// Lucian UX/UI Prompt #460 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#460
/// Gooey menu. Copy this entry file into another Flutter project.
/// Origin: adapted from Lucian Labs. Deps: Flutter only. Flutter: 3.44.5.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum GooeyMenuAction { photo, camera, voiceMemo, file }

class GooeyMenu extends StatefulWidget {
  const GooeyMenu({
    super.key,
    this.onSelected,
    this.initiallyOpen = false,
    this.animate = true,
    this.label = 'Create',
    this.labels = const ['Photo', 'Camera', 'Voice memo', 'File'],
  }) : assert(labels.length == 4);

  final ValueChanged<GooeyMenuAction>? onSelected;
  final bool initiallyOpen;
  final bool animate;
  final String label;
  final List<String> labels;

  @override
  State<GooeyMenu> createState() => _GooeyMenuState();
}

const _origin = Offset(170, 190);
const _destinations = [
  Offset(-86.8, -36),
  Offset(-36, -86.8),
  Offset(36, -86.8),
  Offset(86.8, -36),
];
const _ease = Cubic(.2, .8, .2, 1);
const _out = Cubic(.3, 1.45, .45, 1);
const _in = Cubic(.55, -.35, .4, 1);

double _mix(double a, double b, double t) => a + (b - a) * t;
double _phase(double ms, int delay, int duration, Curve curve) =>
    curve.transform(((ms - delay) / duration).clamp(0.0, 1.0));

class _GooeyMenuState extends State<GooeyMenu> with TickerProviderStateMixin {
  late bool _open = widget.initiallyOpen;
  final _trigger = FocusNode();
  final _actions = List.generate(4, (_) => FocusNode());
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..addListener(_closeAfterPulse);
  late final _hover = List.generate(
    4,
    (_) => AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    ),
  );
  late final _redraw = Listenable.merge([_motion, _pulse, ..._hover]);
  late List<double> _from = List.filled(4, _open ? 1 : 0);
  late List<double> _fromOpacity = List.filled(4, _open ? 1 : 0);
  late double _angleFrom = _open ? 135 : 0;
  int? _picked;
  bool _returnFocus = false;
  bool _reduce = false;
  double get _time => _reduce ? 900 : _motion.value * 900;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context) || !widget.animate;
  }

  @override
  void didUpdateWidget(GooeyMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    _reduce = MediaQuery.disableAnimationsOf(context) || !widget.animate;
  }

  double _travel(int i) => _mix(
    _from[i],
    _open ? 1 : 0,
    _open
        ? _phase(_time, i * 45, 700, _out)
        : _phase(_time, (3 - i) * 35, 500, _in),
  );

  double _opacity(int i) => _mix(
    _fromOpacity[i],
    _open ? 1 : 0,
    _phase(_time, _open ? i * 45 + 160 : 0, _open ? 250 : 140, _ease),
  );

  double get _angle => _mix(
    _angleFrom,
    _open ? 135 : 0,
    _phase(_time, 0, 550, const Cubic(.34, 1.6, .5, 1)),
  );

  double get _squish {
    final p = _phase(_time, 0, 560, Curves.easeOut);
    final dip = _open ? .86 : .9;
    return p <= .3
        ? _mix(1, dip, p / .3)
        : p <= .65
        ? _mix(dip, 1.06, (p - .3) / .35)
        : _mix(1.06, 1, (p - .65) / .35);
  }

  void _toggle(bool open, {bool focus = false}) {
    if (_open == open) return;
    final from = List.generate(4, _travel);
    final opacity = List.generate(4, _opacity);
    final angle = _angle;
    setState(() {
      _from = from;
      _fromOpacity = opacity;
      _angleFrom = angle;
      _open = open;
      if (!open) {
        _picked = null;
        _pulse.stop();
        for (final hover in _hover) {
          hover.value = 0;
        }
      }
      if (_reduce) {
        _motion.value = 1;
      } else {
        _motion.forward(from: 0);
      }
    });
    if (focus) _trigger.requestFocus();
  }

  void _setHover(int i, bool value) {
    if (!_open) return;
    if (_reduce) {
      _hover[i].value = value ? 1 : 0;
    } else if (value) {
      _hover[i].forward();
    } else {
      _hover[i].reverse();
    }
  }

  void _select(int i) {
    if (!_open || _picked != null) return;
    final focus = _actions[i].hasFocus;
    if (_reduce) {
      _toggle(false, focus: focus);
    } else {
      _returnFocus = focus;
      _picked = i;
      _pulse.forward(from: 0);
    }
    widget.onSelected?.call(GooeyMenuAction.values[i]);
  }

  void _closeAfterPulse() {
    if (_picked != null && (_reduce || _pulse.value >= 200 / 260)) {
      _toggle(false, focus: _returnFocus);
    }
  }

  double _radius(int i, double travel) {
    if (_picked == i) {
      final t = Curves.easeOut.transform(_pulse.value);
      return 26 *
          (t < .5 ? _mix(1.1, 1.28, t * 2) : _mix(1.28, 1, (t - .5) * 2));
    }
    final hover = const Cubic(.34, 1.6, .5, 1).transform(_hover[i].value);
    return 26 * (.5 + .5 * travel + .12 * hover);
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (!_open || event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      _toggle(false, focus: true);
      return KeyEventResult.handled;
    }
    final direction = switch (key) {
      LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.arrowUp => -1,
      _ => 0,
    };
    if (direction == 0) return KeyEventResult.ignored;
    final i = _actions.indexWhere((focus) => focus.hasPrimaryFocus);
    _actions[i < 0 ? (direction == 1 ? 0 : 3) : (i + direction + 4) % 4]
        .requestFocus();
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _motion.dispose();
    _pulse.dispose();
    for (final hover in _hover) {
      hover.dispose();
    }
    _trigger.dispose();
    for (final action in _actions) {
      action.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark ? const Color(0xffb7a4ff) : const Color(0xff6a57f2);
    final ink = dark ? const Color(0xff0b0c12) : Colors.white;
    return Focus(
      canRequestFocus: false,
      onKeyEvent: _key,
      onFocusChange: (focused) {
        if (!focused && _open) _toggle(false);
      },
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 340,
          height: 300,
          child: AnimatedBuilder(
            animation: _redraw,
            builder: (context, _) {
              final travel = List.generate(4, _travel);
              final positions = List.generate(
                4,
                (i) => _origin + _destinations[i] * travel[i],
              );
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (_) => _toggle(false),
                      child: CustomPaint(
                        painter: _Goo(
                          circles: [
                            for (var i = 0; i < 4; i++)
                              (positions[i], _radius(i, travel[i])),
                            (_origin, 31 * _squish),
                          ],
                          color: accent,
                          shadow: dark
                              ? const Color(0x73000000)
                              : const Color(0x24281e50),
                          active: _open || _time < 900,
                        ),
                      ),
                    ),
                  ),
                  _button(
                    _origin,
                    62,
                    _trigger,
                    widget.label,
                    accent,
                    () => _toggle(!_open),
                    expanded: _open,
                    child: Transform.rotate(
                      angle: _angle * math.pi / 180,
                      child: CustomPaint(
                        size: const Size.square(28),
                        painter: _Glyph(-1, ink),
                      ),
                    ),
                  ),
                  for (var i = 0; i < 4; i++)
                    if (_open || _opacity(i) > 0)
                      _button(
                        positions[i],
                        52,
                        _actions[i],
                        widget.labels[i],
                        accent,
                        () => _select(i),
                        enabled: _open,
                        opacity: _opacity(i),
                        scale: .5 + .5 * travel[i],
                        onHover: (v) => _setHover(i, v),
                        child: CustomPaint(
                          size: const Size.square(22),
                          painter: _Glyph(i, ink),
                        ),
                      ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _button(
    Offset center,
    double size,
    FocusNode node,
    String label,
    Color accent,
    VoidCallback press, {
    required Widget child,
    bool? expanded,
    bool enabled = true,
    double opacity = 1,
    double scale = 1,
    ValueChanged<bool>? onHover,
  }) => Positioned(
    left: center.dx - size / 2,
    top: center.dy - size / 2,
    width: size,
    height: size,
    child: Transform.scale(
      scale: scale,
      child: IgnorePointer(
        ignoring: !enabled,
        child: ExcludeSemantics(
          excluding: !enabled,
          child: Opacity(
            opacity: opacity,
            alwaysIncludeSemantics: true,
            child: _GooeyButton(
              node: node,
              label: label,
              expanded: expanded,
              enabled: enabled,
              accent: accent,
              press: press,
              onHover: onHover,
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

class _GooeyButton extends StatefulWidget {
  const _GooeyButton({
    required this.node,
    required this.label,
    required this.expanded,
    required this.enabled,
    required this.accent,
    required this.press,
    required this.onHover,
    required this.child,
  });
  final FocusNode node;
  final String label;
  final bool? expanded;
  final bool enabled;
  final Color accent;
  final VoidCallback press;
  final ValueChanged<bool>? onHover;
  final Widget child;
  @override
  State<_GooeyButton> createState() => _GooeyButtonState();
}

class _GooeyButtonState extends State<_GooeyButton> {
  bool _focus = false;
  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    focusNode: widget.node,
    enabled: widget.enabled,
    mouseCursor: SystemMouseCursors.click,
    onFocusChange: widget.onHover,
    onShowHoverHighlight: widget.onHover,
    onShowFocusHighlight: (show) => setState(() => _focus = show),
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(
        onInvoke: (_) {
          widget.press();
          return null;
        },
      ),
    },
    child: Semantics(
      container: true,
      button: true,
      label: widget.label,
      expanded: widget.expanded,
      onTap: widget.press,
      child: GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: () {
          widget.node.requestFocus();
          widget.press();
        },
        child: CustomPaint(
          foregroundPainter: _focus ? _Ring(widget.accent) : null,
          child: Center(child: widget.child),
        ),
      ),
    ),
  );
}

class _Ring extends CustomPainter {
  const _Ring(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width / 2 + 5,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_Ring oldDelegate) => color != oldDelegate.color;
}

class _Goo extends CustomPainter {
  const _Goo({
    required this.circles,
    required this.color,
    required this.shadow,
    required this.active,
  });
  final List<(Offset, double)> circles;
  final Color color;
  final Color shadow;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final shadowPaint = Paint()
      ..color = shadow
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    for (final (center, radius) in circles) {
      canvas.drawCircle(center + const Offset(0, 10), radius, shadowPaint);
    }
    if (active) {
      canvas.saveLayer(
        null,
        Paint()
          ..colorFilter = const ColorFilter.matrix([
            1,
            0,
            0,
            0,
            0,
            0,
            1,
            0,
            0,
            0,
            0,
            0,
            1,
            0,
            0,
            0,
            0,
            0,
            24,
            -2805,
          ]),
      );
      canvas.saveLayer(
        null,
        Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: 9, sigmaY: 9),
      );
    }
    final fill = Paint()..color = color;
    for (final (center, radius) in circles) {
      canvas.drawCircle(center, radius, fill);
    }
    if (active) {
      canvas.restore();
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Goo oldDelegate) => true;
}

class _Glyph extends CustomPainter {
  const _Glyph(this.index, this.color);
  final int index;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = index == -1 ? 2.4 : 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    switch (index) {
      case -1:
        path
          ..moveTo(12, 5)
          ..lineTo(12, 19)
          ..moveTo(5, 12)
          ..lineTo(19, 12);
      case 0:
        path.addRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3.5, 4.5, 17, 15),
            const Radius.circular(3.5),
          ),
        );
        canvas.drawCircle(const Offset(9, 10), 1.7, stroke);
        path
          ..moveTo(4.5, 17.5)
          ..lineTo(9.1, 12.9)
          ..quadraticBezierTo(10.2, 11.8, 11.2, 12.9)
          ..lineTo(13, 14.7)
          ..lineTo(15.1, 12.6)
          ..quadraticBezierTo(16.2, 11.5, 17.2, 12.6)
          ..lineTo(20, 15.4);
      case 1:
        path
          ..moveTo(4, 8.5)
          ..quadraticBezierTo(4, 6, 6.5, 6)
          ..lineTo(7.8, 6)
          ..lineTo(9.2, 4)
          ..lineTo(14.8, 4)
          ..lineTo(16.2, 6)
          ..lineTo(17.5, 6)
          ..quadraticBezierTo(20, 6, 20, 8.5)
          ..lineTo(20, 16.5)
          ..quadraticBezierTo(20, 19, 17.5, 19)
          ..lineTo(6.5, 19)
          ..quadraticBezierTo(4, 19, 4, 16.5)
          ..close();
        canvas.drawCircle(const Offset(12, 12.4), 3.4, stroke);
      case 2:
        path.addRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(9, 3, 6, 11.5),
            const Radius.circular(3),
          ),
        );
        path
          ..moveTo(5.5, 11)
          ..arcToPoint(
            const Offset(18.5, 11),
            radius: const Radius.circular(6.5),
            clockwise: false,
          )
          ..moveTo(12, 17.5)
          ..lineTo(12, 21);
      case 3:
        path
          ..moveTo(14, 3)
          ..lineTo(7.5, 3)
          ..quadraticBezierTo(5, 3, 5, 5.5)
          ..lineTo(5, 18.5)
          ..quadraticBezierTo(5, 21, 7.5, 21)
          ..lineTo(16.5, 21)
          ..quadraticBezierTo(19, 21, 19, 18.5)
          ..lineTo(19, 8)
          ..close()
          ..moveTo(14, 3)
          ..lineTo(14, 8)
          ..lineTo(19, 8)
          ..moveTo(9, 13)
          ..lineTo(15, 13)
          ..moveTo(9, 17)
          ..lineTo(13, 17);
    }
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(_Glyph oldDelegate) =>
      index != oldDelegate.index || color != oldDelegate.color;
}
