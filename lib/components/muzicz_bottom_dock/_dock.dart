import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '_dock_motion.dart';

export '_player_launcher.dart';
export '_tab_view.dart';
export '_track_swipe.dart';

class MuziczDockTab {
  const MuziczDockTab(this.icon, this.label);

  final IconData icon;
  final String label;
}

class MuziczDockPalette {
  const MuziczDockPalette({
    required this.brightness,
    required this.primary,
    required this.background,
    required this.surface,
    required this.card,
    required this.foreground,
    required this.muted,
    required this.divider,
    required this.glassTint,
    required this.glassBorder,
  });

  static const dark = MuziczDockPalette(
    brightness: Brightness.dark,
    primary: Color(0xFF9D50FF),
    background: Color(0xFF080808),
    surface: Color(0xFF111111),
    card: Color(0xFF1C1C1E),
    foreground: Colors.white,
    muted: Color(0x80FFFFFF),
    divider: Color(0x18FFFFFF),
    glassTint: Color(0x1AFFFFFF),
    glassBorder: Color(0x26FFFFFF),
  );

  static const light = MuziczDockPalette(
    brightness: Brightness.light,
    primary: Color(0xFF7C3AED),
    background: Color(0xFFF8F7FC),
    surface: Colors.white,
    card: Colors.white,
    foreground: Color(0xFF12101A),
    muted: Color(0xFF706885),
    divider: Color(0x1A12101A),
    glassTint: Color(0x1A7C3AED),
    glassBorder: Color(0x267C3AED),
  );

  final Brightness brightness;
  final Color primary, background, surface, card, foreground, muted, divider;
  final Color glassTint, glassBorder;

  bool get isDark => brightness == Brightness.dark;

  static MuziczDockPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

typedef MuziczDockSurfaceBuilder =
    Widget Function(
      BuildContext context,
      double height,
      MuziczDockPalette palette,
      Widget child,
    );

/// Floating navigation with a dock slot that expands when [miniPlayer] appears.
class MuziczBottomDock extends StatefulWidget {
  const MuziczBottomDock({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onTabSelected,
    this.miniPlayer,
    this.palette,
    this.surfaceBuilder,
  }) : assert(tabs.length > 0),
       assert(currentIndex >= 0 && currentIndex < tabs.length);

  final List<MuziczDockTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final Widget? miniPlayer;
  final MuziczDockPalette? palette;
  final MuziczDockSurfaceBuilder? surfaceBuilder;

  static const double _barHeight = 64;
  static const double playerHeight = 56;
  static const double _dividerHeight = 1;
  static const double _bottomMargin = 12;
  static const double _topMargin = 8;
  static const double _pillWidth = 232;
  static const double _radius = 30;

  static double overlayExtent(BuildContext context, {bool expanded = false}) =>
      MediaQuery.viewPaddingOf(context).bottom +
      _bottomMargin +
      _topMargin +
      _barHeight +
      (expanded ? playerHeight + _dividerHeight : 0);

  @override
  State<MuziczBottomDock> createState() => _MuziczBottomDockState();
}

class _MuziczBottomDockState extends State<MuziczBottomDock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _expansion;
  Widget? _outgoingPlayer;

  @override
  void initState() {
    super.initState();
    _expansion = AnimationController.unbounded(
      vsync: this,
      value: widget.miniPlayer == null ? 0 : 1,
    )..addStatusListener(_onExpansionStatusChanged);
  }

  @override
  void didUpdateWidget(covariant MuziczBottomDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.miniPlayer == null) == (widget.miniPlayer == null)) return;
    final expanding = widget.miniPlayer != null;
    _outgoingPlayer = expanding ? null : oldWidget.miniPlayer;
    _expansion.animateTo(
      expanding ? 1 : 0,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : Duration(milliseconds: expanding ? 320 : 540),
      curve: expanding ? Curves.easeOutCubic : Curves.easeOutBack,
    );
  }

  void _onExpansionStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed && _outgoingPlayer != null) {
      setState(() => _outgoingPlayer = null);
    }
  }

  @override
  void dispose() {
    _expansion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette ?? MuziczDockPalette.of(context);
    final fancy = widget.surfaceBuilder != null;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final expanded = widget.miniPlayer != null;
    final player = widget.miniPlayer ?? _outgoingPlayer;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final nav = Padding(
      padding: const EdgeInsets.all(5),
      child: Row(
        children: [
          for (var i = 0; i < widget.tabs.length; i++)
            Expanded(
              child: _NavigationItem(
                tab: widget.tabs[i],
                active: i == widget.currentIndex,
                fancy: fancy,
                reduced: reduced,
                palette: palette,
                onTap: () => widget.onTabSelected(i),
              ),
            ),
        ],
      ),
    );
    return AnimatedBuilder(
      animation: _expansion,
      builder: (context, _) {
        final value = reduced ? (expanded ? 1.0 : 0.0) : _expansion.value;
        final progress = value.clamp(0.0, 1.0);
        final compression = value.clamp(-.2, 0.0);
        final extraHeight =
            (MuziczBottomDock.playerHeight + MuziczBottomDock._dividerHeight) *
            progress;
        final playerHeight = extraHeight.clamp(
          0.0,
          MuziczBottomDock.playerHeight,
        );
        final dividerHeight = extraHeight - playerHeight;
        final height = MuziczBottomDock._barHeight + extraHeight;
        return SizedBox(
          height: MuziczBottomDock.overlayExtent(context) + extraHeight,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              MuziczBottomDock._topMargin,
              16,
              MuziczBottomDock._bottomMargin + bottomInset,
            ),
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final pillWidth = constraints.maxWidth.clamp(
                    0.0,
                    MuziczBottomDock._pillWidth,
                  );
                  final width =
                      pillWidth + (constraints.maxWidth - pillWidth) * progress;
                  final content = Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (player != null && playerHeight > 0)
                        SizedBox(
                          key: const ValueKey('muzicz-player-slot'),
                          width: double.infinity,
                          height: playerHeight,
                          child: ClipRect(
                            child: OverflowBox(
                              alignment: Alignment.bottomCenter,
                              minHeight: MuziczBottomDock.playerHeight,
                              maxHeight: MuziczBottomDock.playerHeight,
                              child: IgnorePointer(
                                ignoring: !expanded,
                                child: ExcludeSemantics(
                                  excluding: !expanded,
                                  child: Opacity(
                                    opacity: progress,
                                    child: player,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (dividerHeight > 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: SizedBox(
                            height: dividerHeight,
                            width: double.infinity,
                            child: ColoredBox(color: palette.divider),
                          ),
                        ),
                      SizedBox(
                        key: const ValueKey('muzicz-navigation-row'),
                        height: MuziczBottomDock._barHeight,
                        child: Center(
                          child: SizedBox(width: pillWidth, child: nav),
                        ),
                      ),
                    ],
                  );
                  return SizedBox(
                    width: width,
                    height: height,
                    child: Transform.scale(
                      key: const ValueKey('muzicz-dock-collapse'),
                      scaleX: 1 + compression * .65,
                      scaleY: 1 + compression * .9,
                      alignment: Alignment.bottomCenter,
                      child: DockMotion(
                        expanded: expanded,
                        child: _DockSurface(
                          palette: palette,
                          height: height,
                          surfaceBuilder: widget.surfaceBuilder,
                          child: content,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DockSurface extends StatelessWidget {
  const _DockSurface({
    required this.palette,
    required this.height,
    required this.surfaceBuilder,
    required this.child,
  });

  final MuziczDockPalette palette;
  final double height;
  final MuziczDockSurfaceBuilder? surfaceBuilder;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(MuziczBottomDock._radius);
    final fancy = surfaceBuilder != null;
    final dark = palette.isDark;
    final surface = surfaceBuilder?.call(context, height, palette, child);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: dark ? (fancy ? .25 : .18) : (fancy ? .09 : .06),
            ),
            blurRadius: fancy ? 26 : 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: palette.primary.withValues(
              alpha: dark ? (fancy ? .12 : .06) : .04,
            ),
            blurRadius: 22,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child:
          surface ??
          ClipRRect(
            key: const ValueKey('muzicz-normal-dock'),
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                color: palette.card.withValues(alpha: dark ? .62 : .9),
                foregroundDecoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: palette.glassBorder.withValues(
                      alpha: dark ? .48 : .16,
                    ),
                    width: .7,
                  ),
                ),
                child: child,
              ),
            ),
          ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.tab,
    required this.active,
    required this.fancy,
    required this.reduced,
    required this.palette,
    required this.onTap,
  });

  final MuziczDockTab tab;
  final bool active, fancy, reduced;
  final MuziczDockPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = reduced
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return Semantics(
      button: true,
      selected: active,
      label: tab.label,
      child: Tooltip(
        message: tab.label,
        excludeFromSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            customBorder: const StadiumBorder(),
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              height: 52,
              decoration: BoxDecoration(
                color: active
                    ? palette.foreground.withValues(alpha: fancy ? .17 : .13)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Center(
                child: AnimatedScale(
                  scale: active ? 1.08 : 1,
                  duration: duration,
                  curve: Curves.easeOutBack,
                  child: Icon(
                    tab.icon,
                    size: active ? 25 : 23,
                    color: active ? palette.foreground : palette.muted,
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
