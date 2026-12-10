/// Lucian UX/UI Prompt #296 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#296
/// Scrubbable contact index
/// Origin: adapted from Lucian Labs. Deps: Flutter only. Flutter: 3.44.5.
/// Entry file. Copy this file into another Flutter project to use it.
library;

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

const _sectionHeight = 26.0;
const _contactHeight = 46.0;
const _listHeight = 424.0;
const _indexHeight = 402.0;
const _indexTop = 64.0;
const _blue = Color(0xff5c7cfa);
const _jumpCurve = Cubic(.3, .9, .3, 1);
const _fastCurve = Cubic(0, 0, .58, 1);
const _cssEase = Cubic(.25, .1, .25, 1);
const _bubbleSpring = Cubic(.3, 1.6, .5, 1);

const _avatars = [
  Color(0xffff8787),
  Color(0xffffa94d),
  Color(0xffffd43b),
  Color(0xff69db7c),
  Color(0xff38d9a9),
  Color(0xff4dabf7),
  Color(0xff748ffc),
  Color(0xffb197fc),
  Color(0xfff783ac),
];

@immutable
class ScrubbableContactGroup {
  const ScrubbableContactGroup(this.label, this.names);

  final String label;
  final List<String> names;
}

/// Contact groups with an index that responds to touch, mouse and keyboard.
class ScrubbableContactIndex extends StatefulWidget {
  const ScrubbableContactIndex({
    super.key,
    required this.groups,
    this.title = 'Contacts',
    this.initialGroup = 0,
    this.onGroupChanged,
    this.animate = true,
    this.frozenAt,
    this.sampleScrubFraction,
  }) : assert(
         frozenAt == null || (frozenAt >= 0 && frozenAt < double.infinity),
       ),
       assert(
         sampleScrubFraction == null ||
             (sampleScrubFraction >= 0 && sampleScrubFraction <= 1),
       );

  final List<ScrubbableContactGroup> groups;
  final String title;
  final int initialGroup;
  final ValueChanged<String>? onGroupChanged;
  final bool animate;

  /// Samples the static initial group or a scripted scrub position in seconds.
  final double? frozenAt;

  /// Vertical index fraction at which a frozen sample scrubs before release.
  final double? sampleScrubFraction;

  @override
  State<ScrubbableContactIndex> createState() => _ScrubbableContactIndexState();
}

typedef _ListRow = ({double offset, String label, Color? avatar});

class _ContactLayout {
  _ContactLayout(List<ScrubbableContactGroup> groups) {
    var avatar = 0;
    for (final group in groups) {
      _tops.add(_height);
      rows.add((offset: _height, label: group.label, avatar: null));
      _height += _sectionHeight;
      for (final person in group.names) {
        rows.add((
          offset: _height,
          label: person,
          avatar: _avatars[avatar++ % _avatars.length],
        ));
        _height += _contactHeight;
      }
    }
  }

  final rows = <_ListRow>[];
  final _tops = <double>[];
  double _height = 0;

  int clamp(int index) => _tops.isEmpty ? 0 : index.clamp(0, _tops.length - 1);
  double offset(int index) => _tops.isEmpty
      ? 0
      : math.min(_tops[index], math.max(0, _height - _listHeight));
}

double _progress(double t, double duration, Curve curve) =>
    curve.transform((t / duration).clamp(0.0, 1.0));

class _ScrubbableContactIndexState extends State<ScrubbableContactIndex>
    with SingleTickerProviderStateMixin {
  late _ContactLayout _layout = _ContactLayout(widget.groups);
  late int _selected = _layout.clamp(widget.initialGroup);
  AnimationController? _controller;
  AnimationController get _scroll =>
      _controller ??= AnimationController.unbounded(
        vsync: this,
        value: _layout.offset(_selected),
      );
  bool _reduced = false;
  int? _pointer;
  double? _scrubY;
  double _lastY = 0;

  bool get _frozen => widget.frozenAt != null;
  bool get _motion => widget.animate && (!_reduced || _frozen);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (!_motion) _controller?.value = _layout.offset(_selected);
  }

  @override
  void didUpdateWidget(ScrubbableContactIndex oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.groups != oldWidget.groups ||
        widget.initialGroup != oldWidget.initialGroup) {
      final oldSelection = oldWidget.groups.isEmpty
          ? null
          : oldWidget.groups[_selected].label;
      _layout = _ContactLayout(widget.groups);
      final retained = widget.groups.indexWhere(
        (group) => group.label == oldSelection,
      );
      _selected = _layout.clamp(
        widget.initialGroup != oldWidget.initialGroup || retained < 0
            ? widget.initialGroup
            : retained,
      );
      _controller?.value = _layout.offset(_selected);
      _pointer = null;
      _scrubY = null;
    } else if (!_motion || _frozen) {
      _controller?.value = _layout.offset(_selected);
    }
  }

  void _jump(int index, {double? y}) {
    final next = _layout.clamp(index);
    if (widget.groups.isEmpty) return;
    final changed = next != _selected;
    setState(() {
      _selected = next;
      _scrubY = y;
      if (y != null) _lastY = y;
    });
    if (!changed) return;
    final offset = _layout.offset(next);
    if (_motion) {
      _scroll.animateTo(
        offset,
        duration: Duration(milliseconds: y == null ? 280 : 120),
        curve: y == null ? _jumpCurve : _fastCurve,
      );
    } else {
      _scroll.value = offset;
    }
    widget.onGroupChanged?.call(widget.groups[next].label);
  }

  int _indexAt(double y) => _layout.clamp(
    ((y / _indexHeight).clamp(0.0, .9999) * widget.groups.length).floor(),
  );

  void _scrub(double y) => _jump(_indexAt(y), y: y);

  void _rest() {
    if (_scrubY != null) setState(() => _scrubY = null);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _ContactColors(
      Theme.of(context).brightness == Brightness.dark,
    );
    final sampleY = _frozen && widget.sampleScrubFraction != null
        ? widget.sampleScrubFraction! * _indexHeight
        : null;
    final time = widget.frozenAt ?? 0;
    final sampleActive = sampleY != null && time < .55;
    final activeY = _frozen ? (sampleActive ? sampleY : null) : _scrubY;
    final selected = _frozen
        ? (sampleY == null
              ? _layout.clamp(widget.initialGroup)
              : _indexAt(sampleY))
        : _selected;
    final String? label = widget.groups.isEmpty
        ? null
        : widget.groups[selected].label;

    return SizedBox(
      width: 300,
      height: 480,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(32),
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
          borderRadius: BorderRadius.circular(32),
          child: Material(
            color: Colors.transparent,
            child: Stack(
              children: [
                Positioned(
                  top: 22,
                  left: 20,
                  right: 20,
                  child: Semantics(
                    header: true,
                    child: Text(
                      widget.title,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.4,
                        height: 26 / 20,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  left: 0,
                  right: 30,
                  top: 56,
                  bottom: 0,
                  child: ClipRect(
                    child: _frozen
                        ? _list(palette, _sampleOffset(selected, sampleY, time))
                        : AnimatedBuilder(
                            animation: _scroll,
                            builder: (_, _) => _list(palette, _scroll.value),
                          ),
                  ),
                ),
                if (label != null) ...[
                  Positioned(
                    top: 56,
                    left: 0,
                    right: 30,
                    height: 26,
                    child: ExcludeSemantics(
                      child: _header(label, palette, pinned: true),
                    ),
                  ),
                  Positioned(
                    top: _indexTop,
                    bottom: 14,
                    right: 4,
                    width: 26,
                    child: _index(palette, selected, activeY),
                  ),
                  Positioned(
                    right: 66,
                    top: _indexTop + (_frozen ? sampleY ?? 0 : _lastY) - 31,
                    child: IgnorePointer(
                      child: ExcludeSemantics(
                        child: _bubble(label, sampleY, time),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  double _sampleOffset(int selected, double? y, double time) {
    final end = _layout.offset(selected);
    if (y == null || !_motion) return end;
    final start = _layout.offset(_layout.clamp(widget.initialGroup));
    return start + (end - start) * _progress(time, .12, _fastCurve);
  }

  Widget _list(_ContactColors palette, double position) => Stack(
    clipBehavior: Clip.none,
    children: [
      for (final row in _layout.rows)
        if (row.offset - position < _listHeight &&
            row.offset -
                    position +
                    (row.avatar == null ? _sectionHeight : _contactHeight) >
                0)
          Positioned(
            top: row.offset - position,
            left: 0,
            right: 0,
            height: row.avatar == null ? _sectionHeight : _contactHeight,
            child: row.avatar == null
                ? Semantics(header: true, child: _header(row.label, palette))
                : _contact(row.label, row.avatar!, palette),
          ),
    ],
  );

  Widget _header(String label, _ContactColors colors, {bool pinned = false}) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: pinned ? colors.header.withValues(alpha: .96) : colors.header,
          boxShadow: pinned
              ? [
                  BoxShadow(
                    color: colors.pinShadow,
                    offset: const Offset(0, 4),
                    blurRadius: 8,
                    spreadRadius: -6,
                  ),
                ]
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 20, top: 6, right: 20),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.index,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: -.11,
            ),
          ),
        ),
      );

  Widget _contact(String label, Color avatar, _ContactColors palette) =>
      DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: palette.rowLine)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            spacing: 12,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: avatar,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    label.characters.firstOrNull ?? '',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -.14,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _index(_ContactColors palette, int selected, double? y) {
    final buttons = Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final (index, group) in widget.groups.indexed)
          _indexButton(group.label, index, selected == index, palette, y),
      ],
    );
    if (_frozen) return buttons;
    return Semantics(
      label: 'Index',
      container: true,
      explicitChildNodes: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeUpDown,
        onHover: (event) {
          if (_pointer == null) _scrub(event.localPosition.dy);
        },
        onExit: (_) {
          if (_pointer == null) _rest();
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            if (_pointer != null || (event.buttons & kPrimaryButton) == 0) {
              return;
            }
            _pointer = event.pointer;
            _scrub(event.localPosition.dy);
          },
          onPointerMove: (event) {
            if (_pointer == event.pointer) _scrub(event.localPosition.dy);
          },
          onPointerUp: (event) => _release(event.pointer),
          onPointerCancel: (event) => _release(event.pointer),
          child: buttons,
        ),
      ),
    );
  }

  void _release(int pointer) {
    if (_pointer != pointer) return;
    _pointer = null;
    _rest();
  }

  Widget _indexButton(
    String label,
    int index,
    bool selected,
    _ContactColors colors,
    double? y,
  ) {
    final center = (index + .5) / widget.groups.length * _indexHeight;
    final distance = y == null
        ? 0.0
        : (1 - (center - y).abs() / 70).clamp(0.0, 1.0);
    final wave = math.sin(distance * math.pi / 2);
    final shift = (wave * 260).round() / 10;
    final scale = 1 + (wave * 60).round() / 100;
    final extent = math.min(22.0, _indexHeight / widget.groups.length);
    return Transform.translate(
      offset: Offset(-shift, 0),
      transformHitTests: false,
      child: Transform.scale(
        scale: scale,
        transformHitTests: false,
        child: _IndexKey(
          key: ValueKey(index),
          extent: extent,
          selected: selected,
          colors: colors,
          label: label,
          onActivate: _frozen ? null : () => _jump(index),
        ),
      ),
    );
  }

  Widget _bubble(String label, double? sampleY, double time) {
    final decoration = SizedBox.square(
      dimension: 62,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Transform.rotate(
            angle: -math.pi / 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _blue,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(31),
                  topRight: Radius.circular(31),
                  bottomRight: Radius.circular(8),
                  bottomLeft: Radius.circular(31),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x995c7cfa),
                    offset: Offset(0, 10),
                    blurRadius: 24,
                    spreadRadius: -8,
                  ),
                ],
              ),
            ),
          ),
          Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: -.28,
              ),
            ),
          ),
        ],
      ),
    );
    if (_frozen) {
      if (sampleY == null) return const SizedBox.shrink();
      final entering = time < .55;
      final elapsed = entering ? time : time - .55;
      final fade = !_motion ? 1.0 : _progress(elapsed, .2, _cssEase);
      final spring = !_motion ? 1.0 : _progress(elapsed, .3, _bubbleSpring);
      return Opacity(
        opacity: entering ? fade : 1 - fade,
        child: Transform.scale(
          scale: .4 + .6 * (entering ? spring : 1 - spring),
          child: decoration,
        ),
      );
    }
    return AnimatedOpacity(
      opacity: _scrubY == null ? 0 : 1,
      duration: _motion ? const Duration(milliseconds: 200) : Duration.zero,
      curve: _cssEase,
      child: AnimatedScale(
        scale: _scrubY == null ? .4 : 1,
        duration: _motion ? const Duration(milliseconds: 300) : Duration.zero,
        curve: _bubbleSpring,
        child: decoration,
      ),
    );
  }
}

class _IndexKey extends StatefulWidget {
  const _IndexKey({
    super.key,
    required this.extent,
    required this.selected,
    required this.colors,
    required this.label,
    this.onActivate,
  });

  final double extent;
  final bool selected;
  final _ContactColors colors;
  final String label;
  final VoidCallback? onActivate;

  @override
  State<_IndexKey> createState() => _IndexKeyState();
}

class _IndexKeyState extends State<_IndexKey> {
  bool _focused = false;
  @override
  Widget build(BuildContext context) {
    final face = SizedBox(
      width: 22,
      height: widget.extent,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.selected ? _blue : Colors.transparent,
          border: _focused && widget.onActivate != null
              ? Border.all(
                  color: widget.colors.ink,
                  width: 2,
                  strokeAlign: BorderSide.strokeAlignOutside,
                )
              : null,
        ),
        child: Center(
          child: Text(
            widget.label,
            maxLines: 1,
            style: TextStyle(
              color: widget.selected ? Colors.white : widget.colors.index,
              fontSize: math.min(10.5, widget.extent * .7),
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ),
      ),
    );
    final activate = widget.onActivate;
    if (activate == null) return face;
    return Semantics(
      label: '${widget.label} group, jump',
      button: true,
      selected: widget.selected,
      onTap: activate,
      child: FocusableActionDetector(
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => activate(),
          ),
        },
        child: ExcludeSemantics(child: face),
      ),
    );
  }
}

class _ContactColors {
  const _ContactColors(this.dark);
  final bool dark;

  Color get surface => Color(dark ? 0xff13141c : 0xffffffff);
  Color get ink => Color(dark ? 0xffeceef5 : 0xff1f2330);
  Color get header => Color(dark ? 0xff1b1e2c : 0xfff4f6fb);
  Color get index => dark ? const Color(0xff93a8ff) : _blue;
  Color get rowLine => Color(dark ? 0x0fffffff : 0xfff1f3f5);
  Color get line => Color(dark ? 0x14ffffff : 0x1716151b);
  Color get shadow => Color(dark ? 0xb8000000 : 0x4d281e50);
  Color get pinShadow => Color(dark ? 0xb3000000 : 0x4d1f2330);
}
