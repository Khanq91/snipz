import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/material.dart';

enum MuziczTabTransition {
  /// The current Muzicz main branch switches page contents immediately.
  instant,

  /// The directional transition from Muzicz commit 2137976.
  directional,
}

/// Retains tab state in both modes. The depth tab is usually Settings.
class MuziczDockTabView extends StatefulWidget {
  const MuziczDockTabView({
    super.key,
    required this.index,
    required this.children,
    this.transition = MuziczTabTransition.instant,
    this.depthTabIndex,
  }) : assert(index >= 0 && index < children.length),
       assert(
         depthTabIndex == null ||
             (depthTabIndex >= 0 && depthTabIndex < children.length),
       );

  final int index;
  final List<Widget> children;
  final MuziczTabTransition transition;
  final int? depthTabIndex;

  @override
  State<MuziczDockTabView> createState() => _MuziczDockTabViewState();
}

class _PagePose {
  const _PagePose(
    this.x,
    this.opacity,
    this.scale,
    this.radius,
    this.blur,
    this.dim,
  );

  static const resting = _PagePose(0, 1, 1, 0, 0, 0);
  final double x, opacity, scale, radius, blur, dim;

  _PagePose toward(_PagePose other, double t) => _PagePose(
    lerpDouble(x, other.x, t)!,
    lerpDouble(opacity, other.opacity, t)!,
    lerpDouble(scale, other.scale, t)!,
    lerpDouble(radius, other.radius, t)!,
    lerpDouble(blur, other.blur, t)!,
    lerpDouble(dim, other.dim, t)!,
  );
}

class _MuziczDockTabViewState extends State<MuziczDockTabView>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    value: 1,
  );
  final Map<int, _PagePose> _starts = {};
  final Map<int, _PagePose> _ends = {};
  bool _openingDepthTab = false;

  _PagePose _pose(int index, int activeIndex) {
    final start = _starts[index] ?? _PagePose.resting;
    final end = _ends[index] ?? _PagePose.resting;
    final incoming = index == activeIndex;
    final time =
        (_controller.value * (incoming && _openingDepthTab ? 450 / 350 : 1))
            .clamp(0.0, 1.0);
    final curve = incoming
        ? const Cubic(.2, 0, 0, 1)
        : const Cubic(.3, 0, .8, .15);
    return start.toward(end, curve.transform(time));
  }

  @override
  void didUpdateWidget(covariant MuziczDockTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.transition == MuziczTabTransition.instant ||
        MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    if (oldWidget.index == widget.index) return;

    // Sample before replacing targets so fast taps continue from current poses.
    final poses = _controller.isAnimating
        ? {for (final i in _starts.keys) i: _pose(i, oldWidget.index)}
        : {oldWidget.index: _PagePose.resting};
    final direction = widget.index > oldWidget.index ? 1.0 : -1.0;
    _openingDepthTab = widget.index == widget.depthTabIndex;
    final leavingDepthTab = oldWidget.index == widget.depthTabIndex;
    final depth = _openingDepthTab || leavingDepthTab;
    _starts
      ..clear()
      ..addAll(poses);
    _starts.putIfAbsent(
      widget.index,
      () => _PagePose(
        direction * (_openingDepthTab ? 1 / 3 : .25),
        0,
        leavingDepthTab ? .95 : 1,
        depth ? 32 : 0,
        0,
        0,
      ),
    );
    _ends.clear();
    for (final i in _starts.keys) {
      _ends[i] = i == widget.index
          ? _PagePose.resting
          : _PagePose(
              -direction * (leavingDepthTab ? 1 : .25),
              0,
              leavingDepthTab ? .85 : 1,
              depth ? 32 : 0,
              _openingDepthTab ? 12 : 0,
              _openingDepthTab ? .4 : 0,
            );
    }
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final moving =
            _controller.isAnimating && !MediaQuery.disableAnimationsOf(context);
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              for (var i = 0; i < widget.children.length; i++)
                if (i != widget.index) _page(i, constraints.maxWidth, moving),
              _page(widget.index, constraints.maxWidth, moving),
            ],
          ),
        );
      },
    ),
  );

  Widget _page(int index, double width, bool moving) {
    final active = index == widget.index;
    final visible = active || (moving && _starts.containsKey(index));
    final pose = moving ? _pose(index, widget.index) : _PagePose.resting;
    return Offstage(
      key: ValueKey(index),
      offstage: !visible,
      child: TickerMode(
        enabled: visible,
        child: IgnorePointer(
          ignoring: !active,
          child: ExcludeSemantics(
            excluding: !active,
            child: Transform.translate(
              offset: Offset(pose.x * width, 0),
              child: Transform.scale(
                scale: pose.scale,
                child: Opacity(
                  opacity: pose.opacity,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(pose.radius),
                    child: ImageFiltered(
                      enabled: pose.blur > 0,
                      imageFilter: ImageFilter.blur(
                        sigmaX: pose.blur,
                        sigmaY: pose.blur,
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          RepaintBoundary(child: widget.children[index]),
                          if (pose.dim > 0)
                            ColoredBox(
                              color: Colors.black.withValues(alpha: pose.dim),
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
    );
  }
}
