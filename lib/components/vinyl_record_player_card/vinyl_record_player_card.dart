// Lucian UX/UI Prompt #055 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#055
/// Vinyl record player card
/// Origin: adapted from Lucian UX/UI Prompt #055
/// Deps: Flutter only
/// Flutter: 3.44.5
/// Entry file. Copy this file into another Flutter project to use it.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

@immutable
class VinylPlayerTrack {
  const VinylPlayerTrack({
    required this.title,
    required this.subtitle,
    required this.duration,
    required this.sleeveText,
    required this.colorA,
    required this.colorB,
  });

  final String title;
  final String subtitle;
  final Duration duration;
  final String sleeveText;
  final Color colorA;
  final Color colorB;
}

/// A record player card with a simulated playback clock and transport events.
class VinylRecordPlayerCard extends StatefulWidget {
  const VinylRecordPlayerCard({
    super.key,
    required this.tracks,
    this.initialTrack = 0,
    this.initialPosition = Duration.zero,
    this.initialPlaying = false,
    this.initialLiked = false,
    this.onPlayingChanged,
    this.onTrackChanged,
    this.onSeek,
    this.onLikeChanged,
    this.animate = true,
    this.frozenAt,
  });

  final List<VinylPlayerTrack> tracks;
  final int initialTrack;
  final Duration initialPosition;
  final bool initialPlaying;
  final bool initialLiked;
  final ValueChanged<bool>? onPlayingChanged;
  final ValueChanged<int>? onTrackChanged;
  final ValueChanged<Duration>? onSeek;
  final ValueChanged<bool>? onLikeChanged;
  final bool animate;

  /// Samples the initial pose at this many seconds, without running a ticker.
  final double? frozenAt;

  @override
  State<VinylRecordPlayerCard> createState() => _VinylRecordPlayerCardState();
}

const _spring = Cubic(.34, 1.45, .64, 1);
const _enterSpring = Cubic(.34, 1.4, .64, 1);
const _ease = Cubic(.25, .1, .25, 1);
const _easeIn = Cubic(.42, 0, 1, 1);
const _outMs = 220;
const _swapMs = 740;
const _playMs = 1150;
const _spinMs = 2200;
const _radians = math.pi / 180;
const _pink = Color(0xffff5a6e);
const _tabular = [ui.FontFeature.tabularFigures()];

double _phase(double time, int duration, Curve curve) =>
    curve.transform((time / duration).clamp(0.0, 1.0));

double _mix(double from, double to, double phase) =>
    ui.lerpDouble(from, to, phase)!;

typedef _DeckPose = ({double slide, double arm});
typedef _SleevePose = ({double x, double degrees, double opacity});
const _parked = (slide: 0.0, arm: -8.0);
const _sleeveRest = (x: 0.0, degrees: 0.0, opacity: 1.0);

_DeckPose _deckAt(bool playing, double time, _DeckPose start) => (
  slide: _mix(start.slide, playing ? 86 : 0, _phase(time, 900, _spring)),
  arm: _mix(
    start.arm,
    playing ? 28 : -8,
    _phase(time - (playing ? 350 : 0), 800, _spring),
  ),
);

_SleevePose _sleeveAt(double time, int direction, _SleevePose start) {
  if (time >= _swapMs) return _sleeveRest;
  if (time < _outMs) {
    final k = _phase(time, _outMs, _easeIn);
    return (
      x: _mix(start.x, -60 * direction.toDouble(), k),
      degrees: _mix(start.degrees, -8 * direction.toDouble(), k),
      opacity: start.opacity * (1 - k),
    );
  }
  final k = _phase(time - _outMs, 520, _enterSpring);
  return (
    x: direction * 60 * (1 - k),
    degrees: direction * 8 * (1 - k),
    opacity: k.clamp(0.0, 1.0),
  );
}

double _titleAt(double time, double start) => time < 180
    ? start * (1 - time / 180)
    : ((time - 180) / 420).clamp(0.0, 1.0);

double _heartAt(double time) => time < 180
    ? 1 + .35 * _phase(time, 180, _spring)
    : 1.35 - .35 * _phase(time - 180, 270, _spring);

String _timeText(double seconds) {
  final rounded = seconds.round();
  return '${rounded ~/ 60}:${(rounded % 60).toString().padLeft(2, '0')}';
}

class _VinylRecordPlayerCardState extends State<VinylRecordPlayerCard>
    with SingleTickerProviderStateMixin {
  int _track = 0;
  int _visibleTrack = 0;
  double _position = 0;
  double _visiblePosition = 0;
  double _visibleDuration = 1;
  bool _playing = false;
  bool _liked = false;
  double _playElapsed = _playMs.toDouble();
  _DeckPose _playStart = _parked;
  double _spin = 0;
  double _second = 0;
  double _swapElapsed = _swapMs.toDouble();
  int _direction = 1;
  _SleevePose _sleeveStart = _sleeveRest;
  double _titleStart = 1;
  double _heartElapsed = 450;
  bool _reduced = false;
  bool _tickerEnabled = true;
  Duration _lastTick = Duration.zero;
  Ticker? _ticker;

  bool get _motion => widget.animate && !_reduced;
  bool get _frozen => widget.frozenAt != null;
  bool get _armWaiting =>
      _reduced && widget.animate && _playing && _playElapsed < 350;
  double get _duration =>
      math.max(1, widget.tracks[_track].duration.inSeconds).toDouble();
  _DeckPose get _deck {
    if (_motion) return _deckAt(_playing, _playElapsed, _playStart);
    return (
      slide: _playing ? 86 : 0,
      arm: _armWaiting
          ? _playStart.arm
          : _playing
          ? 28
          : -8,
    );
  }

  _SleevePose get _sleeve => _sleeveAt(_swapElapsed, _direction, _sleeveStart);
  double get _titleOpacity => _titleAt(_swapElapsed, _titleStart);

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    if (widget.tracks.isEmpty) return;
    _track = _visibleTrack = widget.initialTrack.clamp(
      0,
      widget.tracks.length - 1,
    );
    _position = (widget.initialPosition.inMilliseconds / 1000).clamp(
      0.0,
      _duration,
    );
    _playing = widget.initialPlaying;
    _liked = widget.initialLiked;
    _playStart = _parked;
    _playElapsed = _playing ? 0 : _playMs.toDouble();
    _spin = _second = 0;
    _swapElapsed = _swapMs.toDouble();
    _heartElapsed = 450;
    _updatePosition();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced && !reduced) _playElapsed = _playMs.toDouble();
    _reduced = reduced;
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _snapMotion();
    _syncTicker();
  }

  @override
  void didUpdateWidget(VinylRecordPlayerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tracks.length != oldWidget.tracks.length ||
        widget.initialTrack != oldWidget.initialTrack ||
        widget.initialPosition != oldWidget.initialPosition ||
        widget.initialPlaying != oldWidget.initialPlaying ||
        widget.initialLiked != oldWidget.initialLiked) {
      _reset();
    } else if (widget.tracks.isNotEmpty && widget.tracks != oldWidget.tracks) {
      _position = _position.clamp(0, _duration);
      _updatePosition();
    }
    _snapMotion();
    _syncTicker();
  }

  void _snapMotion() {
    if (_motion || widget.tracks.isEmpty) return;
    if (!_armWaiting) _playElapsed = _playMs.toDouble();
    if (_swapElapsed < _outMs) _loadTrack();
    _swapElapsed = _swapMs.toDouble();
    _heartElapsed = 450;
  }

  void _syncTicker() {
    final moving =
        _armWaiting ||
        _motion &&
            (_playElapsed < _playMs ||
                _swapElapsed < _swapMs ||
                _heartElapsed < 450);
    if (_frozen ||
        !_tickerEnabled ||
        widget.tracks.isEmpty ||
        !(_playing || moving)) {
      _ticker?.stop();
    } else if (!(_ticker?.isActive ?? false)) {
      _lastTick = Duration.zero;
      (_ticker ??= createTicker(_tick)).start();
    }
  }

  void _tick(Duration elapsed) {
    final step = (elapsed - _lastTick).inMicroseconds.clamp(0, 64000) / 1000;
    _lastTick = elapsed;
    if (_playing) _second += step;
    if (!_motion && !_armWaiting && _second < 1000) return;
    int? changedTrack;
    setState(() {
      _playElapsed = math.min(_playMs.toDouble(), _playElapsed + step);
      _heartElapsed = math.min(450, _heartElapsed + step);
      final beforeSwap = _swapElapsed;
      _swapElapsed = math.min(_swapMs.toDouble(), _swapElapsed + step);
      if (beforeSwap < _outMs && _swapElapsed >= _outMs) _loadTrack();
      if (_playing && _motion) _spin = (_spin + step) % _spinMs;
      if (_playing && _second >= 1000) {
        _second -= 1000;
        _position++;
        if (_position >= _duration) {
          _changeTrack(1);
          changedTrack = _track;
        } else {
          _updatePosition();
        }
      }
    });
    _syncTicker();
    if (changedTrack case final index?) widget.onTrackChanged?.call(index);
  }

  void _updatePosition() {
    _visiblePosition = _position;
    _visibleDuration = _duration;
  }

  void _loadTrack() {
    _visibleTrack = _track;
    _updatePosition();
  }

  void _changeTrack(int direction) {
    _sleeveStart = _sleeve;
    _titleStart = _titleOpacity;
    _direction = direction;
    _track = (_track + direction) % widget.tracks.length;
    _position = 0;
    if (_motion) {
      _swapElapsed = 0;
    } else {
      _loadTrack();
    }
  }

  void _skip(int direction) {
    setState(() => _changeTrack(direction));
    _syncTicker();
    widget.onTrackChanged?.call(_track);
  }

  void _previous() {
    if (_position > 3) {
      _seekTo(0, commit: true);
    } else {
      _skip(-1);
    }
  }

  void _togglePlay() {
    final start = _deck;
    setState(() {
      _playStart = start;
      _playing = !_playing;
      _playElapsed = _motion || (_reduced && widget.animate && _playing)
          ? 0
          : _playMs.toDouble();
      _second = 0;
    });
    _syncTicker();
    widget.onPlayingChanged?.call(_playing);
  }

  void _toggleLike() {
    setState(() {
      _liked = !_liked;
      _heartElapsed = _motion && _liked ? 0 : 450;
    });
    _syncTicker();
    widget.onLikeChanged?.call(_liked);
  }

  void _seekTo(double seconds, {bool commit = false}) {
    setState(() {
      _position = seconds.clamp(0, _duration);
      _updatePosition();
    });
    if (commit) {
      widget.onSeek?.call(Duration(milliseconds: (_position * 1000).round()));
    }
  }

  void _keyboardSeek(LogicalKeyboardKey key) {
    final seconds = switch (key) {
      LogicalKeyboardKey.arrowRight ||
      LogicalKeyboardKey.arrowUp => _position + 5,
      LogicalKeyboardKey.arrowLeft ||
      LogicalKeyboardKey.arrowDown => _position - 5,
      LogicalKeyboardKey.home => 0.0,
      LogicalKeyboardKey.end => _duration - 1,
      _ => _position,
    };
    _seekTo(seconds.clamp(0, _duration - 1), commit: true);
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tracks.isEmpty) return const SizedBox.shrink();
    final palette = _PlayerPalette(
      Theme.of(context).brightness == Brightness.dark,
    );
    final track = widget.tracks[_visibleTrack];
    final time = widget.frozenAt;
    final sampleSeconds = time == null || time.isNaN
        ? 0.0
        : time.clamp(0.0, _visibleDuration);
    final playTime = _frozen ? sampleSeconds * 1000 : _playElapsed;
    final deck = _frozen ? _deckAt(_playing, playTime, _parked) : _deck;
    final spin = _frozen && _playing ? playTime % _spinMs : _spin;
    final position = _frozen && _playing
        ? math.min(_visibleDuration, _visiblePosition + sampleSeconds.floor())
        : _visiblePosition;
    final now = _timeText(position);
    final total = _timeText(_visibleDuration);
    final animate = _motion && !_frozen;
    const radius = BorderRadius.all(Radius.circular(32));
    return SizedBox(
      width: 330,
      height: 456,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: palette.surface,
          boxShadow: [
            BoxShadow(color: palette.line, spreadRadius: 1),
            BoxShadow(
              color: palette.shadow,
              offset: const Offset(0, 30),
              blurRadius: 60,
              spreadRadius: -36,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: IgnorePointer(
            ignoring: _frozen,
            child: ExcludeFocus(
              excluding: _frozen,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(painter: _GlowPainter(track.colorA)),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 250,
                    child: _Deck(
                      track: track,
                      palette: palette,
                      pose: deck,
                      spin: spin * math.pi * 2 / _spinMs,
                      sleeve: _sleeve,
                    ),
                  ),
                  Positioned(
                    top: 250,
                    left: 22,
                    right: 22,
                    height: 46,
                    child: Row(
                      spacing: 10,
                      children: [
                        Expanded(
                          child: _TrackText(
                            track: track,
                            palette: palette,
                            opacity: _titleOpacity,
                          ),
                        ),
                        _VinylButton(
                          label: _liked ? 'Unlike' : 'Like',
                          size: 42,
                          glyph: _VinylGlyph.heart,
                          palette: palette,
                          animate: animate,
                          onPressed: _toggleLike,
                          selected: _liked,
                          glyphScale: _heartAt(_heartElapsed),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 310,
                    left: 22,
                    right: 22,
                    height: 28,
                    child: _SeekBar(
                      position: position,
                      duration: _visibleDuration,
                      palette: palette,
                      colors: [track.colorA, track.colorB],
                      animate: animate,
                      onFraction: (fraction) => _seekTo(fraction * _duration),
                      onCommit: () =>
                          _seekTo(_position.roundToDouble(), commit: true),
                      onKey: _keyboardSeek,
                    ),
                  ),
                  Positioned(
                    top: 338,
                    left: 22,
                    right: 22,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final time in [now, total])
                          Text(
                            time,
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 15 / 11.5,
                              fontWeight: FontWeight.w600,
                              color: palette.muted,
                              fontFeatures: _tabular,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 22,
                    right: 22,
                    bottom: 20,
                    height: 70,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 22,
                      children: [
                        _VinylButton(
                          label: 'Previous track',
                          size: 48,
                          glyph: _VinylGlyph.previous,
                          palette: palette,
                          animate: animate,
                          onPressed: _previous,
                        ),
                        _VinylButton(
                          label: _playing ? 'Pause' : 'Play',
                          size: 70,
                          glyph: _playing
                              ? _VinylGlyph.pause
                              : _VinylGlyph.play,
                          palette: palette,
                          animate: animate,
                          onPressed: _togglePlay,
                        ),
                        _VinylButton(
                          label: 'Next track',
                          size: 48,
                          glyph: _VinylGlyph.next,
                          palette: palette,
                          animate: animate,
                          onPressed: () => _skip(1),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerPalette {
  const _PlayerPalette(this.dark);
  final bool dark;
  Color get page => dark ? const Color(0xff07080d) : const Color(0xfff4f2ee);
  Color get surface => dark ? const Color(0xff13141c) : Colors.white;
  Color get raised => dark ? const Color(0xff1a1b25) : const Color(0xfff5f3ef);
  Color get rail => dark ? const Color(0xff252632) : const Color(0xffeae7e1);
  Color get ink => dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
  Color get secondary =>
      dark ? const Color(0xadf4f0e8) : const Color(0xff57535f);
  Color get muted => dark ? const Color(0x6bf4f0e8) : const Color(0xff8e8a97);
  Color get accent => dark ? const Color(0xffb7a4ff) : const Color(0xff6a57f2);
  Color get line => dark ? const Color(0x14ffffff) : const Color(0x1716151b);
  Color get shadow => dark ? const Color(0xb8000000) : const Color(0x4d281e50);
}

class _Deck extends StatelessWidget {
  const _Deck({
    required this.track,
    required this.palette,
    required this.pose,
    required this.spin,
    required this.sleeve,
  });

  final VinylPlayerTrack track;
  final _PlayerPalette palette;
  final _DeckPose pose;
  final double spin;
  final _SleevePose sleeve;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 30,
          top: 34,
          width: 190,
          height: 190,
          child: Transform.translate(
            key: const ValueKey('vinyl-record-slide'),
            offset: Offset(pose.slide, 0),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x99000000),
                    offset: Offset(0, 18),
                    blurRadius: 30,
                    spreadRadius: -16,
                  ),
                ],
              ),
              child: Transform.rotate(
                key: const ValueKey('vinyl-record-spin'),
                angle: spin,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _RecordPainter(track.colorA, track.colorB),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 20,
          top: 24,
          width: 210,
          height: 210,
          child: Opacity(
            opacity: sleeve.opacity,
            child: Transform.translate(
              key: const ValueKey('vinyl-sleeve-slide'),
              offset: Offset(sleeve.x, 0),
              child: Transform.rotate(
                angle: sleeve.degrees * _radians,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x991e0a3c),
                        offset: Offset(0, 24),
                        blurRadius: 36,
                        spreadRadius: -20,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CustomPaint(
                      painter: _SleevePainter(track.colorA, track.colorB),
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
                          child: Text(
                            track.sleeveText,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 28,
                              height: .9,
                              letterSpacing: -1.68,
                              fontWeight: FontWeight.w900,
                              color: Color(0xe6ffffff),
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
        Positioned(
          right: 20,
          top: 20,
          width: 20,
          height: 116,
          child: Transform.rotate(
            key: const ValueKey('vinyl-tonearm'),
            angle: pose.arm * _radians,
            alignment: Alignment.topLeft,
            origin: const Offset(10, 10),
            child: _Tonearm(palette: palette),
          ),
        ),
      ],
    ),
  );
}

class _Tonearm extends StatelessWidget {
  const _Tonearm({required this.palette});
  final _PlayerPalette palette;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        top: 0,
        left: 0,
        width: 20,
        height: 20,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: palette.rail,
            border: Border.all(color: palette.surface, width: 5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                offset: Offset(0, 2),
                blurRadius: 6,
              ),
            ],
          ),
        ),
      ),
      Positioned(
        left: 8,
        top: 16,
        width: 4,
        height: 84,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.muted,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
      Positioned(
        left: 5,
        top: 96,
        width: 10,
        height: 18,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.secondary,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    ],
  );
}

ui.Shader _cssGradient(
  Rect box,
  double degrees,
  List<Color> colors, [
  List<double>? stops,
]) {
  final angle = degrees * _radians;
  final direction = Offset(math.sin(angle), -math.cos(angle));
  final length =
      (box.width * direction.dx.abs() + box.height * direction.dy.abs()) / 2;
  return ui.Gradient.linear(
    box.center - direction * length,
    box.center + direction * length,
    colors,
    stops,
  );
}

class _GlowPainter extends CustomPainter {
  const _GlowPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, 70);
    canvas.scale(size.width / 2 + 40, 150);
    canvas.drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = ui.Gradient.radial(Offset.zero, 1, [
          color.withValues(alpha: .3),
          color.withValues(alpha: 0),
        ]),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlowPainter oldDelegate) => color != oldDelegate.color;
}

class _SleevePainter extends CustomPainter {
  const _SleevePainter(this.colorA, this.colorB);
  final Color colorA;
  final Color colorB;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.drawRect(
      box,
      Paint()..shader = _cssGradient(box, 150, [colorA, colorB]),
    );
    const light = Offset(45, 175);
    canvas.drawCircle(
      light,
      75,
      Paint()
        ..shader = ui.Gradient.radial(
          light,
          75 * math.sqrt2,
          const [Color(0x8cffffff), Color(0x00ffffff), Color(0x00ffffff)],
          const [0, .65, 1],
        ),
    );
    canvas.drawRect(
      box,
      Paint()
        ..shader = _cssGradient(
          box,
          100,
          const [Color(0x2effffff), Color(0x00ffffff), Color(0x00ffffff)],
          const [0, .4, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_SleevePainter oldDelegate) =>
      colorA != oldDelegate.colorA || colorB != oldDelegate.colorB;
}

class _RecordPainter extends CustomPainter {
  const _RecordPainter(this.colorA, this.colorB);
  final Color colorA;
  final Color colorB;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final outline = Rect.fromCircle(center: center, radius: radius);
    canvas.save();
    canvas.clipPath(Path()..addOval(outline));
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xff121219));
    final groove = Paint()
      ..color = const Color(0xff1e1e28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var r = 2.6; r < radius; r += 3.2) {
      canvas.drawCircle(center, r, groove);
    }
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          radius,
          const [
            Color(0x00ffffff),
            Color(0x00ffffff),
            Color(0x0fffffff),
            Color(0x00ffffff),
            Color(0x00ffffff),
          ],
          const [0, .2, .205, .21, 1],
        ),
    );
    // CSS conic gradients measure from the top, Canvas sweep gradients from the right.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-60 * _radians);
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..shader = ui.Gradient.sweep(
          Offset.zero,
          const [
            Color(0x00ffffff),
            Color(0x24ffffff),
            Color(0x00ffffff),
            Color(0x00ffffff),
            Color(0x1affffff),
            Color(0x00ffffff),
            Color(0x00ffffff),
          ],
          const [0, .1, .22, .5, .6, .72, 1],
        ),
    );
    canvas.restore();
    final label = Rect.fromCircle(center: center, radius: 32);
    canvas.drawCircle(
      center,
      32,
      Paint()..shader = _cssGradient(label, 140, [colorA, colorB]),
    );
    canvas.drawCircle(
      center,
      3.5,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          3.5,
          const [Color(0xff111111), Color(0xff111111), Color(0x00111111)],
          const [0, 3 / 3.5, 1],
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RecordPainter oldDelegate) =>
      colorA != oldDelegate.colorA || colorB != oldDelegate.colorB;
}

class _TrackText extends StatelessWidget {
  const _TrackText({
    required this.track,
    required this.palette,
    required this.opacity,
  });
  final VinylPlayerTrack track;
  final _PlayerPalette palette;
  final double opacity;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    label: '${track.title}, ${track.subtitle}',
    child: ExcludeSemantics(
      child: Opacity(
        opacity: opacity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 20,
                height: 27 / 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -.8,
                color: palette.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              track.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                height: 17 / 13,
                fontWeight: FontWeight.w600,
                letterSpacing: -.13,
                color: palette.muted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SeekBar extends StatefulWidget {
  const _SeekBar({
    required this.position,
    required this.duration,
    required this.palette,
    required this.colors,
    required this.animate,
    required this.onFraction,
    required this.onCommit,
    required this.onKey,
  });

  final double position;
  final double duration;
  final _PlayerPalette palette;
  final List<Color> colors;
  final bool animate;
  final ValueChanged<double> onFraction;
  final VoidCallback onCommit;
  final ValueChanged<LogicalKeyboardKey> onKey;

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  final _focus = FocusNode(debugLabel: 'Playback position');
  bool _hovered = false;
  bool _focused = false;
  int? _pointer;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowUp ||
          LogicalKeyboardKey.arrowDown ||
          LogicalKeyboardKey.arrowLeft ||
          LogicalKeyboardKey.arrowRight ||
          LogicalKeyboardKey.home ||
          LogicalKeyboardKey.end:
        widget.onKey(event.logicalKey);
        return KeyEventResult.handled;
      default:
        return KeyEventResult.ignored;
    }
  }

  @override
  Widget build(BuildContext context) {
    final expanded = _hovered || _pointer != null;
    final focusVisible =
        _focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    final progress =
        (widget.position / widget.duration * 10000).round() / 10000;
    final total = _timeText(widget.duration);
    String nudgeText(int delta) =>
        '${_timeText((widget.position + delta).clamp(0, widget.duration - 1))} / $total';
    return Semantics(
      slider: true,
      label: 'Playback position',
      value: '${_timeText(widget.position)} / $total',
      increasedValue: nudgeText(5),
      decreasedValue: nudgeText(-5),
      onIncrease: () => widget.onKey(LogicalKeyboardKey.arrowRight),
      onDecrease: () => widget.onKey(LogicalKeyboardKey.arrowLeft),
      child: Focus(
        focusNode: _focus,
        onFocusChange: (value) => setState(() => _focused = value),
        onKeyEvent: _key,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final width = bounds.maxWidth;
              return Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (event) {
                  if (_pointer != null ||
                      (event.buttons & kPrimaryButton) == 0) {
                    return;
                  }
                  _focus.requestFocus();
                  setState(() => _pointer = event.pointer);
                  widget.onFraction(event.localPosition.dx / width);
                },
                onPointerMove: (event) {
                  if (_pointer == event.pointer) {
                    widget.onFraction(event.localPosition.dx / width);
                  }
                },
                onPointerUp: (event) {
                  if (_pointer != event.pointer) return;
                  setState(() => _pointer = null);
                  widget.onCommit();
                },
                onPointerCancel: (event) {
                  if (_pointer == event.pointer) {
                    setState(() => _pointer = null);
                  }
                },
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    AnimatedContainer(
                      duration: widget.animate
                          ? const Duration(milliseconds: 250)
                          : Duration.zero,
                      curve: _ease,
                      height: expanded ? 8 : 5,
                      width: width,
                      decoration: BoxDecoration(
                        color: widget.palette.rail,
                        borderRadius: BorderRadius.circular(5),
                        boxShadow: focusVisible
                            ? [
                                BoxShadow(
                                  color: widget.palette.accent.withValues(
                                    alpha: widget.palette.dark ? .15 : .12,
                                  ),
                                  spreadRadius: 3,
                                ),
                              ]
                            : null,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: progress,
                          heightFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(5),
                              gradient: LinearGradient(colors: widget.colors),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: width * progress - 8,
                      top: 6,
                      child: AnimatedScale(
                        duration: widget.animate
                            ? const Duration(milliseconds: 300)
                            : Duration.zero,
                        curve: _spring,
                        scale: expanded || focusVisible ? 1 : .7,
                        child: const SizedBox.square(
                          dimension: 16,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0x40000000),
                                  offset: Offset(0, 2),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

enum _VinylGlyph { heart, previous, next, play, pause }

class _VinylButton extends StatefulWidget {
  const _VinylButton({
    required this.label,
    required this.size,
    required this.glyph,
    required this.palette,
    required this.animate,
    required this.onPressed,
    this.selected,
    this.glyphScale = 1,
  });

  final String label;
  final double size;
  final _VinylGlyph glyph;
  final _PlayerPalette palette;
  final bool animate;
  final VoidCallback onPressed;
  final bool? selected;
  final double glyphScale;

  @override
  State<_VinylButton> createState() => _VinylButtonState();
}

class _VinylButtonState extends State<_VinylButton> {
  final _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final heart = widget.glyph == _VinylGlyph.heart;
    final primary = widget.size == 70;
    final color = heart
        ? (widget.selected ?? false)
              ? _pink
              : widget.palette.muted
        : primary
        ? widget.palette.page
        : widget.palette.ink;
    final button = Semantics(
      label: widget.label,
      toggled: widget.selected,
      child: TextButton(
        statesController: _states,
        onPressed: widget.onPressed,
        style: ButtonStyle(
          fixedSize: WidgetStatePropertyAll(Size.square(widget.size)),
          minimumSize: const WidgetStatePropertyAll(Size.zero),
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.standard,
          animationDuration: widget.animate
              ? const Duration(milliseconds: 300)
              : Duration.zero,
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => primary
                ? widget.palette.ink
                : heart || states.contains(WidgetState.hovered)
                ? widget.palette.raised
                : Colors.transparent,
          ),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: const WidgetStatePropertyAll(CircleBorder()),
          side: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.focused) &&
                    FocusManager.instance.highlightMode ==
                        FocusHighlightMode.traditional
                ? BorderSide(color: widget.palette.accent, width: 2)
                : BorderSide.none,
          ),
          splashFactory: NoSplash.splashFactory,
        ),
        child: Transform.scale(
          scale: widget.glyphScale,
          child: TweenAnimationBuilder<Color?>(
            duration: widget.animate && heart
                ? const Duration(milliseconds: 300)
                : Duration.zero,
            curve: _ease,
            tween: ColorTween(end: color),
            builder: (_, tint, _) => CustomPaint(
              size: Size.square(
                heart
                    ? 20
                    : primary
                    ? 28
                    : 24,
              ),
              painter: _GlyphPainter(
                widget.glyph,
                tint!,
                widget.selected ?? false,
              ),
            ),
          ),
        ),
      ),
    );
    if (heart) return button;
    return ValueListenableBuilder(
      valueListenable: _states,
      child: primary
          ? DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: widget.palette.shadow,
                    offset: const Offset(0, 14),
                    blurRadius: 24,
                    spreadRadius: -12,
                  ),
                ],
              ),
              child: button,
            )
          : button,
      builder: (_, states, child) => AnimatedScale(
        scale: primary && states.contains(WidgetState.hovered)
            ? 1.05
            : states.contains(WidgetState.pressed)
            ? .88
            : 1,
        duration: widget.animate
            ? const Duration(milliseconds: 300)
            : Duration.zero,
        curve: _spring,
        child: child,
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color, this.selected);
  final _VinylGlyph glyph;
  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path();
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    switch (glyph) {
      case _VinylGlyph.heart:
        path.moveTo(12, 20);
        path.cubicTo(12, 20, 5, 15.6, 5, 10);
        path.arcToPoint(
          const Offset(12, 7.4),
          radius: const Radius.circular(4),
        );
        path.arcToPoint(const Offset(19, 10), radius: const Radius.circular(4));
        path.cubicTo(19, 15.6, 12, 20, 12, 20);
        path.close();
        if (selected) canvas.drawPath(path, paint);
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round;
      case _VinylGlyph.play:
        path.moveTo(8, 5.5);
        path.lineTo(19, 12);
        path.lineTo(8, 18.5);
        path.close();
      case _VinylGlyph.pause:
        path.addRect(const Rect.fromLTWH(7, 5, 3.6, 14));
        path.addRect(const Rect.fromLTWH(13.4, 5, 3.6, 14));
      case _VinylGlyph.previous || _VinylGlyph.next:
        if (glyph == _VinylGlyph.next) {
          canvas.translate(24, 0);
          canvas.scale(-1, 1);
        }
        path.addRect(const Rect.fromLTWH(7, 6, 2, 12));
        path.moveTo(20, 6.5);
        path.lineTo(20, 17.5);
        path.arcToPoint(
          const Offset(19.2, 17.9),
          radius: const Radius.circular(.5),
        );
        path.lineTo(11, 12.4);
        path.arcToPoint(
          const Offset(11, 11.6),
          radius: const Radius.circular(.5),
        );
        path.lineTo(19.2, 6.1);
        path.arcToPoint(
          const Offset(20, 6.5),
          radius: const Radius.circular(.5),
        );
        path.close();
    }
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      glyph != oldDelegate.glyph ||
      color != oldDelegate.color ||
      selected != oldDelegate.selected;
}
