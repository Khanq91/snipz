import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:snipz/core/component_demo.dart';

import 'muzicz_bottom_dock.dart';

final ComponentDemo muziczBottomDockDemo = ComponentDemo(
  id: 'muzicz_bottom_dock',
  builder: (_) => const _DockDemo(),
  thumbnailBuilder: (_) => const _DockThumbnail(),
);

const _tabs = [
  MuziczDockTab(Icons.library_music_rounded, 'Library'),
  MuziczDockTab(Icons.home_rounded, 'Home'),
  MuziczDockTab(Icons.settings_rounded, 'Settings'),
];

const _tracks = [
  _Track(
    'Afterglow',
    'Violet Atlas',
    Color(0xFF663DE0),
    Color(0xFFE99BD1),
    194,
  ),
  _Track('Low Tide', 'Harbor Lines', Color(0xFF125E70), Color(0xFF79DACC), 168),
  _Track(
    'Northbound',
    'Glass Pines',
    Color(0xFF2A405C),
    Color(0xFF9AB7E1),
    213,
  ),
  _Track('Blue Hour', 'Soft Static', Color(0xFF3045A7), Color(0xFFC092F2), 185),
  _Track('First Light', 'Paper Sun', Color(0xFF963E4D), Color(0xFFF2B57D), 201),
];

class _Track {
  const _Track(this.title, this.artist, this.start, this.end, this.seconds);

  final String title, artist;
  final Color start, end;
  final int seconds;
}

typedef _Playback = ({int? track, bool playing});

class _DockDemo extends StatefulWidget {
  const _DockDemo();

  @override
  State<_DockDemo> createState() => _DockDemoState();
}

class _DockDemoState extends State<_DockDemo> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final palette = MuziczDockPalette.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Theme(
          data: Theme.of(
            context,
          ).copyWith(scaffoldBackgroundColor: palette.background),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: EdgeInsets.zero,
              viewPadding: EdgeInsets.zero,
              viewInsets: EdgeInsets.zero,
            ),
            child: ClipRect(
              child: NavigatorPopHandler<void>(
                onPopWithResult: (_) => _navigator.currentState!.pop(),
                child: Navigator(
                  key: _navigator,
                  onGenerateRoute: (_) => MaterialPageRoute<void>(
                    builder: (_) => const _DockDemoPage(),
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

enum _Surface {
  normal('Normal'),
  liquidGlass('Liquid Glass');

  const _Surface(this.label);
  final String label;
}

class _DockDemoPage extends StatefulWidget {
  const _DockDemoPage();

  @override
  State<_DockDemoPage> createState() => _DockDemoPageState();
}

class _DockDemoPageState extends State<_DockDemoPage>
    with SingleTickerProviderStateMixin {
  final _playback = ValueNotifier<_Playback>((track: null, playing: false));
  late final AnimationController _position;
  var _tab = 1;
  var _transition = MuziczTabTransition.directional;
  var _surface = _Surface.normal;

  @override
  void initState() {
    super.initState();
    _position = AnimationController(
      vsync: this,
      animationBehavior: AnimationBehavior.preserve,
    )..addStatusListener(_onPlaybackStatus);
  }

  void _onPlaybackStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _playback.value.playing) {
      _skip(1);
    }
  }

  void _select(int index) {
    _position.stop();
    _position.duration = Duration(seconds: _tracks[index].seconds);
    _playback.value = (track: index, playing: true);
    _position.forward(from: 0);
  }

  void _skip(int delta) {
    final index = _playback.value.track;
    if (index != null) _select((index + delta) % _tracks.length);
  }

  void _togglePlayback() {
    final playback = _playback.value;
    if (playback.track == null) return;
    _playback.value = (track: playback.track, playing: !playback.playing);
    if (playback.playing) {
      _position.stop();
    } else {
      _position.forward();
    }
    HapticFeedback.selectionClick();
  }

  void _closePlayer() {
    HapticFeedback.lightImpact();
    _position.stop();
    _playback.value = (track: null, playing: false);
  }

  @override
  void dispose() {
    _position.dispose();
    _playback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = MuziczDockPalette.of(context);
    return ValueListenableBuilder<_Playback>(
      valueListenable: _playback,
      builder: (context, playback, _) {
        final index = playback.track;
        final track = index == null ? null : _tracks[index];
        final bottom =
            MuziczBottomDock.overlayExtent(context, expanded: track != null) +
            12;
        return Scaffold(
          backgroundColor: palette.background,
          extendBody: true,
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: DropdownButton<MuziczTabTransition>(
                        key: const ValueKey('muzicz-version-dropdown'),
                        value: _transition,
                        isExpanded: true,
                        menuWidth: 248,
                        selectedItemBuilder: (_) => const [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text('2137976'),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Muzicz main'),
                          ),
                        ],
                        items: const [
                          DropdownMenuItem(
                            value: MuziczTabTransition.directional,
                            child: Text('Current dock + 2137976'),
                          ),
                          DropdownMenuItem(
                            value: MuziczTabTransition.instant,
                            child: Text('Muzicz main'),
                          ),
                        ],
                        onChanged: (transition) =>
                            setState(() => _transition = transition!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 5,
                      child: DropdownButton<_Surface>(
                        key: const ValueKey('muzicz-surface-dropdown'),
                        value: _surface,
                        isExpanded: true,
                        menuWidth: 152,
                        items: [
                          for (final surface in _Surface.values)
                            DropdownMenuItem(
                              value: surface,
                              child: Text(surface.label),
                            ),
                        ],
                        onChanged: (surface) =>
                            setState(() => _surface = surface!),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: MuziczDockTabView(
                  index: _tab,
                  depthTabIndex: 2,
                  transition: _transition,
                  children: [
                    _trackList('Library', bottom, index),
                    _trackList('Sample tracks', bottom, index),
                    ListView(
                      key: const PageStorageKey('muzicz-settings'),
                      padding: EdgeInsets.fromLTRB(12, 8, 12, bottom),
                      children: [
                        const _TabTitle('Settings'),
                        ListTile(
                          leading: const Icon(Icons.close_rounded),
                          title: const Text('Close mini player'),
                          enabled: track != null,
                          onTap: track == null ? null : _closePlayer,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: MuziczBottomDock(
            tabs: _tabs,
            currentIndex: _tab,
            onTabSelected: (tab) {
              if (_tab != tab) setState(() => _tab = tab);
            },
            palette: palette,
            surfaceBuilder: _surface == _Surface.liquidGlass
                ? buildMuziczLiquidGlassDock
                : null,
            miniPlayer: track == null
                ? null
                : MuziczDockPlayerLauncher(
                    title: track.title,
                    playerBuilder: _buildNowPlaying,
                    child: MuziczDockTrackSwipe(
                      key: const ValueKey('muzicz-demo-track-swipe'),
                      onNext: () => _skip(1),
                      onPrevious: () => _skip(-1),
                      child: _MiniTrack(
                        track: track,
                        playing: playback.playing,
                        position: _position,
                        onToggle: _togglePlayback,
                        onClose: _closePlayer,
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }

  Widget _trackList(String title, double bottom, int? selected) => ListView(
    key: PageStorageKey(title),
    padding: EdgeInsets.fromLTRB(12, 8, 12, bottom),
    children: [
      _TabTitle(title),
      for (var i = 0; i < _tracks.length; i++)
        ListTile(
          key: ValueKey('muzicz-sample-track-$i'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
          dense: true,
          leading: SizedBox.square(dimension: 40, child: _Cover(_tracks[i])),
          title: Text(
            _tracks[i].title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            _tracks[i].artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Icon(
            i == selected ? Icons.equalizer_rounded : Icons.play_arrow_rounded,
          ),
          selected: i == selected,
          onTap: () => _select(i),
        ),
    ],
  );

  Widget _buildNowPlaying(BuildContext context) =>
      ValueListenableBuilder<_Playback>(
        valueListenable: _playback,
        builder: (context, playback, _) {
          final index = playback.track;
          if (index == null) return const SizedBox.shrink();
          final track = _tracks[index];
          return Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Back to dock',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  ),
                  const Text('Now playing'),
                ],
              ),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: _Cover(track, radius: 18),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(track.title, style: Theme.of(context).textTheme.titleLarge),
              Text(track.artist, style: Theme.of(context).textTheme.bodySmall),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: AnimatedBuilder(
                  animation: _position,
                  builder: (context, _) => Slider(
                    value: _position.value,
                    semanticFormatterCallback: (value) =>
                        '${(value * 100).round()} percent',
                    onChanged: (value) {
                      _position.value = value.clamp(0, .999);
                      if (_playback.value.playing) _position.forward();
                    },
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Previous track',
                    onPressed: () => _skip(-1),
                    icon: const Icon(Icons.skip_previous_rounded),
                  ),
                  IconButton.filled(
                    tooltip: playback.playing ? 'Pause' : 'Play',
                    onPressed: _togglePlayback,
                    icon: Icon(
                      playback.playing
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next track',
                    onPressed: () => _skip(1),
                    icon: const Icon(Icons.skip_next_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          );
        },
      );
}

class _TabTitle extends StatelessWidget {
  const _TabTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
    child: Text(title, style: Theme.of(context).textTheme.titleLarge),
  );
}

class _Cover extends StatelessWidget {
  const _Cover(this.track, {this.radius = 10});

  final _Track track;
  final double radius;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [track.start, track.end],
      ),
    ),
    child: const FractionallySizedBox(
      widthFactor: .52,
      heightFactor: .52,
      child: FittedBox(
        child: Icon(Icons.album_outlined, color: Colors.white70),
      ),
    ),
  );
}

class _MiniTrack extends StatelessWidget {
  const _MiniTrack({
    required this.track,
    required this.playing,
    this.position,
    this.onToggle,
    this.onClose,
  });

  final _Track track;
  final bool playing;
  final Animation<double>? position;
  final VoidCallback? onToggle, onClose;

  @override
  Widget build(BuildContext context) {
    final palette = MuziczDockPalette.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 14, right: 4),
          child: Row(
            children: [
              SizedBox.square(dimension: 36, child: _Cover(track)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      key: const ValueKey('muzicz-current-track'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.foreground,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: playing ? 'Pause' : 'Play',
                onPressed: onToggle,
                icon: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.primary,
                  ),
                  child: SizedBox.square(
                    dimension: 36,
                    child: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 150),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        key: ValueKey(playing),
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Close player',
                onPressed: onClose,
                icon: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.surface,
                    border: Border.all(color: palette.divider, width: .5),
                  ),
                  child: SizedBox.square(
                    dimension: 24,
                    child: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: palette.muted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (position case final progress?)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: progress,
              builder: (context, _) => LinearProgressIndicator(
                value: progress.value,
                minHeight: 2,
                color: palette.primary,
                backgroundColor: palette.divider,
              ),
            ),
          ),
      ],
    );
  }
}

class _DockThumbnail extends StatelessWidget {
  const _DockThumbnail();

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.contain,
    child: SizedBox(
      width: 340,
      height: 170,
      child: Scaffold(
        backgroundColor: MuziczDockPalette.of(context).background,
        extendBody: true,
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              for (final track in _tracks.take(4))
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: AspectRatio(aspectRatio: 1, child: _Cover(track)),
                  ),
                ),
            ],
          ),
        ),
        bottomNavigationBar: MuziczBottomDock(
          tabs: _tabs,
          currentIndex: 1,
          onTabSelected: _ignoreTab,
          miniPlayer: const _MiniTrack(
            track: _Track(
              'Afterglow',
              'Violet Atlas',
              Color(0xFF663DE0),
              Color(0xFFE99BD1),
              194,
            ),
            playing: true,
          ),
        ),
      ),
    ),
  );
}

void _ignoreTab(int index) {}
