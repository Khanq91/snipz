import 'package:flutter/material.dart';

/// Opens a player from the mini-player bounds in the nearest Navigator.
class MuziczDockPlayerLauncher extends StatefulWidget {
  const MuziczDockPlayerLauncher({
    super.key,
    required this.title,
    required this.playerBuilder,
    required this.child,
    this.surfaceColor,
  });

  final String title;
  final WidgetBuilder playerBuilder;
  final Widget child;
  final Color? surfaceColor;

  @override
  State<MuziczDockPlayerLauncher> createState() =>
      _MuziczDockPlayerLauncherState();
}

class _MuziczDockPlayerLauncherState extends State<MuziczDockPlayerLauncher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _previewAnimation;
  OverlayEntry? _preview;
  Rect? _origin;
  double _progress = 0;
  double _distance = 1;
  bool _dragging = false;
  bool _settling = false;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _previewAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  Rect? _findOrigin(OverlayState overlay) {
    final box = context.findRenderObject();
    final target = overlay.context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || target is! RenderBox) return null;
    return MatrixUtils.transformRect(
      box.getTransformTo(target),
      Offset.zero & box.size,
    );
  }

  void _removePreview() {
    _preview?.remove();
    _preview?.dispose();
    _preview = null;
  }

  Future<void> _open({double initial = 0, Rect? origin}) async {
    if (_opening || _settling) return;
    _opening = true;
    final navigator = Navigator.of(context);
    final overlay = navigator.overlay!;
    final route = _DockPlayerRoute(
      origin: origin ?? _findOrigin(overlay),
      initial: initial,
      reduced: MediaQuery.disableAnimationsOf(context),
      title: widget.title,
      surface: widget.surfaceColor,
      playerBuilder: widget.playerBuilder,
    );
    final completed = navigator.push(route);
    WidgetsBinding.instance.addPostFrameCallback((_) => _removePreview());
    await completed;
    _opening = false;
  }

  void _start(DragStartDetails details) {
    if (_settling || _opening) return;
    _dragging = true;
    _progress = 0;
    _previewAnimation.value = 0;
    final overlay = Navigator.of(context).overlay!;
    final origin = _origin = _findOrigin(overlay);
    final overlayBox = overlay.context.findRenderObject() as RenderBox;
    _distance = (origin?.top ?? overlayBox.size.height).clamp(
      1,
      double.infinity,
    );
    if (MediaQuery.disableAnimationsOf(context)) return;
    final title = widget.title;
    final surface = widget.surfaceColor;
    final playerBuilder = widget.playerBuilder;
    _preview = OverlayEntry(
      builder: (context) => Positioned.fill(
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: _PlayerExpansion(
              origin: origin,
              title: title,
              surface: surface,
              animation: _previewAnimation,
              child: Builder(builder: playerBuilder),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_preview!);
  }

  void _update(DragUpdateDetails details) {
    if (!_dragging) return;
    _progress = (_progress - details.delta.dy / _distance).clamp(0.0, 1.0);
    _previewAnimation.value = _inverseEaseOut(_progress);
  }

  Future<void> _end(double velocity) async {
    if (!_dragging) return;
    _dragging = false;
    if (velocity < -450 || (_progress > .22 && velocity < 450)) {
      await _open(initial: _previewAnimation.value, origin: _origin);
    } else if (_preview != null) {
      _settling = true;
      try {
        await _previewAnimation.reverse().orCancel;
      } on TickerCanceled {
        return;
      }
      if (!mounted) return;
      _removePreview();
      _settling = false;
    }
  }

  @override
  void dispose() {
    _removePreview();
    _previewAnimation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: _open,
    onVerticalDragStart: _start,
    onVerticalDragUpdate: _update,
    onVerticalDragEnd: (details) => _end(details.primaryVelocity ?? 0),
    onVerticalDragCancel: () => _end(1000),
    child: widget.child,
  );
}

double _inverseEaseOut(double value) {
  var low = 0.0;
  var high = 1.0;
  for (var i = 0; i < 18; i++) {
    final mid = (low + high) / 2;
    if (Curves.easeOutCubic.transform(mid) < value) {
      low = mid;
    } else {
      high = mid;
    }
  }
  return (low + high) / 2;
}

class _DockPlayerRoute extends PageRouteBuilder<void> {
  _DockPlayerRoute({
    required this.origin,
    required this.initial,
    required this.reduced,
    required this.title,
    required this.surface,
    required WidgetBuilder playerBuilder,
  }) : super(
         barrierColor: Colors.transparent,
         transitionDuration: reduced
             ? Duration.zero
             : const Duration(milliseconds: 460),
         reverseTransitionDuration: reduced
             ? Duration.zero
             : const Duration(milliseconds: 360),
         pageBuilder: (context, _, _) => playerBuilder(context),
       );

  final Rect? origin;
  final double initial;
  final bool reduced;
  final String title;
  final Color? surface;
  bool _dragging = false;
  double _dragProgress = 1;

  @override
  AnimationController createAnimationController() =>
      super.createAnimationController()..value = reduced ? 0 : initial;

  void _start() {
    if (!isCurrent) return;
    _dragging = true;
    _dragProgress = Curves.easeOutCubic.transform(controller!.value);
    if (!reduced) controller!.stop();
  }

  void _update(double delta, double height) {
    if (!_dragging) return;
    _dragProgress = (_dragProgress - delta / height).clamp(0.0, 1.0);
    if (!reduced) controller!.value = _inverseEaseOut(_dragProgress);
  }

  void _end(double velocity) {
    if (!_dragging) return;
    _dragging = false;
    if (velocity > 600 || (_dragProgress < .72 && velocity >= -600)) {
      navigator?.pop();
    } else if (!reduced) {
      controller!.forward();
    }
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => LayoutBuilder(
    builder: (context, constraints) => _PlayerExpansion(
      origin: origin,
      title: title,
      surface: surface,
      animation: animation,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (_) => _start(),
        onVerticalDragUpdate: (details) => _update(
          details.delta.dy,
          constraints.maxHeight.clamp(1, double.infinity),
        ),
        onVerticalDragEnd: (details) => _end(details.primaryVelocity ?? 0),
        onVerticalDragCancel: () => _end(-1000),
        child: child,
      ),
    ),
  );
}

class _PlayerExpansion extends StatelessWidget {
  const _PlayerExpansion({
    required this.origin,
    required this.title,
    required this.surface,
    required this.animation,
    required this.child,
  });

  final Rect? origin;
  final String title;
  final Color? surface;
  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final collapsed =
            origin ?? Rect.fromLTWH(16, size.height - 145, size.width - 32, 56);
        return AnimatedBuilder(
          animation: animation,
          child: RepaintBoundary(child: child),
          builder: (context, content) {
            final progress = reduced
                ? 1.0
                : Curves.easeOutCubic.transform(animation.value);
            final rect = Rect.lerp(collapsed, Offset.zero & size, progress)!;
            return Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: .18 * progress),
                    ),
                  ),
                ),
                Positioned.fromRect(
                  rect: rect,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28 * (1 - progress)),
                    child: Material(
                      color:
                          surface ?? Theme.of(context).scaffoldBackgroundColor,
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        minWidth: size.width,
                        maxWidth: size.width,
                        minHeight: size.height,
                        maxHeight: size.height,
                        child: SizedBox.fromSize(
                          size: size,
                          child: Opacity(
                            opacity: ((progress - .12) / .88).clamp(0, 1),
                            child: TickerMode(
                              enabled: animation.isCompleted,
                              child: content!,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (progress < .5)
                  Positioned.fromRect(
                    rect: rect.deflate(8),
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: 1 - progress * 2,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
