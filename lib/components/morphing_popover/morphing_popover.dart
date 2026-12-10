// Lucian UX/UI Prompt #475 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#475
/// Morphing popover
/// Origin: adapted from Lucian Labs
/// Deps: flutter only
/// Flutter: 3.44.5
/// Entry file. Copy this file into another Flutter project.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

enum MorphingPopoverGlyph { document, folder, upload, template }

class MorphingPopoverAction {
  const MorphingPopoverAction({
    required this.label,
    required this.confirmation,
    required this.glyph,
    this.onSelected,
  });

  final String label;
  final String confirmation;
  final MorphingPopoverGlyph glyph;
  final VoidCallback? onSelected;
}

/// A single surface that grows from a pill into an inline menu.
class MorphingPopover extends StatefulWidget {
  const MorphingPopover({
    super.key,
    required this.actions,
    this.label = 'New',
    this.initiallyOpen = false,
    this.animate = true,
  }) : assert(actions.length > 0);

  final List<MorphingPopoverAction> actions;
  final String label;
  final bool initiallyOpen;
  final bool animate;

  @override
  State<MorphingPopover> createState() => _MorphingPopoverState();
}

const _ease = Cubic(.2, .8, .2, 1);
const _iconSpring = Cubic(.34, 1.7, .5, 1);
const _closeWidth = Cubic(.34, 1.3, .5, 1);
const _rowHeight = 44.0;

double _lerp(double a, double b, double t) => a + (b - a) * t;

class _Motion<T> {
  _Motion(T initial, this.lerp) : _from = initial, target = initial;

  final T Function(T, T, double) lerp;
  T _from;
  T target;
  double _start = 0;
  double end = 0;
  Curve _curve = Curves.linear;

  T at(double now) {
    if (now >= end) return target;
    if (now <= _start) return _from;
    return lerp(
      _from,
      target,
      _curve.transform((now - _start) / (end - _start)),
    );
  }

  void move(T value, double now, int ms, Curve curve, int delay) {
    if (value == target) return;
    _from = at(now);
    target = value;
    _start = now + delay;
    end = _start + ms;
    _curve = curve;
  }

  void settle(T value) {
    _from = target = value;
    end = 0;
  }
}

class _RowMotion {
  _RowMotion(bool open)
    : position = _Motion(open ? 1.0 : 0.0, _lerp),
      opacity = _Motion(open ? 1.0 : 0.0, _lerp),
      blur = _Motion(open ? 0.0 : 3.0, _lerp);

  final focus = FocusNode(skipTraversal: true);
  final _Motion<double> position;
  final _Motion<double> opacity;
  final _Motion<double> blur;
  final icon = _Motion(0.0, _lerp);
  bool hovered = false;
}

class _MorphingPopoverState extends State<MorphingPopover>
    with SingleTickerProviderStateMixin {
  final _toggleFocus = FocusNode();
  Ticker? _ticker;
  late bool _open = widget.initiallyOpen;
  late bool _showMenu = _open;
  bool _done = false;
  late String _label = widget.label;
  bool _hovered = false;
  bool _pressed = false;
  double _now = 0;
  double _tickerStart = 0;
  int _selection = 0;
  int _opening = 0;
  final _scheduled = <({double at, VoidCallback run})>[];
  final _rows = <_RowMotion>[];

  late final _width = _Motion(_open ? 236.0 : _labelWidth(), _lerp);
  late final _height = _Motion(_open ? _openHeight : 44.0, _lerp);
  late final _radius = _Motion(_open ? 20.0 : 22.0, _lerp);
  late final _shadow = _Motion(_open ? 1.0 : 0.0, _lerp);
  late final _rotation = _Motion(_open ? 135.0 : 0.0, _lerp);
  late final _labelScale = _Motion(_open ? .9 : 1.0, _lerp);
  final _labelVisibility = _Motion(1.0, _lerp);
  final _checkOpacity = _Motion(0.0, _lerp);
  final _checkTransform = _Motion(0.0, _lerp);
  final _checkStroke = _Motion(0.0, _lerp);
  final _highlightY = _Motion(0.0, _lerp);
  final _highlightOpacity = _Motion(0.0, _lerp);

  late _Palette _palette;
  late TextStyle _triggerText;
  late TextStyle _rowText;
  late TextScaler _textScaler;
  late TextDirection _direction;
  static Color _lerpColor(Color a, Color b, double t) => Color.lerp(a, b, t)!;
  late final _labelColor = _Motion(_targetLabelColor, _lerpColor);
  late final _iconColor = _Motion(_targetIconColor, _lerpColor);
  late final _discColor = _Motion(_targetDiscColor, _lerpColor);
  late final _buttonFill = _Motion(_targetButtonFill, _lerpColor);

  bool _reduceMotion = false;
  double get _openHeight => 52 + _rowHeight * _rows.length;
  Color get _targetLabelColor => _open ? _palette.muted : _palette.ink;
  Color get _targetIconColor => _done
      ? _palette.surface
      : _open
      ? _palette.secondaryInk
      : _palette.accentInk;
  Color get _targetDiscColor => _done
      ? _palette.mint
      : _open
      ? _palette.active
      : _palette.accent;
  Color get _targetButtonFill {
    if (_open) return _palette.hover.withValues(alpha: 0);
    if (_pressed) return _palette.active;
    return _hovered ? _palette.hover : _palette.hover.withValues(alpha: 0);
  }

  Iterable<_Motion<dynamic>> get _motions sync* {
    yield _width;
    yield _height;
    yield _radius;
    yield _shadow;
    yield _rotation;
    yield _labelScale;
    yield _labelVisibility;
    yield _checkOpacity;
    yield _checkTransform;
    yield _checkStroke;
    yield _highlightY;
    yield _highlightOpacity;
    yield _labelColor;
    yield _iconColor;
    yield _discColor;
    yield _buttonFill;
    for (final row in _rows) {
      yield row.position;
      yield row.opacity;
      yield row.blur;
      yield row.icon;
    }
  }

  @override
  void initState() {
    super.initState();
    _updateRows();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final theme = Theme.of(context);
    _palette = _Palette(theme.brightness == Brightness.dark);
    final family = theme.textTheme.labelLarge?.fontFamily;
    _triggerText = TextStyle(
      inherit: false,
      fontFamily: family,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: -.21,
      height: 1,
    );
    _rowText = TextStyle(
      inherit: false,
      fontFamily: family,
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
      letterSpacing: -.135,
      height: 1,
    );
    _textScaler = MediaQuery.textScalerOf(context);
    _direction = Directionality.of(context);
    _width.settle(_open ? 236 : _labelWidth());
    _moveColors(settle: true);
    _syncMotionPreference();
  }

  @override
  void didUpdateWidget(MorphingPopover oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncMotionPreference();
    if (oldWidget.actions.length != widget.actions.length) {
      if (_rows.any((row) => row.focus.hasFocus)) _toggleFocus.requestFocus();
      _updateRows();
      _height.settle(_open ? _openHeight : 44);
      _highlightOpacity.settle(0);
    }
    if (!_done && oldWidget.label != widget.label) {
      _label = widget.label;
      if (!_open) _width.settle(_labelWidth());
    }
  }

  void _updateRows() {
    while (_rows.length < widget.actions.length) {
      _rows.add(_RowMotion(_open));
    }
    while (_rows.length > widget.actions.length) {
      _rows.removeLast().focus.dispose();
    }
  }

  void _syncMotionPreference() {
    final reduce = !widget.animate || MediaQuery.disableAnimationsOf(context);
    if (reduce && !_reduceMotion) {
      for (final motion in _motions) {
        motion.settle(motion.target);
      }
    }
    _reduceMotion = reduce;
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _toggleFocus.dispose();
    for (final row in _rows) {
      row.focus.dispose();
    }
    super.dispose();
  }

  double _labelWidth() {
    final painter = TextPainter(
      text: TextSpan(text: _label, style: _triggerText),
      textDirection: _direction,
      textScaler: _textScaler,
      maxLines: 1,
    )..layout();
    final width = (39 + painter.width + 18).ceilToDouble();
    painter.dispose();
    return width;
  }

  void _move<T>(
    _Motion<T> motion,
    T value,
    int ms, {
    Curve curve = Curves.ease,
    int delay = 0,
  }) {
    motion.move(value, _now, _reduceMotion ? 0 : ms, curve, delay);
    if (motion.end > _now) _startClock();
  }

  void _moveColors({bool settle = false}) {
    if (settle) {
      _labelColor.settle(_targetLabelColor);
      _iconColor.settle(_targetIconColor);
      _discColor.settle(_targetDiscColor);
      _buttonFill.settle(_targetButtonFill);
      return;
    }
    _move(_labelColor, _targetLabelColor, 300);
    _move(_iconColor, _targetIconColor, 300);
    _move(_discColor, _targetDiscColor, 300);
    _move(_buttonFill, _targetButtonFill, 200);
  }

  void _startClock() {
    final ticker = _ticker ??= createTicker(_tick);
    if (ticker.isActive) return;
    _tickerStart = _now;
    ticker.start();
  }

  void _later(int ms, VoidCallback run) {
    if (ms == 0) {
      run();
      return;
    }
    _scheduled.add((at: _now + ms, run: run));
    _scheduled.sort((a, b) => a.at.compareTo(b.at));
    _startClock();
  }

  void _tick(Duration elapsed) {
    final previous = _now;
    final next = _tickerStart + elapsed.inMicroseconds / 1000;
    var repaint = _motions.any((motion) => motion.end > previous);
    // Start follow-on tracks at their scheduled time even on a late frame.
    while (_scheduled.isNotEmpty && _scheduled.first.at <= next) {
      final scheduled = _scheduled.removeAt(0);
      _now = scheduled.at;
      scheduled.run();
      repaint = true;
    }
    _now = next;
    if (repaint) setState(() {});
    if (_scheduled.isEmpty && !_motions.any((motion) => motion.end > _now)) {
      _ticker!.stop();
    }
  }

  void _setOpen(bool open, {bool focusFirst = false}) {
    if (open == _open) return;
    final opening = ++_opening;
    setState(() {
      _open = open;
      if (open) {
        _showMenu = true;
      } else {
        _later(250, () {
          if (opening == _opening) _showMenu = false;
        });
      }
      _mark(null);
      _move(
        _width,
        open ? 236.0 : _labelWidth(),
        open ? 520 : 500,
        curve: open ? const Cubic(.32, 1.32, .5, 1) : _closeWidth,
      );
      _move(
        _height,
        open ? _openHeight : 44.0,
        open ? 560 : 460,
        curve: open
            ? const Cubic(.32, 1.25, .5, 1)
            : const Cubic(.4, 0, .25, 1.1),
      );
      _move(_radius, open ? 20.0 : 22.0, 450, curve: _ease);
      _move(_shadow, open ? 1.0 : 0.0, 400, curve: _ease);
      _move(_labelScale, open ? .9 : 1.0, 450, curve: _ease);
      _moveDisc();
      _moveColors();
      for (var i = 0; i < _rows.length; i++) {
        final row = _rows[i];
        final delay = open ? 110 + i * 45 : 0;
        _move(
          row.opacity,
          open ? 1.0 : 0.0,
          open ? 300 : 120,
          curve: open ? _ease : Curves.ease,
          delay: delay,
        );
        _move(row.blur, open ? 0.0 : 3.0, open ? 300 : 120, delay: delay);
        _move(
          row.position,
          open ? 1.0 : 0.0,
          open ? 500 : 200,
          curve: open ? const Cubic(.34, 1.5, .5, 1) : Curves.ease,
          delay: delay,
        );
        if (!open) row.hovered = false;
        _moveRowIcon(row);
      }
      if (focusFirst) {
        _later(_reduceMotion ? 0 : 60, () {
          if (opening != _opening) return;
          _rows.first.focus.requestFocus();
          _mark(0);
        });
      }
    });
  }

  void _moveDisc() {
    final angle = _done ? 360.0 : (_open ? 135.0 : 0.0);
    _move(_rotation, angle, 550, curve: _iconSpring);
  }

  void _select(MorphingPopoverAction action) {
    if (!_open) return;
    _setOpen(false);
    _toggleFocus.requestFocus();
    final selection = ++_selection;
    setState(() {
      _move(_labelVisibility, 1.0, 160);
      _later(_reduceMotion ? 0 : 260, () {
        if (selection == _selection) _swapLabel(action.confirmation, selection);
      });
      _later(_reduceMotion ? 1400 : 2000, () {
        if (selection == _selection) _swapLabel(null, selection);
      });
    });
    action.onSelected?.call();
  }

  void _swapLabel(String? confirmation, int selection) {
    _move(_labelVisibility, 0.0, 160);
    _later(_reduceMotion ? 0 : 160, () {
      if (selection != _selection) return;
      _label = confirmation ?? widget.label;
      _done = confirmation != null;
      if (!_open) _move(_width, _labelWidth(), 500, curve: _closeWidth);
      _moveColors();
      _moveDisc();
      _move(_checkOpacity, _done ? 1.0 : 0.0, 200);
      _move(_checkTransform, _done ? 1.0 : 0.0, 450, curve: _iconSpring);
      _move(_checkStroke, _done ? 1.0 : 0.0, 300, curve: _ease, delay: 120);
      _move(_labelVisibility, 1.0, 160);
    });
  }

  void _mark(int? index) {
    if (index != null) {
      _move(
        _highlightY,
        index * _rowHeight,
        380,
        curve: const Cubic(.34, 1.4, .5, 1),
      );
    }
    _move(_highlightOpacity, index == null ? 0.0 : 1.0, 200);
  }

  void _moveRowIcon(_RowMotion row) {
    final keyboardFocus =
        row.focus.hasFocus &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    _move(
      row.icon,
      _open && (row.hovered || keyboardFocus) ? 1.0 : 0.0,
      450,
      curve: const Cubic(.34, 1.8, .5, 1),
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final index = _rows.indexWhere((row) => row.focus.hasPrimaryFocus);
    final isUp = key == LogicalKeyboardKey.arrowUp;
    final isDown = key == LogicalKeyboardKey.arrowDown;
    if (!_open && _toggleFocus.hasPrimaryFocus && (isUp || isDown)) {
      _setOpen(true, focusFirst: true);
      return KeyEventResult.handled;
    }
    if (!_open) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.escape) {
      _setOpen(false);
      _toggleFocus.requestFocus();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.tab && index != -1) {
      _setOpen(false);
      return KeyEventResult.ignored;
    }
    if (index == -1) return KeyEventResult.ignored;
    final count = _rows.length;
    final target = switch (key) {
      LogicalKeyboardKey.arrowUp => (index - 1 + count) % count,
      LogicalKeyboardKey.arrowDown => (index + 1) % count,
      LogicalKeyboardKey.home => 0,
      LogicalKeyboardKey.end => count - 1,
      _ => null,
    };
    if (target == null) return KeyEventResult.ignored;
    _rows[target].focus.requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    onKeyEvent: _onKey,
    child: SizedBox(
      width: 340,
      height: _openHeight + 72,
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: 36,
              child: TapRegion(
                onTapOutside: _open ? (_) => _setOpen(false) : null,
                child: _surface(constraints.maxWidth),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _surface(double maxWidth) {
    final shadow = _shadow.at(_now);
    final radius = BorderRadius.circular(_radius.at(_now));
    return SizedBox(
      width: math.min(_width.at(_now), maxWidth),
      height: _height.at(_now),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _palette.background,
          borderRadius: radius,
          boxShadow: [
            BoxShadow(color: _palette.outline, spreadRadius: 1),
            BoxShadow(
              color: _palette.shadow,
              offset: Offset(0, _lerp(2, 4, shadow)),
              blurRadius: _lerp(4, 8, shadow),
              spreadRadius: _lerp(-2, -4, shadow),
            ),
            BoxShadow(
              color: _palette.strongShadow,
              offset: Offset(0, _lerp(12, 30, shadow)),
              blurRadius: _lerp(26, 50, shadow),
              spreadRadius: _lerp(-14, -24, shadow),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 44,
                child: _trigger(maxWidth),
              ),
              if (_showMenu)
                Positioned(
                  top: 44,
                  left: 6,
                  right: 6,
                  height: _rowHeight * _rows.length,
                  child: _menu(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _trigger(double maxWidth) => MouseRegion(
    onEnter: (_) => setState(() {
      _hovered = true;
      _moveColors();
    }),
    onExit: (_) => setState(() {
      _hovered = false;
      _moveColors();
    }),
    child: Listener(
      onPointerDown: (_) => setState(() {
        _pressed = true;
        _moveColors();
      }),
      onPointerUp: (_) => _releaseTrigger(),
      onPointerCancel: (_) => _releaseTrigger(),
      child: _PopoverButton(
        focusNode: _toggleFocus,
        label: _label,
        expanded: _open,
        focusColor: _palette.accent,
        focusInset: 1,
        radius: 22,
        onPressed: () {
          _toggleFocus.requestFocus();
          _setOpen(!_open);
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _buttonFill.at(_now),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 13,
                top: 13,
                width: 18,
                height: 18,
                child: Transform.rotate(
                  angle: _rotation.at(_now) * math.pi / 180,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _discColor.at(_now),
                      shape: BoxShape.circle,
                    ),
                    child: CustomPaint(
                      painter: _DiscMark(
                        color: _iconColor.at(_now),
                        check: _checkOpacity.at(_now),
                        morph: _checkTransform.at(_now),
                        stroke: _checkStroke.at(_now),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 39,
                top: 0,
                height: 44,
                width: math.max(0, maxWidth - 39 - 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Transform.scale(
                    scale: _labelScale.at(_now),
                    alignment: Alignment.centerLeft,
                    child: _fadeBlur(
                      opacity: _labelVisibility.at(_now),
                      blur: 4 * (1 - _labelVisibility.at(_now)),
                      child: Text(
                        _label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _triggerText.copyWith(
                          color: _labelColor.at(_now),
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
    ),
  );

  void _releaseTrigger() => setState(() {
    _pressed = false;
    _moveColors();
  });

  Widget _menu() => ExcludeSemantics(
    excluding: !_open,
    child: ExcludeFocus(
      excluding: !_open,
      child: IgnorePointer(
        ignoring: !_open,
        child: Semantics(
          container: true,
          role: ui.SemanticsRole.menu,
          label: widget.label,
          child: MouseRegion(
            onExit: (_) {
              if (!_rows.any((row) => row.focus.hasFocus)) {
                setState(() => _mark(null));
              }
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  top: _highlightY.at(_now),
                  left: 0,
                  right: 0,
                  height: _rowHeight,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: _palette.hover.withValues(
                          alpha: _highlightOpacity.at(_now),
                        ),
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),
                for (var i = 0; i < _rows.length; i++)
                  Positioned(
                    top: i * _rowHeight,
                    left: 0,
                    right: 0,
                    height: _rowHeight,
                    child: _item(i, widget.actions[i]),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _item(int index, MorphingPopoverAction action) {
    final row = _rows[index];
    final position = row.position.at(_now);
    final icon = row.icon.at(_now);
    final tint = _palette.tint(action.glyph);
    return Transform.translate(
      offset: Offset(0, -8 * (1 - position)),
      child: Transform.scale(
        scale: .97 + .03 * position,
        child: MouseRegion(
          onEnter: (_) => setState(() {
            row.hovered = _open;
            if (_open) _mark(index);
            _moveRowIcon(row);
          }),
          onExit: (_) => setState(() {
            row.hovered = false;
            _moveRowIcon(row);
          }),
          child: _fadeBlur(
            opacity: row.opacity.at(_now),
            blur: row.blur.at(_now),
            child: _PopoverButton(
              focusNode: row.focus,
              label: action.label,
              focusColor: _palette.accent,
              focusInset: 0,
              radius: 13,
              onFocus: (focused) {
                if (!mounted) return;
                setState(() {
                  if (focused && _open) _mark(index);
                  _moveRowIcon(row);
                });
              },
              onPressed: () => _select(action),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  textDirection: TextDirection.ltr,
                  children: [
                    Transform.rotate(
                      angle: -6 * math.pi / 180 * icon,
                      child: Transform.scale(
                        scale: 1 + .1 * icon,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: tint.withValues(alpha: .15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: CustomPaint(
                            size: const Size.square(16),
                            painter: _ActionMark(action.glyph, tint),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        action.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _rowText.copyWith(color: _palette.ink),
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

  Widget _fadeBlur({
    required double opacity,
    required double blur,
    required Widget child,
  }) => Opacity(
    opacity: opacity,
    alwaysIncludeSemantics: true,
    child: ImageFiltered(
      enabled: blur > 0,
      imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      child: child,
    ),
  );
}

class _PopoverButton extends StatefulWidget {
  const _PopoverButton({
    required this.focusNode,
    required this.label,
    this.expanded,
    required this.focusColor,
    required this.focusInset,
    required this.radius,
    this.onFocus,
    required this.onPressed,
    required this.child,
  });

  final FocusNode focusNode;
  final String label;
  final bool? expanded;
  final Color focusColor;
  final double focusInset;
  final double radius;
  final ValueChanged<bool>? onFocus;
  final VoidCallback onPressed;
  final Widget child;

  @override
  State<_PopoverButton> createState() => _PopoverButtonState();
}

class _PopoverButtonState extends State<_PopoverButton> {
  bool _showFocus = false;
  bool _focused = false;

  Object? _activate(Intent intent) {
    widget.onPressed();
    return null;
  }

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    focusNode: widget.focusNode,
    mouseCursor: SystemMouseCursors.click,
    includeFocusSemantics: false,
    onFocusChange: (focused) {
      setState(() => _focused = focused);
      widget.onFocus?.call(focused);
    },
    onShowFocusHighlight: (show) => setState(() => _showFocus = show),
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: _activate),
      ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
        onInvoke: _activate,
      ),
    },
    child: Semantics(
      container: true,
      button: widget.expanded != null,
      role: widget.expanded == null ? ui.SemanticsRole.menuItem : null,
      label: widget.label,
      expanded: widget.expanded,
      focusable: true,
      focused: _focused,
      onTap: widget.onPressed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.onPressed,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(child: widget.child),
            if (_showFocus)
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.all(widget.focusInset),
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: widget.focusColor, width: 2),
                        borderRadius: BorderRadius.circular(
                          widget.radius - widget.focusInset,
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

class _Palette {
  const _Palette(this.dark);

  final bool dark;
  Color get surface => dark ? const Color(0xff13141c) : Colors.white;
  Color get background => dark ? const Color(0xff1a1b25) : surface;
  Color get hover => dark ? const Color(0xff252632) : const Color(0xfff5f3ef);
  Color get active => dark ? const Color(0xff252632) : const Color(0xffeae7e1);
  Color get ink => dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
  Color get secondaryInk =>
      dark ? ink.withValues(alpha: .68) : const Color(0xff57535f);
  Color get muted =>
      dark ? ink.withValues(alpha: .42) : const Color(0xff8e8a97);
  Color get accent => dark ? const Color(0xffb7a4ff) : const Color(0xff6a57f2);
  Color get accentInk => dark ? const Color(0xff0b0c12) : Colors.white;
  Color get mint => dark ? const Color(0xff7ee8c0) : const Color(0xff119c72);
  Color get outline =>
      dark ? Colors.white.withValues(alpha: .16) : ink.withValues(alpha: .17);
  Color get shadow => dark ? const Color(0x73000000) : const Color(0x24281e50);
  Color get strongShadow =>
      dark ? const Color(0xb8000000) : const Color(0x4d281e50);

  Color tint(MorphingPopoverGlyph glyph) => switch (glyph) {
    MorphingPopoverGlyph.document =>
      dark ? const Color(0xff7db4ff) : const Color(0xff2f7bea),
    MorphingPopoverGlyph.folder =>
      dark ? const Color(0xffffc15e) : const Color(0xffd98c12),
    MorphingPopoverGlyph.upload => mint,
    MorphingPopoverGlyph.template => accent,
  };
}

Paint _outline(Color color, double width) => Paint()
  ..color = color
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..style = PaintingStyle.stroke;

class _DiscMark extends CustomPainter {
  const _DiscMark({
    required this.color,
    required this.check,
    required this.morph,
    required this.stroke,
  });

  final Color color;
  final double check;
  final double morph;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    if (check < 1) {
      canvas.save();
      _transform(canvas, _lerp(1, .3, morph), 0);
      final paint = _outline(
        color.withValues(alpha: color.a * (1 - check)),
        2.6,
      );
      canvas.drawLine(const Offset(5, 1.5), const Offset(5, 8.5), paint);
      canvas.drawLine(const Offset(1.5, 5), const Offset(8.5, 5), paint);
      canvas.restore();
    }
    if (check > 0 && stroke > 0) {
      canvas.save();
      _transform(canvas, _lerp(.3, 1, morph), _lerp(-math.pi / 4, 0, morph));
      final path = Path()
        ..moveTo(2, 5.2)
        ..lineTo(4, 7.2)
        ..lineTo(8, 2.8);
      final metric = path.computeMetrics().first;
      canvas.drawPath(
        metric.extractPath(0, math.min(metric.length, stroke * 12)),
        _outline(color.withValues(alpha: color.a * check), 2.6),
      );
      canvas.restore();
    }
  }

  void _transform(Canvas canvas, double scale, double rotation) {
    canvas.translate(9, 9);
    canvas.rotate(rotation);
    canvas.scale(scale);
    canvas.translate(-5, -5);
  }

  @override
  bool shouldRepaint(_DiscMark oldDelegate) =>
      color != oldDelegate.color ||
      check != oldDelegate.check ||
      morph != oldDelegate.morph ||
      stroke != oldDelegate.stroke;
}

class _ActionMark extends CustomPainter {
  const _ActionMark(this.glyph, this.color);

  final MorphingPopoverGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    const r2 = Radius.circular(2);
    const r25 = Radius.circular(2.5);
    final path = Path();
    switch (glyph) {
      case MorphingPopoverGlyph.document:
        path
          ..moveTo(14, 3)
          ..lineTo(7, 3)
          ..arcToPoint(const Offset(5, 5), radius: r2, clockwise: false)
          ..lineTo(5, 19)
          ..arcToPoint(const Offset(7, 21), radius: r2, clockwise: false)
          ..lineTo(17, 21)
          ..arcToPoint(const Offset(19, 19), radius: r2, clockwise: false)
          ..lineTo(19, 8)
          ..close()
          ..moveTo(14, 3)
          ..lineTo(14, 8)
          ..lineTo(19, 8)
          ..moveTo(9, 13)
          ..lineTo(15, 13)
          ..moveTo(9, 17)
          ..lineTo(13, 17);
      case MorphingPopoverGlyph.folder:
        path
          ..moveTo(3, 7.5)
          ..arcToPoint(const Offset(5.5, 5), radius: r25)
          ..lineTo(9, 5)
          ..lineTo(11, 7.5)
          ..lineTo(18.5, 7.5)
          ..arcToPoint(const Offset(21, 10), radius: r25)
          ..lineTo(21, 16.5)
          ..arcToPoint(const Offset(18.5, 19), radius: r25)
          ..lineTo(5.5, 19)
          ..arcToPoint(const Offset(3, 16.5), radius: r25)
          ..close();
      case MorphingPopoverGlyph.upload:
        path
          ..moveTo(12, 15)
          ..lineTo(12, 4)
          ..moveTo(7.5, 8.5)
          ..lineTo(12, 4)
          ..lineTo(16.5, 8.5)
          ..moveTo(4, 15)
          ..lineTo(4, 18)
          ..arcToPoint(const Offset(6, 20), radius: r2, clockwise: false)
          ..lineTo(18, 20)
          ..arcToPoint(const Offset(20, 18), radius: r2, clockwise: false)
          ..lineTo(20, 15);
      case MorphingPopoverGlyph.template:
        const corners = Radius.circular(1.8);
        for (final point in [
          const Offset(3.5, 3.5),
          const Offset(13.5, 3.5),
          const Offset(3.5, 13.5),
        ]) {
          path.addRRect(
            RRect.fromRectAndRadius(point & const Size.square(7), corners),
          );
        }
        path
          ..moveTo(17, 13.5)
          ..lineTo(17, 20.5)
          ..moveTo(13.5, 17)
          ..lineTo(20.5, 17);
    }
    canvas.drawPath(path, _outline(color, 1.9));
  }

  @override
  bool shouldRepaint(_ActionMark oldDelegate) =>
      glyph != oldDelegate.glyph || color != oldDelegate.color;
}
