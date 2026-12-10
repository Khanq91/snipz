// Lucian UX/UI Prompt #070 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#070
/// Stacking toasts. Copy this file into another Flutter project.
/// Origin: adapted from Lucian Labs. Deps: Flutter only. Flutter: 3.44.5.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';

enum StackingToastKind { success, error, information, pending }

class StackingToast {
  const StackingToast({
    required this.kind,
    required this.title,
    required this.detail,
    this.actionLabel,
    this.onAction,
  });
  final StackingToastKind kind;
  final String title, detail;
  final String? actionLabel;
  final VoidCallback? onAction;
}

class StackingToasts extends StatefulWidget {
  const StackingToasts({
    super.key,
    this.initialToasts = const [],
    this.animate = true,
    this.initiallyExpanded = false,
    this.frozenAt,
    this.emptyLabel = 'Notifications stack up here',
  }) : assert(frozenAt == null || frozenAt >= 0);

  /// Pinned notifications in newest-first order.
  final List<StackingToast> initialToasts;
  final bool animate;
  final bool initiallyExpanded;
  final double? frozenAt;
  final String emptyLabel;

  @override
  StackingToastsState createState() => StackingToastsState();
}

const _lifetime = 4500.0;
const _spring = Cubic(.34, 1.45, .64, 1);
const _cardHeight = 68.0;
const _gap = 76.0;

class _Placement {
  const _Placement({
    this.x = 0,
    this.y = 0,
    this.s = 1,
    this.a = 1,
    this.r = 0,
  });
  final double x, y, s, a, r;

  _Placement lerp(_Placement to, double t, double fade) => _Placement(
    x: x + (to.x - x) * t,
    y: y + (to.y - y) * t,
    s: s + (to.s - s) * t,
    a: a + (to.a - a) * fade,
    r: r + (to.r - r) * t,
  );
}

class _Notice {
  _Notice(
    this.toast, {
    this.completion,
    this.completionAt,
    this.pinned = false,
  });
  StackingToast toast;
  StackingToast? completion;
  double? completionAt;
  bool pinned;
  double remaining = _lifetime;
  _Placement from = const _Placement(y: 90, s: .9, a: 0);
  _Placement to = const _Placement(y: 90, s: .9, a: 0);
  double start = 0;
  double? removeAt;
  double? drag;
  int depth = 0;

  _Placement frame(double now, bool snap) {
    final t = snap
        ? 1.0
        : _spring.transform(((now - start) / 500).clamp(0.0, 1.0));
    final fade = snap
        ? 1.0
        : Curves.ease.transform(((now - start) / 350).clamp(0.0, 1.0));
    final frame = from.lerp(to, t, fade);
    final dx = drag;
    if (dx == null) return frame;
    return _Placement(
      x: dx,
      y: frame.y,
      s: frame.s,
      a: math.max(.2, 1 - dx.abs() / 260),
    );
  }

  void move(_Placement destination, double now, bool snap) {
    from = frame(now, snap);
    to = destination;
    start = now;
  }
}

/// Use a [GlobalKey] attached to the host to enqueue notifications.
class StackingToastsState extends State<StackingToasts>
    with SingleTickerProviderStateMixin {
  final _active = <_Notice>[];
  final _leaving = <_Notice>[];
  late final _ticker = createTicker(_tick);
  Duration? _previous;
  double _time = 0;
  late bool _expanded = widget.initiallyExpanded;
  bool _hover = false, _focused = false, _reduce = false;
  String _announcement = '';
  bool get _snap => _reduce || widget.frozenAt != null;

  @override
  void initState() {
    super.initState();
    _active.addAll(
      widget.initialToasts.map((toast) => _Notice(toast, pinned: true)),
    );
    _layout();
    for (final entry in _active) {
      entry.from = entry.to;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = !widget.animate || MediaQuery.disableAnimationsOf(context);
    TickerMode.valuesOf(context);
    _previous = null;
    _syncClock();
  }

  @override
  void didUpdateWidget(StackingToasts oldWidget) {
    super.didUpdateWidget(oldWidget);
    _reduce = !widget.animate || MediaQuery.disableAnimationsOf(context);
    _syncClock();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  /// Enqueue a toast. An optional completion replaces a pending toast in place.
  void show(
    StackingToast toast, {
    StackingToast? completion,
    Duration? completionDelay,
  }) {
    final delay = completionDelay?.inMilliseconds ?? (_reduce ? 300 : 1800);
    final notice = _Notice(
      toast,
      completion: completion,
      completionAt: completion == null ? null : _time + delay,
    );
    setState(() {
      _active.insert(0, notice);
      _announcement = toast.title;
      _layout();
    });
    _syncClock();
  }

  void _layout() {
    for (var i = 0; i < _active.length; i++) {
      final entry = _active[i]..depth = i;
      entry.move(
        _expanded
            ? _Placement(y: -i * _gap)
            : _Placement(
                y: -i * 14.0,
                s: math.max(0.0, 1 - i * .06),
                a: i > 2 ? 0 : 1,
              ),
        _time,
        _snap,
      );
    }
  }

  void _expand(bool value) {
    if (_expanded == value) return;
    setState(() {
      _expanded = value;
      _layout();
    });
    _syncClock();
  }

  void _dismiss(_Notice entry, [int direction = 0]) {
    if (!_active.remove(entry)) return;
    final frame = entry.frame(_time, _snap);
    entry.drag = null;
    if (!_snap) {
      entry.from = frame;
      entry.to = _Placement(
        x: direction == 0 ? frame.x : direction * 420.0,
        y: frame.y,
        s: direction == 0 ? frame.s : 1,
        a: 0,
        r: direction * 8 * math.pi / 180,
      );
      entry.start = _time;
      entry.removeAt = _time + 450;
      _leaving.add(entry);
    }
    _layout();
  }

  void _remove(_Notice entry, [int direction = 0]) {
    setState(() => _dismiss(entry, direction));
    _syncClock();
  }

  void _syncClock() {
    final front = _active.firstOrNull;
    final ongoing =
        _leaving.isNotEmpty ||
        _active.any(
          (entry) =>
              entry.completion != null ||
              (!_snap &&
                  (entry.toast.kind == StackingToastKind.pending ||
                      _time - entry.start < 500)),
        ) ||
        (!_expanded &&
            front != null &&
            !front.pinned &&
            front.toast.kind != StackingToastKind.pending);
    if (widget.frozenAt == null && ongoing) {
      if (!_ticker.isActive) {
        _previous = null;
        _ticker.start();
      }
    } else if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  void _tick(Duration elapsed) {
    final dt = _previous == null
        ? 0.0
        : math.min(64000, (elapsed - _previous!).inMicroseconds) / 1000;
    _previous = elapsed;
    setState(() {
      _time += dt;
      final front = _active.firstOrNull;
      if (!_expanded &&
          front != null &&
          !front.pinned &&
          front.toast.kind != StackingToastKind.pending) {
        front.remaining -= dt;
        if (front.remaining <= 0) _dismiss(front);
      }
      for (final entry in _active) {
        if (entry.completionAt != null && _time >= entry.completionAt!) {
          entry.toast = entry.completion!;
          entry.completion = null;
          entry.completionAt = null;
          entry.remaining = _lifetime;
          _announcement = entry.toast.title;
        }
      }
      _leaving.removeWhere((entry) => _time >= entry.removeAt!);
    });
    _syncClock();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _ToastColors(
      Theme.of(context).brightness == Brightness.dark,
    );
    return SizedBox(
      height: 300,
      child: Focus(
        canRequestFocus: false,
        onFocusChange: (focused) {
          _focused = focused;
          _expand(focused || _hover);
        },
        child: MouseRegion(
          onEnter: (_) {
            _hover = true;
            _expand(true);
          },
          onExit: (_) {
            _hover = false;
            if (!_focused) _expand(false);
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (_active.length > 1) _expand(!_expanded);
            },
            child: Semantics(
              container: true,
              label: 'Notifications',
              child: LayoutBuilder(
                builder: (context, box) {
                  final height = math.max(
                    box.maxHeight,
                    _expanded ? _active.length * _gap : 0.0,
                  );
                  return SingleChildScrollView(
                    clipBehavior: _expanded ? Clip.hardEdge : Clip.none,
                    reverse: true,
                    primary: false,
                    physics: _expanded
                        ? const ClampingScrollPhysics()
                        : const NeverScrollableScrollPhysics(),
                    child: SizedBox(
                      height: height,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 24,
                            child: IgnorePointer(
                              child: AnimatedOpacity(
                                opacity: _active.isEmpty ? 1 : 0,
                                duration: _snap
                                    ? Duration.zero
                                    : const Duration(milliseconds: 300),
                                child: Text(
                                  widget.emptyLabel,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: colors.muted,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // The newest card is painted last to keep it above the others.
                          for (final entry in [
                            ..._active.reversed,
                            ..._leaving,
                          ])
                            _card(entry, colors),
                          Positioned(
                            left: 0,
                            bottom: 0,
                            width: 1,
                            height: 1,
                            child: Semantics(
                              liveRegion: true,
                              label: _announcement,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(_Notice entry, _ToastColors colors) {
    final toast = entry.toast;
    final frame = entry.frame(_time, _snap);
    final leaving = entry.removeAt != null;
    final hidden = !_expanded && entry.depth > 0;
    final enabled = !leaving && !hidden;
    final tint = colors.tint(toast.kind);
    final x = frame.x, y = frame.y;
    return Positioned(
      key: ObjectKey(entry),
      left: 0,
      right: 0,
      bottom: 0,
      height: _cardHeight,
      child: Transform.translate(
        offset: Offset(x, y),
        child: Transform.rotate(
          angle: frame.r,
          child: Transform.scale(
            scale: frame.s,
            alignment: Alignment.bottomCenter,
            child: Opacity(
              opacity: frame.a,
              child: IgnorePointer(
                ignoring: !enabled,
                child: ExcludeFocus(
                  excluding: !enabled,
                  child: ExcludeSemantics(
                    excluding: !enabled,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragStart: (_) =>
                          setState(() => entry.drag = 0),
                      onHorizontalDragUpdate: (details) => setState(() {
                        entry.drag = (entry.drag ?? 0) + details.delta.dx;
                      }),
                      onHorizontalDragEnd: (_) => _endDrag(entry),
                      onHorizontalDragCancel: () => _endDrag(entry),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(color: colors.line, spreadRadius: 1),
                            BoxShadow(
                              color: colors.shadow,
                              offset: const Offset(0, 16),
                              blurRadius: 30,
                              spreadRadius: -18,
                            ),
                          ],
                        ),
                        child: AnimatedOpacity(
                          opacity: hidden ? 0 : 1,
                          duration: _snap
                              ? Duration.zero
                              : const Duration(milliseconds: 250),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    14,
                                    12,
                                    12,
                                    12,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: tint.withValues(alpha: .15),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: CustomPaint(
                                          size: const Size.square(18),
                                          painter: _Mark(
                                            toast.kind,
                                            tint,
                                            _reduce
                                                ? 0
                                                : ((widget.frozenAt ??
                                                              _time / 1000) /
                                                          .7) %
                                                      1,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              toast.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: colors.ink,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -.28,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              toast.detail,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: colors.muted,
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (toast.actionLabel != null) ...[
                                        TextButton(
                                          style: TextButton.styleFrom(
                                            visualDensity:
                                                VisualDensity.compact,
                                            minimumSize: const Size(0, 32),
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 11,
                                            ),
                                            foregroundColor: colors.ink,
                                            backgroundColor: colors.well,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                          onPressed: () {
                                            _remove(entry);
                                            toast.onAction?.call();
                                          },
                                          child: Text(
                                            toast.actionLabel!,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                      ],
                                      IconButton(
                                        constraints:
                                            const BoxConstraints.tightFor(
                                              width: 30,
                                              height: 30,
                                            ),
                                        padding: EdgeInsets.zero,
                                        tooltip: 'Dismiss',
                                        style: IconButton.styleFrom(
                                          foregroundColor: colors.muted,
                                          minimumSize: const Size(30, 30),
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        onPressed: () => _remove(entry),
                                        icon: CustomPaint(
                                          size: const Size.square(14),
                                          painter: _Mark(null, colors.muted, 0),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 16,
                                right: 16,
                                bottom: 0,
                                height: 2,
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: (entry.remaining / _lifetime)
                                      .clamp(0.0, 1.0),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: tint.withValues(alpha: .5),
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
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
      ),
    );
  }

  void _endDrag(_Notice entry) {
    final x = entry.drag ?? 0;
    if (x.abs() > 90) {
      _remove(entry, x > 0 ? 1 : -1);
      return;
    }
    setState(() {
      entry.move(entry.to, _time, _snap);
      entry.drag = null;
    });
    _syncClock();
  }
}

class _ToastColors {
  const _ToastColors(this.dark);
  final bool dark;
  Color get surface => dark ? const Color(0xff13141c) : Colors.white;
  Color get well => dark ? const Color(0xff1a1b25) : const Color(0xfff5f3ef);
  Color get ink => dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
  Color get muted =>
      dark ? ink.withValues(alpha: .42) : const Color(0xff8e8a97);
  Color get line => dark ? const Color(0x14ffffff) : const Color(0x1716151b);
  Color get shadow => dark ? const Color(0xb8000000) : const Color(0x4d281e50);
  Color tint(StackingToastKind kind) => switch (kind) {
    StackingToastKind.success =>
      dark ? const Color(0xff7ee8c0) : const Color(0xff119c72),
    StackingToastKind.error =>
      dark ? const Color(0xffff7d8c) : const Color(0xffd93a55),
    StackingToastKind.information =>
      dark ? const Color(0xffb7a4ff) : const Color(0xff6a57f2),
    StackingToastKind.pending =>
      dark ? const Color(0xffffb26b) : const Color(0xffd6731e),
  };
}

class _Mark extends CustomPainter {
  const _Mark(this.kind, this.color, this.spin);
  final StackingToastKind? kind;
  final Color color;
  final double spin;
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path();
    switch (kind) {
      case null:
        path
          ..moveTo(3.5, 3.5)
          ..lineTo(10.5, 10.5)
          ..moveTo(10.5, 3.5)
          ..lineTo(3.5, 10.5);
      case StackingToastKind.success:
        path
          ..moveTo(4, 9.4)
          ..lineTo(7.2, 12.6)
          ..lineTo(14, 5.6);
      case StackingToastKind.error:
        path
          ..moveTo(9, 5)
          ..lineTo(9, 10)
          ..moveTo(9, 13)
          ..lineTo(9.01, 13);
      case StackingToastKind.information:
        path
          ..moveTo(3.5, 4.5)
          ..lineTo(14.5, 4.5)
          ..lineTo(14.5, 11.5)
          ..lineTo(8.5, 11.5)
          ..lineTo(5.5, 14)
          ..lineTo(5.5, 11.5)
          ..lineTo(3.5, 11.5)
          ..close();
      case StackingToastKind.pending:
        canvas.drawArc(
          const Rect.fromLTWH(1.25, 1.25, 15.5, 15.5),
          math.pi / 4 + 2 * math.pi * spin,
          1.5 * math.pi,
          false,
          stroke..strokeCap = StrokeCap.butt,
        );
    }
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(_Mark oldDelegate) =>
      kind != oldDelegate.kind ||
      color != oldDelegate.color ||
      spin != oldDelegate.spin;
}
