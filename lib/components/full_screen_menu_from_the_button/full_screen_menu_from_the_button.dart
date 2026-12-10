// Lucian UX/UI Prompt #045 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#045
/// Full-screen menu from the button. Copy this file into another Flutter project.
/// Origin: adapted from Lucian Labs. Deps: Flutter only. Flutter: 3.44.5.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FullScreenMenuFromButton extends StatefulWidget {
  const FullScreenMenuFromButton({
    super.key,
    required this.child,
    required this.brand,
    required this.links,
    required this.footerLink,
    required this.footerAction,
    this.onSelected,
    this.onFooterLink,
    this.onFooterAction,
    this.initiallyOpen = false,
    this.animate = true,
  }) : assert(links.length > 0);

  final Widget child;
  final String brand;
  final List<String> links;
  final String footerLink;
  final String footerAction;
  final ValueChanged<int>? onSelected;
  final VoidCallback? onFooterLink;
  final VoidCallback? onFooterAction;
  final bool initiallyOpen;
  final bool animate;

  @override
  State<FullScreenMenuFromButton> createState() => _MenuState();
}

const _ease = Cubic(.2, .8, .2, 1);
const _spring = Cubic(.34, 1.45, .64, 1);
const _cream = Color(0xfff4f0e8);
const _purple = Color(0xffb7a4ff);
const _blue = Color(0xff7db4ff);
const _mint = Color(0xffa5f2d3);
const _sheet = Color(0xff0e0d16);
const _gradient = LinearGradient(
  colors: [_purple, _blue, _mint],
  stops: [0, .55, 1],
);

class _MenuState extends State<FullScreenMenuFromButton>
    with SingleTickerProviderStateMixin {
  late bool _open = widget.initiallyOpen;
  int _current = 0;
  final _toggleFocus = FocusNode(debugLabel: 'Menu toggle');
  final _footerFocus = [FocusNode(), FocusNode()];
  final _links = <FocusNode>[];
  late final _clock = AnimationController(vsync: this, value: 1);
  late List<double> _from = List.filled(
    7 + 2 * widget.links.length,
    _open ? 1 : 0,
  );
  double get _ms => _clock.value * (_open ? _openDuration : 700);
  int get _openDuration => math.max(1100, 920 + 60 * (widget.links.length - 1));
  bool get _reduce =>
      !widget.animate || MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _syncLinks();
  }

  @override
  void didUpdateWidget(FullScreenMenuFromButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.links.length != oldWidget.links.length) {
      _syncLinks();
      _from = List.filled(7 + 2 * widget.links.length, _open ? 1 : 0);
      _clock.value = 1;
      _current = math.min(_current, _links.length - 1);
    }
  }

  void _syncLinks() {
    while (_links.length < widget.links.length) {
      _links.add(FocusNode());
    }
    while (_links.length > widget.links.length) {
      _links.removeLast().dispose();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    _toggleFocus.dispose();
    for (final node in [..._links, ..._footerFocus]) {
      node.dispose();
    }
    super.dispose();
  }

  double _track(
    int i, {
    required int duration,
    Curve curve = Curves.ease,
    int delay = 0,
  }) {
    final t = _reduce
        ? 1.0
        : curve.transform(((_ms - delay) / duration).clamp(0.0, 1.0));
    return _from[i] + ((_open ? 1 : 0) - _from[i]) * t;
  }

  List<double> _sample() => [
    _track(0, duration: _open ? 800 : 700, curve: _ease),
    _track(1, duration: 700, curve: _ease),
    _track(2, duration: 400),
    _track(3, duration: 550, curve: _spring),
    _track(4, duration: 250),
    _track(
      5,
      duration: _open ? 600 : 300,
      curve: _open ? _spring : Curves.ease,
      delay: _open ? 500 : 0,
    ),
    _track(6, duration: _open ? 400 : 250, delay: _open ? 500 : 0),
    for (var i = 0; i < _links.length; i++) ...[
      _track(
        7 + i * 2,
        duration: _open ? 700 : 300,
        curve: _open ? _spring : _ease,
        delay: _open ? 220 + i * 60 : 0,
      ),
      _track(
        8 + i * 2,
        duration: _open ? 400 : 250,
        curve: _open ? _ease : Curves.ease,
        delay: _open ? 220 + i * 60 : 0,
      ),
    ],
  ];

  void _setOpen(bool open) {
    final frame = _sample();
    setState(() {
      _from = frame;
      _open = open;
      if (_reduce) {
        _clock.value = 1;
      } else {
        _clock.duration = Duration(milliseconds: open ? _openDuration : 700);
        _clock.forward(from: 0);
      }
    });
    _toggleFocus.requestFocus();
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (!_open || event is KeyUpEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _setOpen(false);
      return KeyEventResult.handled;
    }
    if (event.logicalKey != LogicalKeyboardKey.tab) {
      return KeyEventResult.ignored;
    }
    final order = [_toggleFocus, ..._links, ..._footerFocus];
    final i = order.indexWhere((node) => node.hasPrimaryFocus);
    if (i < 0) return KeyEventResult.ignored;
    final step = HardwareKeyboard.instance.isShiftPressed ? -1 : 1;
    order[(i + step + order.length) % order.length].requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? _cream : const Color(0xff16151b);
    final surface = dark ? const Color(0xff13141c) : Colors.white;
    final well = dark ? const Color(0xff1a1b25) : const Color(0xfff5f3ef);
    final accent = dark ? _purple : const Color(0xff6a57f2);
    return Focus(
      canRequestFocus: false,
      onKeyEvent: _key,
      child: SizedBox(
        width: 340,
        height: 520,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(34),
            boxShadow: [
              BoxShadow(color: ink.withValues(alpha: .09), spreadRadius: 1),
              BoxShadow(
                color: dark ? const Color(0xb8000000) : const Color(0x4d281e50),
                offset: const Offset(0, 30),
                blurRadius: 60,
                spreadRadius: -36,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(34),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final origin = Offset(constraints.maxWidth - 37, 34);
                final radius = math.max(
                  640.0,
                  (Offset(0, constraints.maxHeight) - origin).distance,
                );
                return AnimatedBuilder(
                  animation: _clock,
                  builder: (context, _) {
                    final frame = _sample();
                    final topInk = Color.lerp(ink, _cream, frame[2])!;
                    final fill = Color.lerp(
                      well,
                      Colors.white.withValues(alpha: .12),
                      frame[2],
                    )!;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        ExcludeSemantics(
                          excluding: _open,
                          child: ExcludeFocus(
                            excluding: _open,
                            child: IgnorePointer(
                              ignoring: _open,
                              child: Transform.scale(
                                scale: 1 - .08 * frame[1],
                                alignment: Alignment.topCenter,
                                child: Transform.translate(
                                  offset: Offset(0, 14 * frame[1]),
                                  child: ImageFiltered(
                                    enabled: frame[1] > 0,
                                    imageFilter: ui.ImageFilter.blur(
                                      sigmaX: 3 * frame[1],
                                      sigmaY: 3 * frame[1],
                                    ),
                                    child: widget.child,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (_open || frame[0] > 0)
                          ClipPath(
                            clipper: _CircleReveal(origin, radius * frame[0]),
                            child: ExcludeSemantics(
                              excluding: !_open,
                              child: ExcludeFocus(
                                excluding: !_open,
                                child: IgnorePointer(
                                  ignoring: !_open,
                                  child: _panel(frame),
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          top: 0,
                          left: 22,
                          right: 14,
                          height: 68,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 20,
                                      height: 20,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(7),
                                        gradient: dark
                                            ? _gradient
                                            : const LinearGradient(
                                                colors: [
                                                  Color(0xff7b61ff),
                                                  Color(0xff3d8bff),
                                                  Color(0xff1fb89a),
                                                ],
                                                stops: [0, .55, 1],
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        widget.brand,
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: topInk,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -.48,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _MenuControl(
                                focus: _toggleFocus,
                                label: _open ? 'Close menu' : 'Open menu',
                                expanded: _open,
                                onPressed: () => _setOpen(!_open),
                                builder: (context, hover, focus, pressed) =>
                                    TweenAnimationBuilder<double>(
                                      tween: Tween(
                                        end: pressed ? .9 : (hover ? 1.06 : 1),
                                      ),
                                      duration: _reduce
                                          ? Duration.zero
                                          : const Duration(milliseconds: 400),
                                      curve: _spring,
                                      builder: (context, scale, child) =>
                                          Transform.scale(
                                            scale: scale,
                                            child: child,
                                          ),
                                      child: CustomPaint(
                                        painter: _Hamburger(
                                          fill,
                                          topInk,
                                          frame[3],
                                          frame[4],
                                          focus ? accent : null,
                                        ),
                                        child: const SizedBox.square(
                                          dimension: 46,
                                        ),
                                      ),
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel(List<double> frame) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: 'Full menu',
    role: ui.SemanticsRole.dialog,
    child: CustomPaint(
      painter: const _SheetBackground(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 96, 26, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'MENU',
              style: TextStyle(
                fontSize: 11.5,
                letterSpacing: 1.61,
                fontWeight: FontWeight.w700,
                color: _cream.withValues(alpha: .45),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                primary: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < _links.length; i++)
                      _revealChild(
                        _nav(i),
                        distance: 26,
                        position: frame[7 + i * 2],
                        opacity: frame[8 + i * 2],
                      ),
                  ],
                ),
              ),
            ),
            _revealChild(
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(child: _footer(0)),
                  const SizedBox(width: 8),
                  Flexible(child: _footer(1)),
                ],
              ),
              distance: 14,
              position: frame[5],
              opacity: frame[6],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _revealChild(
    Widget child, {
    required double distance,
    required double position,
    required double opacity,
  }) => Transform.translate(
    offset: Offset(0, distance * (1 - position)),
    child: Opacity(
      opacity: opacity,
      alwaysIncludeSemantics: true,
      child: child,
    ),
  );

  Widget _nav(int i) => _MenuControl(
    focus: _links[i],
    label: widget.links[i],
    selected: _current == i,
    onPressed: () {
      _current = i;
      _setOpen(false);
      widget.onSelected?.call(i);
    },
    builder: (context, hover, focus, pressed) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            (i + 1).toString().padLeft(2, '0'),
            style: TextStyle(
              color: _current == i ? _mint : _cream.withValues(alpha: .4),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: hover || focus ? 1 : 0),
              curve: _ease,
              duration: _reduce
                  ? Duration.zero
                  : const Duration(milliseconds: 450),
              builder: (context, t, child) => Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: child,
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 3,
                    child: FractionallySizedBox(
                      widthFactor: t,
                      alignment: Alignment.centerLeft,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(gradient: _gradient),
                      ),
                    ),
                  ),
                ],
              ),
              child: Text(
                widget.links[i],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _cream,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.7,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _footer(int i) => _MenuControl(
    focus: _footerFocus[i],
    label: i == 0 ? widget.footerLink : widget.footerAction,
    onPressed: () {
      _setOpen(false);
      (i == 0 ? widget.onFooterLink : widget.onFooterAction)?.call();
    },
    builder: (context, hover, focus, pressed) => AnimatedContainer(
      duration: _reduce ? Duration.zero : const Duration(milliseconds: 300),
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(50),
        color: i == 1
            ? _cream
            : Colors.white.withValues(alpha: hover ? .08 : 0),
        border: Border.all(
          color: focus
              ? _purple
              : (i == 0 ? const Color(0x33ffffff) : Colors.transparent),
          width: focus ? 2 : 1,
        ),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          i == 0 ? widget.footerLink : widget.footerAction,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: i == 0 ? _cream : _sheet,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ),
  );
}

class _CircleReveal extends CustomClipper<Path> {
  const _CircleReveal(this.origin, this.radius);
  final Offset origin;
  final double radius;
  @override
  Path getClip(Size size) =>
      Path()..addOval(Rect.fromCircle(center: origin, radius: radius));
  @override
  bool shouldReclip(_CircleReveal oldClipper) =>
      origin != oldClipper.origin || radius != oldClipper.radius;
}

class _SheetBackground extends CustomPainter {
  const _SheetBackground();
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = _sheet);
    void glow(
      Offset origin,
      double width,
      double height,
      Color color,
      double stop,
    ) {
      canvas.save();
      canvas.translate(origin.dx, origin.dy);
      canvas.scale(width, height);
      canvas.drawRect(
        Rect.fromLTRB(
          -origin.dx / width,
          -origin.dy / height,
          (size.width - origin.dx) / width,
          (size.height - origin.dy) / height,
        ),
        Paint()
          ..shader = ui.Gradient.radial(Offset.zero, stop, [
            color,
            color.withValues(alpha: 0),
          ]),
      );
      canvas.restore();
    }

    glow(
      Offset(0, size.height),
      size.width * .9,
      size.height * .6,
      const Color(0xff0e5e63),
      .65,
    );
    glow(
      Offset(size.width, 0),
      size.width * 1.2,
      size.height * .7,
      const Color(0xff3a2a8c),
      .60,
    );
  }

  @override
  bool shouldRepaint(_SheetBackground oldDelegate) => false;
}

class _Hamburger extends CustomPainter {
  const _Hamburger(this.fill, this.ink, this.fold, this.fade, this.ring);
  final Color fill, ink;
  final double fold, fade;
  final Color? ring;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    canvas.drawCircle(center, 23, Paint()..color = fill);
    if (ring != null) {
      canvas.drawCircle(
        center,
        27,
        Paint()
          ..color = ring!
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke,
      );
    }
    for (final row in [-1, 0, 1]) {
      canvas.save();
      canvas.translate(
        center.dx + (row == 0 ? 3 + 8 * fold : 0),
        center.dy + row * 6 * (1 - fold),
      );
      canvas.rotate(-row * math.pi / 4 * fold);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: row == 0 ? 12 : 18,
            height: 2,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = ink.withValues(alpha: row == 0 ? 1 - fade : 1),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Hamburger oldDelegate) => true;
}

class _MenuControl extends StatefulWidget {
  const _MenuControl({
    required this.focus,
    required this.label,
    required this.onPressed,
    required this.builder,
    this.expanded,
    this.selected,
  });
  final FocusNode focus;
  final String label;
  final bool? expanded, selected;
  final VoidCallback onPressed;
  final Widget Function(BuildContext, bool, bool, bool) builder;
  @override
  State<_MenuControl> createState() => _MenuControlState();
}

class _MenuControlState extends State<_MenuControl> {
  bool _hover = false, _focus = false, _pressed = false, _focused = false;
  Object? _activate(Intent _) {
    widget.onPressed();
    return null;
  }

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    focusNode: widget.focus,
    includeFocusSemantics: false,
    onFocusChange: (focused) => setState(() => _focused = focused),
    mouseCursor: SystemMouseCursors.click,
    onShowHoverHighlight: (value) => setState(() => _hover = value),
    onShowFocusHighlight: (value) => setState(() => _focus = value),
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: _activate),
      ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
        onInvoke: _activate,
      ),
    },
    child: Semantics(
      container: true,
      label: widget.label,
      button: widget.expanded != null,
      link: widget.expanded == null,
      expanded: widget.expanded,
      focusable: true,
      focused: _focused,
      selected: widget.selected,
      onTap: widget.onPressed,
      child: GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onPressed,
        child: ExcludeSemantics(
          child: widget.builder(context, _hover, _focus, _pressed),
        ),
      ),
    ),
  );
}
