// Lucian UX/UI Prompt #061 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#061
/// Thumbnail-to-lightbox zoom. Copy this file into another Flutter project.
/// Origin: adapted from Lucian Labs. Deps: Flutter only. Flutter: 3.44.5.
library;

import 'dart:math' as math;
import 'dart:ui' show FontFeature, SemanticsRole, lerpDouble;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _ease = Cubic(.25, .1, .25, 1);
const _move = Cubic(.2, .8, .2, 1);
const _spring = Cubic(.34, 1.45, .64, 1);
const _returnSpring = Cubic(.34, 1.4, .64, 1);
const _morphDuration = Duration(milliseconds: 520);
const _slideDuration = Duration(milliseconds: 420);

@immutable
class LightboxZoomPhoto {
  const LightboxZoomPhoto({
    required this.title,
    required this.subtitle,
    required this.artwork,
  });

  final String title;
  final String subtitle;

  /// Builds a fresh view of the artwork for the thumbnail or the viewer.
  final WidgetBuilder artwork;
}

class ThumbnailToLightboxZoom extends StatefulWidget {
  const ThumbnailToLightboxZoom({
    super.key,
    required this.title,
    required this.photos,
    this.initialIndex,
    this.initialZoom = 1,
    this.onPhotoChanged,
    this.animate = true,
  }) : assert(initialIndex == null || initialIndex >= 0),
       assert(initialZoom >= 1 && initialZoom <= 3);

  final String title;
  final List<LightboxZoomPhoto> photos;
  final int? initialIndex;
  final double initialZoom;
  final ValueChanged<int?>? onPhotoChanged;
  final bool animate;

  @override
  State<ThumbnailToLightboxZoom> createState() =>
      _ThumbnailToLightboxZoomState();
}

enum _DragMode { waiting, pan, horizontal, vertical }

class _ThumbnailToLightboxZoomState extends State<ThumbnailToLightboxZoom>
    with TickerProviderStateMixin {
  late final _morph = AnimationController(vsync: this, value: _ready ? 1 : 0)
    ..addStatusListener(_morphChanged);
  late final _slide = AnimationController(
    vsync: this,
    duration: _slideDuration,
    value: 1,
  );
  final _thumbnailFocus = <FocusNode>[];
  final _dialogFocus = FocusScopeNode(debugLabel: 'Photo viewer');
  final _closeFocus = FocusNode(debugLabel: 'Close photo viewer');
  int? _index;
  int? _morphIndex;
  bool _ready = false;
  bool _closing = false;
  double _closingProgress = 1;
  bool _centerInitialZoom = false;
  double _zoom = 1;
  Offset _pan = Offset.zero;
  double _slideDirection = 0;
  double _sideDrag = 0;
  double _downDrag = 0;
  bool _settleDown = false;
  bool _easeImage = true;
  Offset _tapAnchor = Offset.zero;
  int? _pointer;
  Offset _pointerOrigin = Offset.zero;
  Offset _panOrigin = Offset.zero;
  _DragMode _dragMode = _DragMode.waiting;

  bool get _animate =>
      widget.animate && !MediaQuery.disableAnimationsOf(context);
  bool get _canInteract => _index != null && !_closing;
  double get _dragScale => math.max(.1, 1 - _downDrag / 1600);

  @override
  void initState() {
    super.initState();
    _syncFocusNodes();
    final index = widget.initialIndex;
    if (index != null && index < widget.photos.length) {
      _index = index;
      _ready = true;
      _zoom = widget.initialZoom;
      _centerInitialZoom = _zoom > 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _finishIfReduced();
  }

  @override
  void didUpdateWidget(ThumbnailToLightboxZoom oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncFocusNodes();
    if (_index case final index? when index >= widget.photos.length) {
      _index = null;
      _morphIndex = null;
      _ready = false;
      _closing = false;
      _morph.value = 0;
      _slide.value = 1;
      _resetImage();
    }
    _finishIfReduced();
  }

  void _syncFocusNodes() {
    while (_thumbnailFocus.length < widget.photos.length) {
      _thumbnailFocus.add(FocusNode());
    }
    while (_thumbnailFocus.length > widget.photos.length) {
      _thumbnailFocus.removeLast().dispose();
    }
  }

  void _finishIfReduced() {
    if (_animate) return;
    if (_morph.isAnimating) _morph.value = _closing ? 0 : 1;
    if (_slide.isAnimating) _slide.value = 1;
  }

  @override
  void dispose() {
    _morph.dispose();
    _slide.dispose();
    _dialogFocus.dispose();
    _closeFocus.dispose();
    for (final node in _thumbnailFocus) {
      node.dispose();
    }
    super.dispose();
  }

  void _resetImage({bool ease = false}) {
    _centerInitialZoom = false;
    _zoom = 1;
    _pan = Offset.zero;
    _sideDrag = 0;
    _downDrag = 0;
    _settleDown = false;
    _easeImage = ease;
    _pointer = null;
  }

  void _open(int index) {
    if (_index != null) return;
    // Initialize the controller while the current state is still closed.
    _morph.value = 0;
    setState(() {
      _index = index;
      _morphIndex = index;
      _resetImage();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _canInteract && !_ready) _dialogFocus.requestScopeFocus();
    });
    if (_animate) {
      _morph.animateTo(1, duration: _morphDuration, curve: _move);
    } else {
      _morph.value = 1;
    }
    widget.onPhotoChanged?.call(index);
  }

  void _morphChanged(AnimationStatus status) {
    if (_index == null) return;
    if (status == AnimationStatus.completed && !_ready && !_closing) {
      setState(() => _ready = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _ready && !_closing) _closeFocus.requestFocus();
      });
    }
    if (status == AnimationStatus.dismissed && _closing) _closed();
  }

  void _close() {
    if (!_canInteract) return;
    setState(() {
      _closing = true;
      _ready = false;
      _closingProgress = _morph.value;
      _resetImage(ease: true);
    });
    _slide.value = 1;
    if (_animate && _morph.value > 0) {
      _morph.animateBack(0, duration: _morphDuration, curve: _move);
    } else {
      _morph.value = 0;
      if (_closing) _closed();
    }
    widget.onPhotoChanged?.call(null);
  }

  void _closed() {
    final last = _index!;
    setState(() {
      _index = null;
      _morphIndex = null;
      _closing = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _index == null && last < _thumbnailFocus.length) {
        _thumbnailFocus[last].requestFocus();
      }
    });
  }

  void _go(int delta) {
    if (!_canInteract || widget.photos.length < 2) return;
    final next = (_index! + delta) % widget.photos.length;
    setState(() {
      _index = next;
      _resetImage();
      _slideDirection = delta.toDouble();
    });
    if (_animate) _slide.forward(from: 0);
    widget.onPhotoChanged?.call(next);
  }

  KeyEventResult _keys(FocusNode node, KeyEvent event) {
    if (!_canInteract || event is KeyUpEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _close();
    } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _go(1);
    } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _go(-1);
    } else if (event.logicalKey == LogicalKeyboardKey.tab) {
      if (_ready) _closeFocus.requestFocus();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Offset _boundedPan(Offset pan, double zoom, Size size) => Offset(
    pan.dx.clamp(-size.width * (zoom - 1), 0.0),
    pan.dy.clamp(-size.height * (zoom - 1), 0.0),
  );

  Offset _panFor(Size size) => _centerInitialZoom
      ? Offset(size.width * (1 - _zoom) / 2, size.height * (1 - _zoom) / 2)
      : _boundedPan(_pan, _zoom, size);

  void _setZoom(double zoom, Offset anchor, Size size, {required bool ease}) {
    if (!_ready) return;
    if (zoom == _zoom) return;
    final current = _panFor(size);
    setState(() {
      _easeImage = ease;
      _centerInitialZoom = false;
      _pan = zoom == 1
          ? Offset.zero
          : _boundedPan(
              anchor - (anchor - current) * (zoom / _zoom),
              zoom,
              size,
            );
      _zoom = zoom;
      _sideDrag = 0;
    });
  }

  void _wheel(PointerSignalEvent event, Size size) {
    if (!_ready || event is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final scale = event.scrollDelta.dy < 0 ? 1.12 : .89;
      _setZoom(
        (_zoom * scale).clamp(1.0, 3.0),
        event.localPosition,
        size,
        ease: false,
      );
    });
  }

  void _startDrag(PointerDownEvent event, Size size) {
    if (!_ready || _pointer != null || event.buttons != kPrimaryButton) return;
    _pointer = event.pointer;
    _pointerOrigin = event.localPosition;
    _panOrigin = _panFor(size);
    _dragMode = _DragMode.waiting;
  }

  void _drag(PointerMoveEvent event, Size size) {
    if (_pointer != event.pointer) return;
    final delta = event.localPosition - _pointerOrigin;
    if (_dragMode == _DragMode.waiting) {
      if (delta.distance <= 6) return;
      _dragMode = _zoom > 1
          ? _DragMode.pan
          : delta.dy.abs() > delta.dx.abs()
          ? _DragMode.vertical
          : _DragMode.horizontal;
    }
    setState(() {
      switch (_dragMode) {
        case _DragMode.waiting:
          break;
        case _DragMode.pan:
          _easeImage = false;
          _centerInitialZoom = false;
          _pan = _boundedPan(_panOrigin + delta, _zoom, size);
        case _DragMode.horizontal:
          _easeImage = false;
          _sideDrag = delta.dx * .5;
        case _DragMode.vertical:
          _settleDown = false;
          _downDrag = math.max(0, delta.dy / _dragScale);
      }
    });
  }

  void _endDrag(PointerEvent event, {required bool cancelled}) {
    if (_pointer != event.pointer) return;
    _pointer = null;
    final delta = event.localPosition - _pointerOrigin;
    switch (_dragMode) {
      case _DragMode.vertical:
        if (!cancelled && delta.dy / _dragScale > 110) {
          _close();
        } else {
          setState(() {
            _settleDown = true;
            _downDrag = 0;
          });
        }
      case _DragMode.horizontal:
        if (!cancelled && delta.dx.abs() > 70 && widget.photos.length > 1) {
          _go(delta.dx < 0 ? 1 : -1);
        } else {
          setState(() {
            _easeImage = true;
            _sideDrag = 0;
          });
        }
      case _DragMode.waiting:
      case _DragMode.pan:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final animate = _animate;
    final browsing = _index != null;
    final surface = dark ? const Color(0xff13141c) : Colors.white;
    final ink = dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
    final faint = dark ? const Color(0x6bf4f0e8) : const Color(0xff8e8a97);
    final accent = dark ? const Color(0xffb7a4ff) : const Color(0xff6a57f2);
    const radius = BorderRadius.all(Radius.circular(30));
    return SizedBox(
      width: 340,
      height: 480,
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
            child: LayoutBuilder(
              builder: (context, box) {
                final size = box.biggest;
                final tiles = _tileRects(size, widget.photos.length);
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ExcludeSemantics(
                      excluding: browsing,
                      child: ExcludeFocus(
                        excluding: browsing,
                        child: IgnorePointer(
                          ignoring: browsing,
                          child: _gallery(
                            tiles,
                            ink,
                            faint,
                            accent,
                            dark,
                            animate,
                          ),
                        ),
                      ),
                    ),
                    IgnorePointer(
                      ignoring: !browsing || _closing,
                      child: AnimatedOpacity(
                        duration: Duration(milliseconds: animate ? 450 : 0),
                        curve: _ease,
                        opacity: browsing && !_closing
                            ? math.max(.2, 1 - _downDrag / 300)
                            : 0,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          excludeFromSemantics: true,
                          onTap: _close,
                          child: const ColoredBox(color: Color(0xff07070c)),
                        ),
                      ),
                    ),
                    if (_index case final index?)
                      AnimatedBuilder(
                        animation: _morph,
                        builder: (context, child) {
                          final origin = _morphIndex ?? index;
                          final from =
                              tiles[origin < tiles.length ? origin : index];
                          final full = Offset.zero & size;
                          final rect = _closing
                              ? Rect.lerp(
                                  tiles[index],
                                  Rect.lerp(from, full, _closingProgress),
                                  _morph.value / _closingProgress,
                                )!
                              : Rect.lerp(from, full, _morph.value)!;
                          return Positioned.fromRect(
                            rect: rect,
                            child: AnimatedContainer(
                              duration: Duration(
                                milliseconds: animate && _settleDown ? 400 : 0,
                              ),
                              curve: _returnSpring,
                              transformAlignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..translateByDouble(0, _downDrag, 0, 1)
                                ..scaleByDouble(_dragScale, _dragScale, 1, 1),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  lerpDouble(18, 30, _morph.value)!,
                                ),
                                child: child,
                              ),
                            ),
                          );
                        },
                        child: _viewer(widget.photos[index], index, animate),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _gallery(
    List<Rect> tiles,
    Color ink,
    Color faint,
    Color accent,
    bool dark,
    bool animate,
  ) {
    final count = widget.photos.length;
    return Stack(
      children: [
        Positioned(
          top: 20,
          left: 20,
          right: 20,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _type(19, 800, ink, 26, spacing: -.76),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$count ${count == 1 ? 'photo' : 'photos'}',
                style: _type(12.5, 700, faint, 17),
              ),
            ],
          ),
        ),
        for (final (index, photo) in widget.photos.indexed)
          Positioned.fromRect(
            rect: tiles[index],
            child: AnimatedOpacity(
              duration: Duration(milliseconds: animate ? 200 : 0),
              curve: _ease,
              opacity: _index == index ? 0 : 1,
              child: _LightboxButton(
                focusNode: _thumbnailFocus[index],
                label: 'Open ${photo.title}',
                radius: 18,
                focusColor: accent,
                animate: animate,
                hoverScale: .97,
                onPressed: () => _open(index),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: ColoredBox(
                    color: dark
                        ? const Color(0xff1a1b25)
                        : const Color(0xfff5f3ef),
                    child: SizedBox.expand(
                      child: Builder(builder: photo.artwork),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _viewer(LightboxZoomPhoto photo, int index, bool animate) {
    final image = Builder(key: ValueKey(index), builder: photo.artwork);
    return FocusScope(
      node: _dialogFocus,
      onKeyEvent: _keys,
      child: Semantics(
        container: true,
        role: SemanticsRole.dialog,
        label: 'Photo viewer',
        child: Stack(
          fit: StackFit.expand,
          children: [
            LayoutBuilder(
              builder: (context, box) {
                final pan = _panFor(box.biggest);
                return Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (event) => _startDrag(event, box.biggest),
                  onPointerMove: (event) => _drag(event, box.biggest),
                  onPointerUp: (event) => _endDrag(event, cancelled: false),
                  onPointerCancel: (event) => _endDrag(event, cancelled: true),
                  onPointerSignal: (event) => _wheel(event, box.biggest),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onDoubleTapDown: (details) =>
                        _tapAnchor = details.localPosition,
                    onDoubleTap: () => _setZoom(
                      _zoom > 1 ? 1 : 2,
                      _tapAnchor,
                      box.biggest,
                      ease: true,
                    ),
                    child: ExcludeSemantics(
                      child: AnimatedBuilder(
                        animation: _slide,
                        builder: (context, child) {
                          final progress = _move.transform(_slide.value);
                          return Transform.translate(
                            offset: Offset(
                              _slideDirection * 40 * (1 - progress),
                              0,
                            ),
                            child: Opacity(
                              opacity: .2 + .8 * progress,
                              child: child,
                            ),
                          );
                        },
                        child: AnimatedContainer(
                          duration: Duration(
                            milliseconds: animate && _easeImage ? 450 : 0,
                          ),
                          curve: _move,
                          transformAlignment: Alignment.topLeft,
                          transform: Matrix4.identity()
                            ..translateByDouble(
                              pan.dx + _sideDrag,
                              pan.dy,
                              0,
                              1,
                            )
                            ..scaleByDouble(_zoom, _zoom, 1, 1),
                          child: image,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            ExcludeSemantics(
              excluding: !_ready,
              child: ExcludeFocus(
                excluding: !_ready,
                child: IgnorePointer(
                  ignoring: !_ready,
                  child: AnimatedOpacity(
                    opacity: _ready ? 1 : 0,
                    duration: Duration(milliseconds: animate ? 300 : 0),
                    curve: _ease,
                    child: Stack(
                      children: [
                        Positioned(
                          top: 14,
                          right: 14,
                          width: 42,
                          height: 42,
                          child: _LightboxButton(
                            focusNode: _closeFocus,
                            label: 'Close',
                            radius: 21,
                            focusColor: Colors.white,
                            animate: animate,
                            pressScale: .88,
                            onPressed: _close,
                            child: const DecoratedBox(
                              decoration: BoxDecoration(
                                color: Color(0x66000000),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: CustomPaint(
                                  size: Size.square(18),
                                  painter: _CloseIcon(),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 16,
                          left: 62,
                          right: 62,
                          child: IgnorePointer(
                            child: Center(
                              child: ExcludeSemantics(
                                excluding: _zoom <= 1,
                                child: AnimatedOpacity(
                                  opacity: _zoom > 1 ? 1 : 0,
                                  duration: Duration(
                                    milliseconds: animate ? 300 : 0,
                                  ),
                                  curve: _ease,
                                  child: const _ZoomBadge(),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 18,
                          right: 18,
                          bottom: 18,
                          child: IgnorePointer(child: _caption(photo, index)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _caption(LightboxZoomPhoto photo, int index) {
    const shadow = [
      Shadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 1)),
    ];
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  photo.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _type(
                    12.5,
                    650,
                    const Color(0xd9ffffff),
                    21,
                  ).copyWith(shadows: shadow),
                ),
                Text(
                  photo.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _type(
                    19,
                    800,
                    Colors.white,
                    26,
                    spacing: -.665,
                  ).copyWith(shadows: shadow),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x59000000),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              child: Text(
                '${index + 1} / ${widget.photos.length}',
                style: _type(12.5, 800, Colors.white, 17).copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                  shadows: shadow,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

List<Rect> _tileRects(Size size, int count) {
  final columns = math.max(0.0, (size.width - 36) / 2);
  final rows = count <= 3
      ? 2
      : count <= 5
      ? 4
      : 4 + ((count - 4) ~/ 2);
  final scale = ((size.height - 75) / (rows * 100 - 8)).clamp(0.0, 1.0);
  return List.generate(count, (index) {
    final (column, row, span) = switch (index) {
      0 => (0, 0, 2),
      1 => (1, 0, 1),
      2 => (1, 1, 1),
      3 => (0, 2, 2),
      4 => (1, 2, 2),
      _ => ((index - 5) % 2, 4 + ((index - 5) ~/ 2), 1),
    };
    return Rect.fromLTWH(
      14 + column * (columns + 8),
      58 + row * 100 * scale,
      columns,
      (span * 100 - 8) * scale,
    );
  });
}

class _LightboxButton extends StatefulWidget {
  const _LightboxButton({
    required this.focusNode,
    required this.label,
    required this.radius,
    required this.focusColor,
    required this.animate,
    required this.onPressed,
    required this.child,
    this.hoverScale = 1,
    this.pressScale = 1,
  });

  final FocusNode focusNode;
  final String label;
  final double radius;
  final Color focusColor;
  final bool animate;
  final VoidCallback onPressed;
  final Widget child;
  final double hoverScale;
  final double pressScale;

  @override
  State<_LightboxButton> createState() => _LightboxButtonState();
}

class _LightboxButtonState extends State<_LightboxButton> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    focusNode: widget.focusNode,
    mouseCursor: SystemMouseCursors.click,
    onShowHoverHighlight: widget.hoverScale == 1
        ? null
        : (value) => setState(() => _hovered = value),
    onShowFocusHighlight: (value) => setState(() => _focused = value),
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(
        onInvoke: (_) => widget.onPressed(),
      ),
    },
    child: Semantics(
      button: true,
      label: widget.label,
      onTap: widget.onPressed,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.onPressed,
        onTapDown: widget.pressScale == 1
            ? null
            : (_) => setState(() => _pressed = true),
        onTapUp: widget.pressScale == 1
            ? null
            : (_) => setState(() => _pressed = false),
        onTapCancel: widget.pressScale == 1
            ? null
            : () => setState(() => _pressed = false),
        child: AnimatedScale(
          duration: Duration(
            milliseconds: widget.animate
                ? (widget.pressScale != 1 ? 300 : 350)
                : 0,
          ),
          curve: _spring,
          scale: _pressed
              ? widget.pressScale
              : _hovered
              ? widget.hoverScale
              : 1,
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              widget.child,
              if (_focused)
                Positioned(
                  left: -4,
                  right: -4,
                  top: -4,
                  bottom: -4,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(width: 2, color: widget.focusColor),
                        borderRadius: BorderRadius.circular(widget.radius + 4),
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
}

class _ZoomBadge extends StatelessWidget {
  const _ZoomBadge();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0x66000000),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: SizedBox(
        height: 28,
        child: Center(
          widthFactor: 1,
          child: Text('2× zoom', style: _type(12, 800, Colors.white, 16)),
        ),
      ),
    ),
  );
}

class _CloseIcon extends CustomPainter {
  const _CloseIcon();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.8;
    canvas.drawLine(const Offset(4.5, 4.5), const Offset(13.5, 13.5), paint);
    canvas.drawLine(const Offset(13.5, 4.5), const Offset(4.5, 13.5), paint);
  }

  @override
  bool shouldRepaint(_CloseIcon oldDelegate) => false;
}

TextStyle _type(
  double size,
  int weight,
  Color color,
  double line, {
  double? spacing,
}) => TextStyle(
  fontSize: size,
  fontWeight: FontWeight(weight),
  color: color,
  height: line / size,
  letterSpacing: spacing ?? -.01 * size,
);
