// Lucian UX/UI Prompt #034 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#034
/// Airport autocomplete. Copy this file into another Flutter project.
/// Origin: adapted from Lucian Labs. Deps: Flutter only. Flutter: 3.44.5.
library;

import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _ease = Cubic(.25, .1, .25, 1);
const _focusEase = Cubic(.2, .8, .2, 1);
const _spring = Cubic(.34, 1.45, .64, 1);
const _rowHeight = 64.0;
const _rowDuration = 350;
const _rowDelay = 35;

@immutable
class AirportAutocompleteOption {
  const AirportAutocompleteOption({
    required this.city,
    required this.airport,
    required this.code,
    required this.travelTime,
    this.colors = (const Color(0xff3d8bff), const Color(0xff8b6cff)),
  });

  final String city;
  final String airport;
  final String code;
  final String travelTime;
  final (Color, Color) colors;
}

class AirportAutocomplete extends StatefulWidget {
  const AirportAutocomplete({
    super.key,
    required this.airports,
    this.onSelected,
    this.initialQuery = '',
    this.initialSelection,
    this.label = 'Arriving at',
    this.placeholder = 'City or airport code',
    this.animate = true,
  });

  final List<AirportAutocompleteOption> airports;
  final ValueChanged<AirportAutocompleteOption?>? onSelected;
  final String initialQuery;
  final AirportAutocompleteOption? initialSelection;
  final String label;
  final String placeholder;
  final bool animate;

  @override
  State<AirportAutocomplete> createState() => _AirportAutocompleteState();
}

class _AirportAutocompleteState extends State<AirportAutocomplete>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _input;
  final _focus = FocusNode();
  final _inputScroll = ScrollController(keepScrollOffset: false);
  late final _entrance = AnimationController(vsync: this, value: 1);
  late String _query;
  late List<AirportAutocompleteOption> _shown;
  AirportAutocompleteOption? _selected;
  String _badgeCode = '';
  int _active = 0;
  bool _firstLayout = true;

  bool get _animate =>
      widget.animate && !MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _selected = widget.initialSelection;
    _query = widget.initialQuery;
    if (_selected case final option?) {
      if (_query.isEmpty) _query = option.city;
      _badgeCode = option.code;
    }
    _shown = _filter(_query);
    _active = _selectionIndex();
    _input = TextEditingController(
      text: _selected == null ? _query : _name(_selected!),
    );
    _focus.addListener(_focusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_firstLayout) {
      _firstLayout = false;
      _revealRows();
    } else if (!_animate && _entrance.isAnimating) {
      _entrance.value = 1;
    }
  }

  @override
  void didUpdateWidget(AirportAutocomplete oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.airports != widget.airports) {
      final activeCode = _shown.isEmpty ? null : _shown[_active].code;
      _shown = _filter(_query);
      _active = math.max(
        0,
        _shown.indexWhere((airport) => airport.code == activeCode),
      );
    }
    if (!_animate && _entrance.isAnimating) _entrance.value = 1;
  }

  @override
  void dispose() {
    _entrance.dispose();
    _input.dispose();
    _focus.dispose();
    _inputScroll.dispose();
    super.dispose();
  }

  String _name(AirportAutocompleteOption option) =>
      '${option.city} · ${option.airport}';

  List<AirportAutocompleteOption> _filter(String input) {
    final query = input.trim();
    if (query.isEmpty) return widget.airports.take(4).toList();
    final code = query.toLowerCase();
    return widget.airports
        .where(
          (option) =>
              option.city.startsWith(query) ||
              option.code.toLowerCase().startsWith(code) ||
              option.airport.contains(query),
        )
        .take(4)
        .toList();
  }

  int _selectionIndex() => math.max(
    0,
    _shown.indexWhere((airport) => airport.code == _selected?.code),
  );

  String? get _completion {
    if (_shown.isEmpty || _input.text.isEmpty) return null;
    final airport = _shown[_active];
    final prefix = _input.text;
    if (!airport.city.startsWith(prefix) || airport.city == prefix) return null;
    return '${airport.city.substring(prefix.length)} (${airport.code})';
  }

  void _focusChanged() => setState(() {});

  void _revealRows() {
    if (!_animate || _shown.isEmpty) {
      _entrance.value = 1;
      return;
    }
    _entrance.duration = Duration(
      milliseconds: _rowDuration + _rowDelay * (_shown.length - 1),
    );
    _entrance.forward(from: 0);
  }

  void _edit(String query) {
    final clearedSelection = _selected != null;
    setState(() {
      _query = query;
      _selected = null;
      _active = 0;
      _shown = _filter(query);
    });
    _revealRows();
    if (clearedSelection) widget.onSelected?.call(null);
  }

  void _choose(int index) {
    if (_shown.isEmpty) return;
    final airport = _shown[index];
    final display = _name(airport);
    setState(() {
      _active = index;
      _selected = airport;
      _badgeCode = airport.code;
      _input.value = TextEditingValue(
        text: display,
        selection: TextSelection.collapsed(offset: display.length),
      );
    });
    widget.onSelected?.call(airport);
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final value = _input.value;
    if (value.isComposingRangeValid && !value.composing.isCollapsed) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final keyboard = HardwareKeyboard.instance;
    if ((key == LogicalKeyboardKey.arrowDown ||
            key == LogicalKeyboardKey.arrowUp) &&
        _shown.isNotEmpty) {
      final step = key == LogicalKeyboardKey.arrowDown ? 1 : -1;
      setState(() => _active = (_active + step) % _shown.length);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        (key == LogicalKeyboardKey.tab &&
            !keyboard.isShiftPressed &&
            _completion != null)) {
      _choose(_active);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      _input.clear();
      _edit('');
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = _AirportColors(theme.brightness == Brightness.dark);
    final animate = _animate;
    return SizedBox(
      width: 340,
      height: 380,
      child: TextFieldTapRegion(
        child: Material(
          type: MaterialType.transparency,
          textStyle: theme.textTheme.bodyMedium!.copyWith(color: colors.ink),
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              primary: false,
              clipBehavior: box.maxHeight < 380 ? Clip.hardEdge : Clip.none,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                    child: GestureDetector(
                      excludeFromSemantics: true,
                      onTap: _focus.requestFocus,
                      child: ExcludeSemantics(
                        child: Text(
                          widget.label,
                          style: _type(13, 700, colors.faint, 17),
                        ),
                      ),
                    ),
                  ),
                  _field(colors, animate),
                  const SizedBox(height: 10),
                  _options(colors, animate),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(_AirportColors colors, bool animate) {
    final selected = _selected != null;
    final completion = _completion;
    final style = _type(17, 650, colors.ink, 22).copyWith(letterSpacing: -.34);
    return AnimatedContainer(
      duration: Duration(milliseconds: animate ? 250 : 0),
      curve: _focusEase,
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: _focus.hasFocus
            ? [
                BoxShadow(color: colors.accent, spreadRadius: 2),
                BoxShadow(color: colors.accentSoft, spreadRadius: 6),
              ]
            : [BoxShadow(color: colors.strongLine, spreadRadius: 1.5)],
      ),
      child: Row(
        children: [
          _AirportPlane(selected: selected, colors: colors, animate: animate),
          const SizedBox(width: 10),
          Expanded(
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                if (completion != null)
                  _ghost(
                    completion,
                    style.copyWith(
                      color: colors.faint.withValues(
                        alpha: colors.faint.a * .7,
                      ),
                    ),
                  ),
                Focus(
                  canRequestFocus: false,
                  onKeyEvent: _handleKey,
                  child: Semantics(
                    label: widget.label,
                    expanded: true,
                    hint: completion == null
                        ? null
                        : 'Tab to complete ${_input.text}$completion',
                    child: TextField(
                      controller: _input,
                      focusNode: _focus,
                      scrollController: _inputScroll,
                      style: style,
                      textAlignVertical: TextAlignVertical.center,
                      cursorColor: colors.accent,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration.collapsed(
                        hintText: widget.placeholder,
                        hintStyle: style.copyWith(color: colors.placeholder),
                      ),
                      onChanged: _edit,
                      onEditingComplete: () {},
                      onSubmitted: (_) => _choose(_active),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _AirportCode(
            code: _badgeCode,
            selected: selected,
            colors: colors,
            animate: animate,
          ),
        ],
      ),
    );
  }

  Widget _ghost(String completion, TextStyle style) => IgnorePointer(
    child: ExcludeSemantics(
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _inputScroll,
          builder: (context, child) => Transform.translate(
            offset: Offset(
              _inputScroll.hasClients ? -_inputScroll.offset : 0,
              0,
            ),
            child: child,
          ),
          child: OverflowBox(
            alignment: Alignment.centerLeft,
            minWidth: 0,
            maxWidth: double.infinity,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: _input.text,
                    style: const TextStyle(color: Colors.transparent),
                  ),
                  TextSpan(text: completion),
                ],
              ),
              style: style,
              maxLines: 1,
              softWrap: false,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _options(_AirportColors colors, bool animate) {
    const radius = BorderRadius.all(Radius.circular(20));
    final query = _query.trim();
    return Semantics(
      role: SemanticsRole.list,
      label: 'Airports',
      container: true,
      explicitChildNodes: true,
      child: SizedBox(
        height: 268,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: radius,
            boxShadow: [
              BoxShadow(color: colors.line, spreadRadius: 1),
              BoxShadow(
                color: colors.shadow,
                offset: const Offset(0, 26),
                blurRadius: 50,
                spreadRadius: -30,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              children: [
                AnimatedPositioned(
                  top: 6 + _active * _rowHeight,
                  left: 6,
                  right: 6,
                  height: _rowHeight,
                  duration: Duration(milliseconds: animate ? 350 : 0),
                  curve: _spring,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: _shown.isEmpty ? 0 : 1,
                      duration: Duration(milliseconds: animate ? 200 : 0),
                      curve: _ease,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.highlight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_shown.isEmpty)
                  Positioned(
                    top: 96,
                    left: 16,
                    right: 16,
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        'No airports match ‘$query’',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: _type(14, 400, colors.faint, 18),
                      ),
                    ),
                  )
                else
                  Positioned(
                    top: 6,
                    left: 6,
                    right: 6,
                    child: Column(
                      children: [
                        for (final (index, airport) in _shown.indexed)
                          _animatedRow(
                            index,
                            _AirportRow(
                              airport: airport,
                              query: query,
                              active: index == _active,
                              colors: colors,
                              onHover: () {
                                if (_active != index) {
                                  setState(() => _active = index);
                                }
                              },
                              onSelect: () => _choose(index),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _animatedRow(int index, Widget child) => AnimatedBuilder(
    animation: _entrance,
    child: child,
    builder: (context, child) {
      final duration = _entrance.duration?.inMilliseconds ?? _rowDuration;
      final elapsed = _entrance.value * duration;
      final phase = ((elapsed - _rowDelay * index) / _rowDuration).clamp(
        0.0,
        1.0,
      );
      final visible = _entrance.value == 1 ? 1.0 : _spring.transform(phase);
      return Transform.translate(
        offset: Offset(0, 6 * (1 - visible)),
        child: Opacity(
          opacity: visible.clamp(0, 1),
          alwaysIncludeSemantics: true,
          child: child,
        ),
      );
    },
  );
}

class _AirportRow extends StatelessWidget {
  const _AirportRow({
    required this.airport,
    required this.query,
    required this.active,
    required this.colors,
    required this.onHover,
    required this.onSelect,
  });

  final AirportAutocompleteOption airport;
  final String query;
  final bool active;
  final _AirportColors colors;
  final VoidCallback onHover;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final prefixLength = airport.city.startsWith(query) ? query.length : 0;
    return Semantics(
      container: true,
      selected: active,
      label:
          '${airport.city}, ${airport.airport}, ${airport.code}, ${airport.travelTime}',
      onTap: onSelect,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onHover: (_) => onHover(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: onSelect,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(
              height: _rowHeight,
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: LinearGradient(
                        begin: const Alignment(-.84, -1),
                        end: const Alignment(.84, 1),
                        colors: [airport.colors.$1, airport.colors.$2],
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        airport.code,
                        style: _type(
                          11,
                          800,
                          Colors.white,
                          15,
                        ).copyWith(letterSpacing: .44),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              if (prefixLength > 0)
                                TextSpan(
                                  text: airport.city.substring(0, prefixLength),
                                  style: TextStyle(color: colors.accent),
                                ),
                              TextSpan(
                                text: airport.city.substring(prefixLength),
                              ),
                            ],
                          ),
                          style: _type(15, 680, colors.ink, 20),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          airport.airport,
                          style: _type(12.5, 400, colors.faint, 16),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    airport.travelTime,
                    style: _type(12, 650, colors.faint, 16),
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

class _AirportPlane extends StatelessWidget {
  const _AirportPlane({
    required this.selected,
    required this.colors,
    required this.animate,
  });

  final bool selected;
  final _AirportColors colors;
  final bool animate;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: selected ? 1.0 : 0.0),
    duration: Duration(milliseconds: animate ? 600 : 0),
    curve: _spring,
    builder: (context, position, child) => Transform.translate(
      offset: Offset(3 * position, 0),
      child: Transform.rotate(angle: -math.pi / 15 * position, child: child),
    ),
    child: TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: selected ? colors.accent : colors.faint),
      duration: Duration(milliseconds: animate ? 300 : 0),
      curve: _ease,
      builder: (context, color, _) => CustomPaint(
        size: const Size.square(22),
        painter: _PlanePainter(color!),
      ),
    ),
  );
}

class _AirportCode extends StatelessWidget {
  const _AirportCode({
    required this.code,
    required this.selected,
    required this.colors,
    required this.animate,
  });

  final String code;
  final bool selected;
  final _AirportColors colors;
  final bool animate;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    excluding: !selected,
    child: AnimatedOpacity(
      opacity: selected ? 1 : 0,
      duration: Duration(milliseconds: animate ? 200 : 0),
      curve: _ease,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: selected ? 1.0 : .6),
        duration: Duration(milliseconds: animate ? 450 : 0),
        curve: _spring,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.accentSoft,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            child: code.isEmpty
                ? const SizedBox.shrink()
                : Text(
                    code,
                    style: _type(
                      12.5,
                      800,
                      colors.accent,
                      16,
                    ).copyWith(letterSpacing: .75),
                  ),
          ),
        ),
      ),
    ),
  );
}

class _PlanePainter extends CustomPainter {
  const _PlanePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      Path()
        ..moveTo(10.5, 13.5)
        ..lineTo(4, 11)
        ..lineTo(5.5, 9.5)
        ..lineTo(12.5, 10.5)
        ..lineTo(16.5, 6.5)
        ..cubicTo(17.6, 5.4, 19.1, 5, 20, 6)
        ..cubicTo(21, 7, 20.6, 8.4, 19.5, 9.5)
        ..lineTo(15.5, 13.5)
        ..lineTo(16.5, 20.5)
        ..lineTo(15, 22)
        ..lineTo(12.5, 15.5)
        ..lineTo(9.5, 18.5)
        ..lineTo(9.5, 21.5)
        ..lineTo(8, 22.5)
        ..lineTo(6, 18)
        ..lineTo(7.5, 16.5)
        ..lineTo(10, 16.5)
        ..close(),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PlanePainter old) => color != old.color;
}

class _AirportColors {
  const _AirportColors(this.dark);

  final bool dark;
  Color get surface => dark ? const Color(0xff13141c) : Colors.white;
  Color get highlight =>
      dark ? const Color(0xff1a1b25) : const Color(0xfff5f3ef);
  Color get ink => dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
  Color get faint => dark ? const Color(0x6bf4f0e8) : const Color(0xff8e8a97);
  Color get placeholder =>
      dark ? const Color(0xffaaaaaa) : const Color(0xff757575);
  Color get strongLine =>
      dark ? const Color(0x29ffffff) : const Color(0x2b16151b);
  Color get line => dark ? const Color(0x14ffffff) : const Color(0x1716151b);
  Color get shadow => dark ? const Color(0xb8000000) : const Color(0x4d281e50);
  Color get accent => dark ? const Color(0xffb7a4ff) : const Color(0xff6a57f2);
  Color get accentSoft =>
      dark ? const Color(0x26b7a4ff) : const Color(0x1f6a57f2);
}

TextStyle _type(double size, int weight, Color color, double line) => TextStyle(
  fontSize: size,
  fontWeight: FontWeight(weight),
  color: color,
  height: line / size,
  letterSpacing: -.01 * size,
);
