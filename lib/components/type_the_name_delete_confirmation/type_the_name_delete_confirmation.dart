/// Lucian UX/UI Prompt #269 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#269
/// Type-the-name delete confirmation
/// Origin: adapted from Lucian Labs. Deps: Flutter only. Flutter: 3.44.5.
/// Entry file. Copy this file into another Flutter project to use it.
library;

import 'dart:math' as math;
import 'dart:ui' show SemanticsRole, lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

const _red = Color(0xffe11d48);
const _ease = Cubic(.25, .1, .25, 1);
const _dialogCurve = Cubic(.3, 1.3, .5, 1);
const _toastCurve = Cubic(.3, 1.4, .5, 1);
const _fragmentCurve = Cubic(.5, 0, .8, .6);
const _undoMs = 6000.0;

double _phase(double age, double duration, Curve curve) =>
    curve.transform((age / duration).clamp(0.0, 1.0));

/// Project deletion UI with exact-name matching and a six-second undo window.
class TypeTheNameDeleteConfirmation extends StatefulWidget {
  const TypeTheNameDeleteConfirmation({
    super.key,
    required this.projectName,
    required this.projectDetails,
    this.onDelete,
    this.onUndo,
    this.onUndoExpired,
    this.initiallyOpen = false,
    this.initialInput = '',
    this.animate = true,
    this.frozenAt,
  }) : assert(projectName != ''),
       assert(
         frozenAt == null || (frozenAt >= 0 && frozenAt < double.infinity),
       );

  final String projectName;
  final String projectDetails;

  /// Provisional removal after the user confirms the exact name.
  final VoidCallback? onDelete;
  final VoidCallback? onUndo;
  final VoidCallback? onUndoExpired;
  final bool initiallyOpen;
  final String initialInput;
  final bool animate;

  /// Samples seconds since confirmation, or an open dialog if initiallyOpen.
  final double? frozenAt;

  @override
  State<TypeTheNameDeleteConfirmation> createState() => _ConfirmationState();
}

class _Transition {
  _Transition(this.target, this.duration, this.curve, {this.delay = 0})
    : _from = target;

  double target;
  final double duration;
  final Curve curve;
  final double delay;
  double _from;
  double _since = double.negativeInfinity;

  double at(double now, bool motion) => motion
      ? lerpDouble(
          _from,
          target,
          _phase(now - _since - delay, duration, curve),
        )!
      : target;

  bool activeAt(double now) => now < _since + delay + duration;

  void go(double value, double now, bool motion) {
    _from = at(now, motion);
    _since = now;
    target = value;
  }
}

class _ConfirmationState extends State<TypeTheNameDeleteConfirmation>
    with SingleTickerProviderStateMixin {
  late final _input = TextEditingController(
    text: _open ? widget.initialInput : '',
  );
  final _trigger = FocusNode(debugLabel: 'Delete project');
  final _field = FocusNode(debugLabel: 'Project name');
  final _undo = FocusNode(debugLabel: 'Undo deletion');
  final _modal = FocusScopeNode(
    debugLabel: 'Delete confirmation',
    traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
  );
  late final _dim = _Transition(widget.initiallyOpen ? 1 : 0, 300, _ease);
  late final _zoom = _Transition(
    widget.initiallyOpen ? 1 : 0,
    350,
    _dialogCurve,
  );
  late final _dialogOpacity = _Transition(
    widget.initiallyOpen ? 1 : 0,
    200,
    _ease,
  );
  final _empty = _Transition(0, 400, _ease, delay: 500);
  final _toast = _Transition(0, 450, _toastCurve);
  Ticker? _ticker;
  Duration _previousTick = Duration.zero;
  double _now = 0;
  double? _focusAt;
  double? _deletedAt;
  double? _shakeAt;
  bool _gone = false;
  bool _undoable = false;
  late bool _open = widget.initiallyOpen;
  late int _previousLength = _input.text.length;
  bool _reduced = false;
  bool _tickerEnabled = true;

  bool get _frozen => widget.frozenAt != null;
  bool get _motion => widget.animate && (!_reduced || _frozen);
  double get _time => _frozen ? widget.frozenAt! * 1000 : _now;
  bool get _sampleDeletion => _frozen && !widget.initiallyOpen;
  double get _deletionAge =>
      _sampleDeletion ? _time : _time - (_deletedAt ?? double.negativeInfinity);
  String get _displayInput =>
      _sampleDeletion ? widget.projectName : _input.text;
  bool get _matches => _displayInput == widget.projectName;

  @override
  void initState() {
    super.initState();
    if (_open && !_frozen) _requestFocus(_field);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _applyMotionPreference();
  }

  @override
  void didUpdateWidget(TypeTheNameDeleteConfirmation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_frozen && oldWidget.initialInput != widget.initialInput) {
      _input.text = widget.initialInput;
    }
    _applyMotionPreference();
  }

  void _applyMotionPreference() {
    if (!_motion && _focusAt != null) {
      _focusAt = null;
      if (_open) _requestFocus(_field);
    }
    _syncTicker();
  }

  void _requestFocus(FocusNode node) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_frozen && node.canRequestFocus) node.requestFocus();
    });
  }

  void _syncTicker() {
    final moving =
        _motion &&
        (_dim.activeAt(_now) ||
            _zoom.activeAt(_now) ||
            _empty.activeAt(_now) ||
            _toast.activeAt(_now) ||
            _now - (_shakeAt ?? double.negativeInfinity) < 350 ||
            _deletionAge < 1400);
    if (_frozen ||
        !_tickerEnabled ||
        !(_undoable || _focusAt != null || moving)) {
      _ticker?.stop();
    } else if (!(_ticker?.isActive ?? false)) {
      _previousTick = Duration.zero;
      (_ticker ??= createTicker(_tick)).start();
    }
  }

  void _tick(Duration elapsed) {
    final step = (elapsed - _previousTick).inMicroseconds.clamp(0, 64000);
    _previousTick = elapsed;
    var expired = false;
    setState(() {
      _now += step / 1000;
      if (_focusAt case final focusAt? when _now >= focusAt) {
        _focusAt = null;
        if (_open) _requestFocus(_field);
      }
      if (_undoable && _deletionAge >= _undoMs) {
        _undoable = false;
        _toast.go(0, _deletedAt! + _undoMs, _motion);
        if (_undo.hasFocus) _undo.unfocus();
        expired = true;
      }
    });
    _syncTicker();
    if (expired) widget.onUndoExpired?.call();
  }

  void _setDialog(bool value) {
    _open = value;
    final target = value ? 1.0 : 0.0;
    _dim.go(target, _now, _motion);
    _zoom.go(target, _now, _motion);
    _dialogOpacity.go(target, _now, _motion);
    _focusAt = value && _motion ? _now + 200 : null;
    if (value) {
      _input.clear();
      _previousLength = 0;
      _shakeAt = null;
      _requestFocus(_motion ? _modal : _field);
    }
  }

  void _dismiss() {
    if (!_open) return;
    setState(() => _setDialog(false));
    _requestFocus(_trigger);
    _syncTicker();
  }

  void _edited(String value) {
    setState(() {
      if (_motion &&
          value.length > _previousLength &&
          !widget.projectName.startsWith(value) &&
          _input.value.composing.isCollapsed) {
        _shakeAt = _now;
      }
      _previousLength = value.length;
    });
    _syncTicker();
  }

  void _delete() {
    if (!_open || !_matches || !_input.value.composing.isCollapsed) return;
    setState(() {
      _setDialog(false);
      _gone = true;
      _undoable = true;
      _deletedAt = _now;
      _empty.go(1, _now, _motion);
      _toast.go(1, _now, _motion);
    });
    _requestFocus(_undo);
    _syncTicker();
    widget.onDelete?.call();
  }

  void _restore() {
    if (!_undoable) return;
    setState(() {
      _gone = false;
      _undoable = false;
      _empty.go(0, _now, _motion);
      _toast.go(0, _now, _motion);
    });
    _requestFocus(_trigger);
    _syncTicker();
    widget.onUndo?.call();
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _input.dispose();
    _trigger.dispose();
    _field.dispose();
    _undo.dispose();
    _modal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _Palette(Theme.of(context).brightness == Brightness.dark);
    final age = _deletionAge;
    final empty = _sampleDeletion
        ? (_motion ? _phase(age - 500, 400, _ease) : 1.0)
        : _empty.at(_time, _motion);
    final toast = _sampleDeletion ? _toastAt(age) : _toast.at(_time, _motion);
    final showUndo = _sampleDeletion ? age < _undoMs : _undoable;
    final dim = _sampleDeletion && _motion
        ? 1 - _phase(age, 300, _ease)
        : _dim.at(_time, _motion);
    final dialogOpacity = _sampleDeletion && _motion
        ? 1 - _phase(age, 200, _ease)
        : _dialogOpacity.at(_time, _motion);

    return SizedBox.square(
      dimension: 340,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(color: colors.line, spreadRadius: 1),
            BoxShadow(
              color: colors.shadow,
              offset: const Offset(0, 30),
              blurRadius: 60,
              spreadRadius: -36,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: Material(
            color: Colors.transparent,
            child: DefaultTextStyle(
              style: TextStyle(
                color: colors.ink,
                fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ExcludeFocus(
                    excluding: _open || _frozen,
                    child: ExcludeSemantics(
                      excluding: _open,
                      child: _settings(colors, _gone || _sampleDeletion),
                    ),
                  ),
                  if (empty > 0)
                    Positioned(
                      top: 52,
                      left: 18,
                      right: 18,
                      height: 66,
                      child: Opacity(
                        opacity: empty,
                        child: CustomPaint(
                          painter: _EmptyOutline(colors.line),
                          child: Center(
                            child: _label(
                              'Nothing here yet',
                              11,
                              FontWeight.w700,
                              color: colors.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_motion && age >= 0 && age < 1400)
                    Positioned(
                      top: 52,
                      left: 18,
                      child: IgnorePointer(
                        child: CustomPaint(
                          size: const Size(304, 66),
                          painter: _Shatter(age, colors.fragment),
                        ),
                      ),
                    ),
                  if (_open || dim > 0)
                    IgnorePointer(
                      ignoring: !_open || _frozen,
                      child: ExcludeSemantics(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _dismiss,
                          child: ColoredBox(
                            color: const Color(
                              0xff0a0a14,
                            ).withValues(alpha: .42 * dim),
                          ),
                        ),
                      ),
                    ),
                  if (_open || dialogOpacity > 0)
                    Positioned(
                      top: 52,
                      left: 16,
                      right: 16,
                      child: _dialog(colors, dialogOpacity),
                    ),
                  if (toast != 0 || showUndo)
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 14,
                      height: 46,
                      child: Transform.translate(
                        offset: Offset(0, 46 * 1.4 * (1 - toast)),
                        child: _undoToast(colors, showUndo, age),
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

  double _toastAt(double age) {
    if (!_motion) return age < _undoMs ? 1 : 0;
    if (age < _undoMs) return _phase(age, 450, _toastCurve);
    return 1 - _phase(age - _undoMs, 450, _toastCurve);
  }

  Widget _settings(_Palette colors, bool gone) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Project settings', 16, FontWeight.w900, height: 21 / 16),
        const SizedBox(height: 12),
        SizedBox(
          height: 66,
          child: gone
              ? null
              : DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.secondary,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.line),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Row(
                      spacing: 11,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xff38bdf8), Color(0xff6366f1)],
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label(
                                widget.projectName,
                                13,
                                FontWeight.w800,
                                mono: true,
                                ellipsis: true,
                              ),
                              const SizedBox(height: 2),
                              _label(
                                widget.projectDetails,
                                10,
                                FontWeight.w700,
                                color: colors.muted,
                                ellipsis: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 16),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _red.withValues(alpha: .35)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label(
                  'Danger zone',
                  12,
                  FontWeight.w800,
                  color: const Color(0xffbe123c),
                  height: 1.33,
                ),
                const SizedBox(height: 6),
                Row(
                  spacing: 10,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 192),
                          child: _label(
                            'Removes the project and every deployment',
                            10.5,
                            FontWeight.w600,
                            height: 1.4,
                            color: colors.secondaryInk,
                          ),
                        ),
                      ),
                    ),
                    _button(
                      'Delete',
                      background: _red,
                      foreground: Colors.white,
                      accent: colors.accent,
                      focusNode: _trigger,
                      height: 32,
                      radius: 9,
                      onPressed: gone || _frozen
                          ? null
                          : () {
                              setState(() => _setDialog(true));
                              _syncTicker();
                            },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _dialog(_Palette colors, double opacity) {
    final zoom = _sampleDeletion && _motion
        ? 1 - _phase(_deletionAge, 350, _dialogCurve)
        : _zoom.at(_time, _motion);
    return IgnorePointer(
      ignoring: !_open || _frozen,
      child: ExcludeFocus(
        excluding: !_open || _frozen,
        child: ExcludeSemantics(
          excluding: !_open,
          child: Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(0, 16 * (1 - zoom)),
              child: Transform.scale(
                scale: .96 + .04 * zoom,
                child: Semantics(
                  role: SemanticsRole.alertDialog,
                  scopesRoute: true,
                  explicitChildNodes: true,
                  child: FocusScope(
                    node: _modal,
                    child: CallbackShortcuts(
                      bindings: {
                        const SingleActivator(LogicalKeyboardKey.escape):
                            _dismiss,
                      },
                      child: _dialogContents(colors),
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

  Widget _dialogContents(_Palette colors) {
    final typed = _displayInput.characters.iterator;
    var matching = true;
    final duration = _motion && !_frozen
        ? const Duration(milliseconds: 150)
        : Duration.zero;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x73000000),
            offset: Offset(0, 30),
            blurRadius: 60,
            spreadRadius: -20,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            spacing: 8,
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _red.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ExcludeSemantics(
                  child: _label('!', 13, FontWeight.w900, color: _red),
                ),
              ),
              Expanded(
                child: Semantics(
                  namesRoute: true,
                  header: true,
                  child: _label('Delete this project?', 15, FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 250),
            child: _label(
              'This can’t be undone. Type the name below to confirm.',
              11,
              FontWeight.w600,
              height: 1.5,
              color: colors.secondaryInk,
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            label: widget.projectName,
            excludeSemantics: true,
            child: Container(
              constraints: const BoxConstraints(maxHeight: 46),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: colors.secondary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: ClipRect(
                child: Wrap(
                  children: [
                    for (final letter in widget.projectName.characters)
                      AnimatedDefaultTextStyle(
                        duration: duration,
                        curve: _ease,
                        style: TextStyle(
                          color:
                              (matching =
                                  matching &&
                                  typed.moveNext() &&
                                  typed.current == letter)
                              ? _red
                              : colors.muted,
                          fontSize: 13,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w800,
                          height: 18 / 13,
                        ),
                        child: Text(letter),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Transform.translate(
            offset: Offset(
              _motion && !_frozen
                  ? _shakeOffset(_time - (_shakeAt ?? double.negativeInfinity))
                  : 0,
              0,
            ),
            child: _nameField(colors),
          ),
          const SizedBox(height: 14),
          Row(
            spacing: 6,
            children: [
              Expanded(
                child: _button(
                  'Cancel',
                  background: colors.secondary,
                  foreground: colors.secondaryInk,
                  accent: colors.accent,
                  height: 40,
                  radius: 11,
                  onPressed: _dismiss,
                ),
              ),
              Expanded(
                child: AnimatedOpacity(
                  opacity: _matches ? 1 : .3,
                  duration: _motion && !_frozen
                      ? const Duration(milliseconds: 200)
                      : Duration.zero,
                  curve: _ease,
                  child: _button(
                    'Delete forever',
                    background: _red,
                    foreground: Colors.white,
                    accent: colors.accent,
                    height: 40,
                    radius: 11,
                    onPressed: _matches ? _delete : null,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _nameField(_Palette colors) {
    Widget outline(Widget child) => Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned.fill(
          left: -5,
          right: -5,
          top: -5,
          bottom: -5,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.accent, width: 2),
              ),
            ),
          ),
        ),
      ],
    );
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(color: color, width: width),
    );
    final style = TextStyle(
      color: colors.ink,
      fontSize: 13,
      fontFamily: 'monospace',
      fontWeight: FontWeight.w700,
    );
    if (_frozen) {
      return outline(
        Container(
          height: 42,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: colors.secondary,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: _red, width: 2),
          ),
          child: Text(_displayInput, style: style),
        ),
      );
    }
    final field = SizedBox(
      height: 42,
      child: Focus(
        canRequestFocus: false,
        onKeyEvent: (_, event) {
          if (event is KeyDownEvent &&
              (event.logicalKey == LogicalKeyboardKey.enter ||
                  event.logicalKey == LogicalKeyboardKey.numpadEnter) &&
              _input.value.composing.isCollapsed) {
            _delete();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Semantics(
          label: 'Type the project name',
          child: TextField(
            focusNode: _field,
            controller: _input,
            onChanged: _edited,
            onEditingComplete: _delete,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            enableSuggestions: false,
            cursorColor: colors.ink,
            style: style,
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              filled: true,
              fillColor: colors.secondary,
              enabledBorder: border(colors.line, 1.5),
              focusedBorder: border(_red, 2),
            ),
          ),
        ),
      ),
    );
    return ListenableBuilder(
      listenable: _field,
      child: field,
      builder: (context, child) =>
          _field.hasFocus &&
              FocusManager.instance.highlightMode ==
                  FocusHighlightMode.traditional
          ? outline(child!)
          : Stack(clipBehavior: Clip.none, children: [child!]),
    );
  }

  Widget _undoToast(_Palette colors, bool enabled, double age) => IgnorePointer(
    ignoring: !enabled || _frozen,
    child: ExcludeFocus(
      excluding: !enabled || _frozen,
      child: ExcludeSemantics(
        excluding: !enabled,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: ColoredBox(
            color: colors.ink,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 14, right: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          liveRegion: true,
                          child: _label(
                            'Project deleted',
                            11.5,
                            FontWeight.w700,
                            color: colors.surface,
                          ),
                        ),
                      ),
                      _button(
                        'Undo',
                        background: colors.surface.withValues(alpha: .16),
                        foreground: colors.surface,
                        accent: colors.accent,
                        focusNode: _undo,
                        height: 34,
                        radius: 10,
                        onPressed: enabled ? _restore : null,
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 3,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (1 - age / _undoMs).clamp(0.0, 1.0),
                    child: const ColoredBox(color: Color(0xfff43f5e)),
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

Widget _label(
  String text,
  double size,
  FontWeight weight, {
  Color? color,
  double? height,
  bool mono = false,
  bool ellipsis = false,
}) => Text(
  text,
  overflow: ellipsis ? TextOverflow.ellipsis : null,
  maxLines: ellipsis ? 1 : null,
  style: TextStyle(
    color: color,
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: -.01 * size,
    fontFamily: mono ? 'monospace' : null,
  ),
);

Widget _button(
  String label, {
  required Color background,
  required Color foreground,
  required Color accent,
  required double height,
  required double radius,
  required VoidCallback? onPressed,
  FocusNode? focusNode,
}) => Builder(
  builder: (context) => TextButton(
    onPressed: onPressed,
    focusNode: focusNode,
    style: ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(height == 32 ? 62 : 0, height)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 12),
      ),
      visualDensity: VisualDensity.standard,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      backgroundColor: WidgetStatePropertyAll(background),
      foregroundColor: WidgetStatePropertyAll(foreground),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      side: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.focused) &&
                FocusManager.instance.highlightMode ==
                    FocusHighlightMode.traditional
            ? BorderSide(color: accent, width: 2)
            : BorderSide.none,
      ),
      textStyle: WidgetStatePropertyAll(
        TextStyle(
          fontSize: height == 40 ? 12 : 11.5,
          fontWeight: FontWeight.w800,
          fontFamily: DefaultTextStyle.of(context).style.fontFamily,
        ),
      ),
    ),
    child: Text(label),
  ),
);

double _shakeOffset(double age) {
  if (age < 0 || age >= 350) return 0;
  const stops = [0.0, -4.0, 4.0, -4.0, 0.0];
  final segment = age / 87.5;
  final index = segment.floor();
  return lerpDouble(
    stops[index],
    stops[index + 1],
    _ease.transform(segment - index),
  )!;
}

class _Palette {
  const _Palette(this.dark);
  final bool dark;

  Color get surface => Color(dark ? 0xff13141c : 0xffffffff);
  Color get secondary => Color(dark ? 0xff1a1b25 : 0xfff5f3ef);
  Color get fragment => Color(dark ? 0xff252632 : 0xffeae7e1);
  Color get ink => Color(dark ? 0xfff4f0e8 : 0xff16151b);
  Color get secondaryInk => Color(dark ? 0xadf4f0e8 : 0xff57535f);
  Color get muted => Color(dark ? 0x6bf4f0e8 : 0xff8e8a97);
  Color get line => Color(dark ? 0x14ffffff : 0x1716151b);
  Color get shadow => Color(dark ? 0xb8000000 : 0x4d281e50);
  Color get accent => Color(dark ? 0xffb7a4ff : 0xff6a57f2);
}

class _EmptyOutline extends CustomPainter {
  const _EmptyOutline(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final border = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(.75),
          const Radius.circular(15.25),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final path in border.computeMetrics()) {
      for (var start = 0.0; start < path.length; start += 7) {
        canvas.drawPath(
          path.extractPath(start, math.min(start + 4.5, path.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_EmptyOutline oldDelegate) => color != oldDelegate.color;
}

typedef _Fragment = ({
  Offset center,
  Offset travel,
  double angle,
  double delay,
  double duration,
});

List<_Fragment> _fragmentGrid() {
  final random = math.Random(269);
  return List.unmodifiable([
    for (var y = 0; y < 66; y += 11)
      for (var x = 0; x < 304; x += 16)
        (
          center: Offset(x + 8, y + 5.5),
          travel: Offset(
            ((random.nextDouble() - .3) * 90).roundToDouble(),
            (40 + random.nextDouble() * 120).roundToDouble(),
          ),
          angle:
              ((random.nextDouble() - .5) * 200).roundToDouble() *
              math.pi /
              180,
          duration: 700 + random.nextDouble() * 300,
          delay: x / 304 * 220 + random.nextDouble() * 80,
        ),
  ]);
}

class _Shatter extends CustomPainter {
  const _Shatter(this.elapsed, this.color);

  static final _fragments = _fragmentGrid();
  final double elapsed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    const rect = Rect.fromLTWH(-8, -5.5, 16, 11);
    for (final piece in _fragments) {
      final t = _phase(elapsed - piece.delay, piece.duration, _fragmentCurve);
      if (t >= 1) continue;
      final point = piece.center + piece.travel * t;
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.rotate(piece.angle * t);
      final scale = 1 - .6 * t;
      canvas.scale(scale, scale);
      paint.color = color.withValues(alpha: 1 - t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Shatter oldDelegate) =>
      elapsed != oldDelegate.elapsed || color != oldDelegate.color;
}
