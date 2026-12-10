// Lucian UX/UI Prompt #292 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#292
/// Filter-and-reflow gallery. Copy this file into another Flutter project.
/// Origin: adapted from Lucian Labs. Deps: Flutter only. Flutter: 3.44.5.
library;

import 'dart:math' as math;
import 'dart:ui' show FontFeature, lerpDouble;

import 'package:flutter/material.dart';

const _ease = Cubic(.25, .1, .25, 1);
const _reflow = Cubic(.3, 1.25, .4, 1);
const _tileSize = 68.0;
const _stride = 76.0;
const _columns = 4;
const _transformMs = 600;
const _opacityMs = 350;
const _staggerMs = 35;

enum ReflowGalleryShape {
  circle('Circle'),
  square('Square'),
  triangle('Triangle');

  const ReflowGalleryShape(this.label);

  final String label;
}

@immutable
class ReflowGalleryTile {
  const ReflowGalleryTile({
    required this.id,
    required this.shape,
    required this.color,
    this.semanticLabel,
  });

  final String id;
  final ReflowGalleryShape shape;
  final Color color;
  final String? semanticLabel;
}

class FilterAndReflowGallery extends StatefulWidget {
  const FilterAndReflowGallery({
    super.key,
    required this.tiles,
    this.initialFilter,
    this.onFilterChanged,
    this.animate = true,
  });

  final List<ReflowGalleryTile> tiles;
  final ReflowGalleryShape? initialFilter;
  final ValueChanged<ReflowGalleryShape?>? onFilterChanged;
  final bool animate;

  @override
  State<FilterAndReflowGallery> createState() => _FilterAndReflowGalleryState();
}

class _FilterAndReflowGalleryState extends State<FilterAndReflowGallery> {
  late ReflowGalleryShape? _filter = widget.initialFilter;
  final _scroll = ScrollController(keepScrollOffset: false);

  void _select(ReflowGalleryShape? filter) {
    if (filter == _filter) return;
    setState(() => _filter = filter);
    if (_scroll.hasClients && _scroll.offset != 0) _scroll.jumpTo(0);
    widget.onFilterChanged?.call(filter);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final surface = dark ? const Color(0xff13141c) : Colors.white;
    final chipSurface = dark
        ? const Color(0xff1a1b25)
        : const Color(0xfff5f3ef);
    final ink = dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
    final chipInk = dark ? const Color(0xadf4f0e8) : const Color(0xff57535f);
    final faint = dark ? const Color(0x6bf4f0e8) : const Color(0xff8e8a97);
    final page = dark ? const Color(0xff07080d) : const Color(0xfff4f2ee);
    final accent = dark ? const Color(0xffb7a4ff) : const Color(0xff6a57f2);
    const radius = BorderRadius.all(Radius.circular(28));
    var count = 0;
    final slots = [
      for (final tile in widget.tiles)
        if (_filter == null || tile.shape == _filter) count++ else null,
    ];
    return SizedBox(
      width: 340,
      height: 350,
      child: DefaultTextStyle(
        style: theme.textTheme.bodyMedium!.copyWith(color: ink),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: radius,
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
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    label: 'Shape filter',
                    container: true,
                    explicitChildNodes: true,
                    child: Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        for (final shape in [
                          null,
                          ...ReflowGalleryShape.values,
                        ])
                          _ShapeChip(
                            label: shape?.label ?? 'All',
                            pressed: shape == _filter,
                            duration: Duration(
                              milliseconds: widget.animate && !reduced
                                  ? 250
                                  : 0,
                            ),
                            normalBackground: chipSurface,
                            normalInk: chipInk,
                            pressedBackground: ink,
                            pressedInk: page,
                            accent: accent,
                            onPressed: () => _select(shape),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Text(
                      '$count showing',
                      style: TextStyle(
                        color: faint,
                        fontSize: 11.5,
                        height: 15 / 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.115,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(child: _grid(slots, reduced)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _grid(List<int?> slots, bool reduced) => LayoutBuilder(
    builder: (context, box) {
      const gridWidth = (_columns - 1) * _stride + _tileSize;
      final scale = math.min(1.0, box.maxWidth / gridWidth);
      final rows = (widget.tiles.length + _columns - 1) ~/ _columns;
      final height = rows == 0
          ? 0.0
          : ((rows - 1) * _stride + _tileSize) * scale;
      return ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: SingleChildScrollView(
          controller: _scroll,
          primary: false,
          // Reflow can overshoot the grid's origin, as in the reference.
          clipBehavior: height > box.maxHeight ? Clip.hardEdge : Clip.none,
          child: SizedBox(
            height: math.max(height, box.maxHeight),
            width: box.maxWidth,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final (index, tile) in widget.tiles.indexed)
                  _ReflowTile(
                    key: ValueKey(tile.id),
                    tile: tile,
                    originalSlot: index,
                    slot: slots[index],
                    scale: scale,
                    animate: widget.animate,
                    reduced: reduced,
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ShapeChip extends StatefulWidget {
  const _ShapeChip({
    required this.label,
    required this.pressed,
    required this.duration,
    required this.normalBackground,
    required this.normalInk,
    required this.pressedBackground,
    required this.pressedInk,
    required this.accent,
    required this.onPressed,
  });

  final String label;
  final bool pressed;
  final Duration duration;
  final Color normalBackground;
  final Color normalInk;
  final Color pressedBackground;
  final Color pressedInk;
  final Color accent;
  final VoidCallback onPressed;

  @override
  State<_ShapeChip> createState() => _ShapeChipState();
}

class _ShapeChipState extends State<_ShapeChip> {
  final _focus = FocusNode();
  bool _focusRing = false;

  void _activate() {
    _focus.requestFocus();
    widget.onPressed();
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    focusNode: _focus,
    mouseCursor: SystemMouseCursors.click,
    onShowFocusHighlight: (show) => setState(() => _focusRing = show),
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(
        onInvoke: (_) => _activate(),
      ),
    },
    child: Semantics(
      button: true,
      toggled: widget.pressed,
      label: widget.label,
      onTap: _activate,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: _activate,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(end: widget.pressed ? 1.0 : 0.0),
              duration: widget.duration,
              curve: _ease,
              builder: (context, value, _) => DecoratedBox(
                decoration: BoxDecoration(
                  color: Color.lerp(
                    widget.normalBackground,
                    widget.pressedBackground,
                    value,
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: SizedBox(
                    height: 32,
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        widget.label,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: const FontWeight(750),
                          letterSpacing: -.125,
                          color: Color.lerp(
                            widget.normalInk,
                            widget.pressedInk,
                            value,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_focusRing)
              Positioned(
                left: -5,
                right: -5,
                top: -5,
                bottom: -5,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: widget.accent, width: 2),
                      borderRadius: BorderRadius.circular(999),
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

typedef _TilePose = ({Offset offset, double scale});

Offset _slotOffset(int slot) =>
    Offset((slot % _columns) * _stride, (slot ~/ _columns) * _stride);

class _ReflowTile extends StatefulWidget {
  const _ReflowTile({
    super.key,
    required this.tile,
    required this.originalSlot,
    required this.slot,
    required this.scale,
    required this.animate,
    required this.reduced,
  });

  final ReflowGalleryTile tile;
  final int originalSlot;
  final int? slot;
  final double scale;
  final bool animate;
  final bool reduced;

  @override
  State<_ReflowTile> createState() => _ReflowTileState();
}

class _ReflowTileState extends State<_ReflowTile>
    with TickerProviderStateMixin {
  late final _move = AnimationController(
    vsync: this,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );
  late final _fade = AnimationController(
    vsync: this,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );
  late final _clock = Listenable.merge([_move, _fade]);
  late _TilePose _to = (
    offset: _slotOffset(widget.slot ?? widget.originalSlot),
    scale: widget.slot == null ? .2 : 1,
  );
  late _TilePose _from = _to;
  late double _toOpacity = widget.slot == null ? 0 : 1;
  late double _fromOpacity = _toOpacity;
  int _moveDelay = 0;
  int _fadeDelay = 0;
  int _moveDuration = _transformMs;
  int _fadeDuration = _opacityMs;

  _TilePose get _pose {
    final progress = _progress(_move.value, _moveDelay, _moveDuration, _reflow);
    return (
      offset: Offset.lerp(_from.offset, _to.offset, progress)!,
      scale: lerpDouble(_from.scale, _to.scale, progress)!,
    );
  }

  double get _opacity {
    final progress = _progress(_fade.value, _fadeDelay, _fadeDuration, _ease);
    return lerpDouble(_fromOpacity, _toOpacity, progress)!;
  }

  @override
  void didUpdateWidget(_ReflowTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    final slot = widget.slot;
    final target = slot == null
        ? (offset: _to.offset, scale: .2)
        : (offset: _slotOffset(slot), scale: 1.0);
    final opacity = slot == null ? 0.0 : 1.0;
    if (!widget.animate || widget.reduced != oldWidget.reduced) {
      _from = _to = target;
      _fromOpacity = _toOpacity = opacity;
      _move.value = _fade.value = 1;
      return;
    }

    final restored = slot != null && oldWidget.slot == null;
    // The reference resets the transition shorthand for returning tiles.
    // That also clears the inline delay set earlier in the same update.
    final delay = slot == null || restored ? 0 : slot * _staggerMs;
    if (_to != target || restored) {
      _from = restored ? (offset: target.offset, scale: 0.0) : _pose;
      _to = target;
      _moveDelay = delay;
      _moveDuration = widget.reduced ? 0 : _transformMs;
      _start(_move, _moveDelay + _moveDuration);
    }
    if (_toOpacity != opacity) {
      _fromOpacity = restored ? 0 : _opacity;
      _toOpacity = opacity;
      _fadeDelay = delay;
      _fadeDuration = widget.reduced ? 0 : _opacityMs;
      _start(_fade, _fadeDelay + _fadeDuration);
    }
  }

  void _start(AnimationController controller, int milliseconds) {
    if (milliseconds == 0) {
      controller.value = 1;
    } else {
      controller.duration = Duration(milliseconds: milliseconds);
      controller.forward(from: 0);
    }
  }

  double _progress(double value, int delay, int duration, Curve curve) {
    if (value == 1) return 1;
    if (duration == 0) return 0;
    return curve.transform(
      ((value * (delay + duration) - delay) / duration).clamp(0.0, 1.0),
    );
  }

  @override
  void dispose() {
    _move.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _clock,
    builder: (context, child) {
      final pose = _pose;
      return Positioned(
        left: pose.offset.dx * widget.scale,
        top: pose.offset.dy * widget.scale,
        width: _tileSize * widget.scale,
        height: _tileSize * widget.scale,
        child: Transform.scale(
          scale: pose.scale,
          child: Opacity(
            opacity: _opacity,
            alwaysIncludeSemantics: true,
            child: child,
          ),
        ),
      );
    },
    child: ExcludeSemantics(
      excluding: widget.slot == null,
      child: Semantics(
        image: true,
        label: widget.tile.semanticLabel ?? widget.tile.shape.label,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: widget.tile.color,
            borderRadius: BorderRadius.circular(16 * widget.scale),
          ),
          child: Center(
            child: CustomPaint(
              size: Size.square(30 * widget.scale),
              painter: _ShapePainter(widget.tile.shape),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter(this.shape);

  final ReflowGalleryShape shape;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint()..color = const Color(0xe6ffffff);
    canvas.save();
    canvas.scale(size.width / 30, size.height / 30);
    switch (shape) {
      case ReflowGalleryShape.circle:
        canvas.drawCircle(const Offset(15, 15), 12, paint);
      case ReflowGalleryShape.square:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 4, 22, 22),
            const Radius.circular(4),
          ),
          paint,
        );
      case ReflowGalleryShape.triangle:
        canvas.drawPath(
          Path()
            ..moveTo(15, 3)
            ..lineTo(28, 26)
            ..lineTo(2, 26)
            ..close(),
          paint,
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShapePainter oldDelegate) => shape != oldDelegate.shape;
}
