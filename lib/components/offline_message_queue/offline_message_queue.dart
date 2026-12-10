/// Lucian UX/UI Prompt #091 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#091
/// Offline message queue
/// Origin: adapted from Lucian Labs
/// Deps: flutter only
/// Flutter: 3.44.5
/// Entry file. Copy this file into another Flutter project to use it.
library;

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// An initial conversation entry. A queued entry is always outgoing.
@immutable
class OfflineQueueMessage {
  const OfflineQueueMessage(
    this.text, {
    this.outgoing = false,
    this.queued = false,
    this.timeLabel = '2:14 PM',
  }) : assert(outgoing || !queued);

  final String text;
  final bool outgoing;
  final bool queued;
  final String timeLabel;
}

/// A conversation preview with an offline queue and staged reconnection.
class OfflineMessageQueue extends StatefulWidget {
  const OfflineMessageQueue({
    super.key,
    required this.title,
    this.initialMessages = const [],
    this.connected,
    this.onConnectionChanged,
    this.onSend,
    this.reconnectReply,
    this.animate = true,
    this.frozenAt,
  }) : assert(
         frozenAt == null || (frozenAt >= 0 && frozenAt < double.infinity),
       );

  final String title;
  final List<OfflineQueueMessage> initialMessages;

  /// In controlled mode, update this in response to a connection change.
  /// Null lets the switch simulate connectivity locally, starting offline.
  final bool? connected;
  final ValueChanged<bool>? onConnectionChanged;

  /// Called when an outgoing message leaves the queue or is submitted online.
  final ValueChanged<String>? onSend;

  /// Optional one-time simulated reply after a nonempty queue flushes.
  final String? reconnectReply;
  final bool animate;

  /// Samples the initial conversation at this many seconds without a ticker.
  final double? frozenAt;

  @override
  State<OfflineMessageQueue> createState() => _OfflineMessageQueueState();
}

const _ease = Cubic(.2, .8, .2, 1);
const _spring = Cubic(.34, 1.45, .64, 1);
const _cssEase = Cubic(.25, .1, .25, 1);
const _easeInOut = Cubic(.42, 0, .58, 1);
const _rowMs = 450.0;
const _colorMs = 350.0;

double _phase(double elapsed, double duration, Curve curve) =>
    curve.transform((elapsed / duration).clamp(0.0, 1.0));

double _pulse(double time, double period, double peak, double end) {
  if (time < 0) return 0;
  final t = time % period / period;
  return t < peak
      ? _phase(t, peak, _easeInOut)
      : 1 - _phase(t - peak, end - peak, _easeInOut);
}

enum _Connection { offline, reconnecting, back, online }

class _Motion {
  _Motion(this.target) : _from = target;

  double target;
  double _from;
  double _since = 0;

  double at(double now, double duration, Curve curve) =>
      lerpDouble(_from, target, _phase(now - _since, duration, curve))!;

  void move(double value, double now, double duration, Curve curve) {
    if (target == value) return;
    _from = at(now, duration, curve);
    target = value;
    _since = now;
  }
}

class _QueueRow {
  _QueueRow(
    this.text, {
    required this.since,
    this.outgoing = false,
    this.queued = false,
    this.timeLabel = '',
    this.typing = false,
  });

  String text;
  final bool outgoing;
  bool queued;
  final double since;
  String timeLabel;
  bool typing;
  double? releasedAt;
  double? sendingUntil;

  String statusAt(double now) {
    if (queued) return 'Queued';
    return now < (sendingUntil ?? 0) ? 'Sending' : timeLabel;
  }
}

typedef _Scheduled = ({double at, VoidCallback run});

/// Logical time drives discrete events. Frame sampling reads the resulting
/// timeline without depending on how often Flutter paints.
class _Conversation {
  _Conversation(OfflineMessageQueue widget, this.reduced)
    : reply = widget.reconnectReply {
    for (final message in widget.initialMessages) {
      rows.add(
        _QueueRow(
          message.text,
          since: 0,
          outgoing: message.outgoing,
          queued: message.queued,
          timeLabel: message.timeLabel,
        ),
      );
    }
    _trim();
    if (widget.connected == true) connect(true);
  }

  final List<_QueueRow> rows = [];
  final List<_Scheduled> _work = [];
  final List<String> _outbox = [];
  final banner = _Motion(1);
  final slash = _Motion(0);
  final green = _Motion(0);
  final online = _Motion(0);
  final signal = _Motion(0);
  final knob = _Motion(0);
  bool reduced;
  String? reply;
  _Connection state = _Connection.offline;
  double now = 0;
  double since = 0;
  double _motionUntil = _rowMs;
  int _minutes = 14;
  int _flushed = 0;
  bool _replied = false;

  bool get connecting => state == _Connection.reconnecting;
  bool get switchedOn => state != _Connection.offline;
  Iterable<_QueueRow> get _queued => rows.where((row) => row.queued);
  Iterable<_QueueRow> get visible => rows.skip(math.max(0, rows.length - 9));

  String get subtitle => switch (state) {
    _Connection.offline => 'Disconnected',
    _Connection.reconnecting => 'Connecting',
    _ => 'Online',
  };

  String get bannerTitle => switch (state) {
    _Connection.offline => 'You’re offline',
    _Connection.reconnecting => 'Reconnecting…',
    _ => 'Back online',
  };

  String get bannerSubtitle {
    switch (state) {
      case _Connection.offline:
        final count = _queued.length;
        return count == 0
            ? 'Messages send once you’re connected'
            : '$count waiting · sends when online';
      case _Connection.reconnecting:
        return 'Found a signal';
      case _:
        return switch (_flushed) {
          0 => 'Messages go through in real time again',
          1 => 'Sent 1 queued message',
          _ => 'Sent $_flushed queued messages',
        };
    }
  }

  bool get needsTick =>
      _work.isNotEmpty ||
      rows.any((row) => (row.sendingUntil ?? 0) > now) ||
      (!reduced &&
          (now < _motionUntil ||
              state == _Connection.offline ||
              connecting ||
              visible.any((row) => row.queued || row.typing)));

  void _trim() {
    // The viewport retains nine rows. Older queued messages still need delivery.
    for (var index = rows.length - 10; index >= 0; index--) {
      if (!rows[index].queued) rows.removeAt(index);
    }
  }

  void _later(double delay, VoidCallback run) {
    _work.add((at: now + delay, run: run));
    _work.sort((a, b) => a.at.compareTo(b.at));
  }

  List<String> advance(double time) {
    while (_work.isNotEmpty && _work.first.at <= time) {
      final task = _work.removeAt(0);
      now = task.at;
      task.run();
    }
    now = time;
    return _takeOutbox();
  }

  List<String> _takeOutbox() {
    final dispatched = List<String>.of(_outbox);
    _outbox.clear();
    return dispatched;
  }

  void _state(_Connection next) {
    state = next;
    since = now;
    _motionUntil = now + _rowMs;
    banner.move(next == _Connection.online ? 0 : 1, now, 450, _ease);
    slash.move(connecting || next == _Connection.back ? 1 : 0, now, 450, _ease);
    green.move(next == _Connection.back ? 1 : 0, now, 400, _cssEase);
    online.move(
      next == _Connection.back || next == _Connection.online ? 1 : 0,
      now,
      300,
      _cssEase,
    );
    signal.move(switchedOn ? 1 : 0, now, 300, _cssEase);
    knob.move(switchedOn ? 1 : 0, now, 450, _spring);
  }

  void connect(bool value) {
    if (value == switchedOn) return;
    _work.clear();
    if (value) {
      _state(_Connection.reconnecting);
      _later(reduced ? 300 : 1300, _flush);
    } else {
      final removedTyping = rows.any((row) => row.typing);
      rows.removeWhere((row) => row.typing);
      if (removedTyping) _replied = false;
      _state(_Connection.offline);
    }
  }

  String _nextTime() {
    final hour = (14 + ++_minutes ~/ 60) % 24;
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final minutes = (_minutes % 60).toString().padLeft(2, '0');
    return '$displayHour:$minutes ${hour < 12 ? 'AM' : 'PM'}';
  }

  void _flush() {
    _state(_Connection.back);
    final batch = _queued.toList();
    _flushed = batch.length;
    for (final (index, row) in batch.indexed) {
      void release() {
        row
          ..queued = false
          ..timeLabel = _nextTime()
          ..releasedAt = now;
        _motionUntil = now + _rowMs;
        _outbox.add(row.text);
        _trim();
      }

      if (reduced) {
        release();
      } else {
        _later(300 + index * 380, release);
      }
    }
    _later(reduced ? 600 : 1500 + batch.length * 380, () {
      _state(_Connection.online);
      final response = reply;
      if (batch.isEmpty || _replied || response == null) return;
      _replied = true;
      final row = _QueueRow(
        reduced ? response : '',
        since: now,
        typing: !reduced,
      );
      _append(row);
      if (!reduced) {
        _later(1300, () {
          row
            ..typing = false
            ..text = response;
        });
      }
    });
  }

  void _append(_QueueRow row) {
    rows.add(row);
    _trim();
    _motionUntil = now + _rowMs;
  }

  List<String> submit(String text) {
    final queued = !switchedOn || connecting;
    final row = _QueueRow(
      text,
      since: now,
      outgoing: true,
      queued: queued,
      timeLabel: queued ? '' : _nextTime(),
    );
    if (!queued) {
      row.sendingUntil = now + (reduced ? 0 : 450);
      _outbox.add(text);
    }
    _append(row);
    return _takeOutbox();
  }

  double motion(_Motion motion, double duration, Curve curve) =>
      reduced ? motion.target : motion.at(now, duration, curve);
}

class _OfflineMessageQueueState extends State<OfflineMessageQueue>
    with SingleTickerProviderStateMixin {
  final _input = TextEditingController();
  final _inputFocus = FocusNode();
  late _Conversation _conversation;
  Ticker? _ticker;
  Duration _lastTick = Duration.zero;
  bool? _systemReduced;
  bool _tickerEnabled = true;
  bool _canSend = false;

  bool get _frozen => widget.frozenAt != null;
  bool get _reduced => !widget.animate || (_systemReduced == true && !_frozen);

  @override
  void initState() {
    super.initState();
    _input.addListener(_inputChanged);
    _inputFocus.addListener(_focusChanged);
  }

  void _reset() {
    _conversation = _Conversation(widget, _reduced);
    if (_frozen) _conversation.advance(widget.frozenAt! * 1000);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final firstBuild = _systemReduced == null;
    _systemReduced = MediaQuery.disableAnimationsOf(context);
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    if (firstBuild) _reset();
    _conversation.reduced = _reduced;
    _syncTicker();
  }

  @override
  void didUpdateWidget(OfflineMessageQueue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.frozenAt != widget.frozenAt ||
        (_frozen &&
            (oldWidget.connected != widget.connected ||
                oldWidget.animate != widget.animate ||
                oldWidget.initialMessages != widget.initialMessages ||
                oldWidget.reconnectReply != widget.reconnectReply))) {
      _reset();
    } else {
      _conversation
        ..reduced = _reduced
        ..reply = widget.reconnectReply;
      if (oldWidget.connected != widget.connected && widget.connected != null) {
        _conversation.connect(widget.connected!);
      }
    }
    _syncTicker();
  }

  void _syncTicker() {
    if (_frozen || !_tickerEnabled || !_conversation.needsTick) {
      _ticker?.stop();
    } else if (!(_ticker?.isActive ?? false)) {
      _lastTick = Duration.zero;
      (_ticker ??= createTicker(_tick)).start();
    }
  }

  void _tick(Duration elapsed) {
    final step = (elapsed - _lastTick).inMicroseconds.clamp(0, 64000) / 1000;
    _lastTick = elapsed;
    late List<String> dispatched;
    setState(
      () => dispatched = _conversation.advance(_conversation.now + step),
    );
    _syncTicker();
    _dispatch(dispatched);
  }

  void _dispatch(List<String> messages) {
    final send = widget.onSend;
    if (send == null) return;
    for (final message in messages) {
      send(message);
    }
  }

  void _inputChanged() {
    final next = _input.text.trim().isNotEmpty;
    if (_canSend != next) setState(() => _canSend = next);
  }

  void _focusChanged() => setState(() {});

  void _submit({bool fromKeyboard = false}) {
    if (fromKeyboard && !_input.value.composing.isCollapsed) return;
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    late List<String> dispatched;
    setState(() => dispatched = _conversation.submit(text));
    _syncTicker();
    _dispatch(dispatched);
  }

  void _toggle() {
    final connected = !_conversation.switchedOn;
    if (widget.connected == null) {
      setState(() => _conversation.connect(connected));
      _syncTicker();
    }
    widget.onConnectionChanged?.call(connected);
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _input.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _QueueColors(Theme.of(context).brightness);
    final layout = _conversation;
    final signal = layout.motion(layout.signal, 300, _cssEase);
    final enabled = _canSend && !_frozen;
    return SizedBox(
      width: 340,
      height: 470,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(color: colors.line, spreadRadius: 1),
            BoxShadow(
              color: colors.shadow,
              blurRadius: 60,
              spreadRadius: -36,
              offset: const Offset(0, 30),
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
              child: Column(
                children: [
                  Container(
                    height: 64,
                    padding: const EdgeInsets.only(left: 16, right: 14),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: colors.line)),
                    ),
                    child: Row(
                      children: [
                        _Avatars(surface: colors.surface),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.title,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  height: 19 / 15.5,
                                  letterSpacing: -.465,
                                ),
                              ),
                              Text(
                                layout.subtitle,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  height: 14 / 11.5,
                                  letterSpacing: -.115,
                                  color: Color.lerp(
                                    colors.muted,
                                    colors.mint,
                                    layout.motion(layout.online, 300, _cssEase),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        _QueueControl(
                          label: 'Wi‑Fi connection',
                          accent: colors.accent,
                          size: const Size(62, 34),
                          frozen: _frozen,
                          toggled: layout.switchedOn,
                          onTap: _toggle,
                          builder: (pressed) => DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(17),
                              color: Color.lerp(
                                colors.rail,
                                colors.mint,
                                signal,
                              ),
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  left: 4,
                                  top: 4,
                                  child: AnimatedContainer(
                                    transform: Matrix4.translationValues(
                                      pressed ? -layout.signal.target * 4 : 0,
                                      0,
                                      0,
                                    ),
                                    duration: _reduced
                                        ? Duration.zero
                                        : const Duration(milliseconds: 450),
                                    curve: _spring,
                                    child: Transform.translate(
                                      offset: Offset(
                                        layout.motion(
                                              layout.knob,
                                              450,
                                              _spring,
                                            ) *
                                            28,
                                        0,
                                      ),
                                      child: Container(
                                        width: pressed ? 30 : 26,
                                        height: 26,
                                        decoration: BoxDecoration(
                                          color: colors.surface,
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Color(0x59000000),
                                              offset: Offset(0, 2),
                                              blurRadius: 6,
                                              spreadRadius: -2,
                                            ),
                                          ],
                                        ),
                                        child: Center(
                                          child: _QueueIcon(
                                            _IconShape.switchWifi,
                                            15,
                                            Color.lerp(
                                              colors.muted,
                                              colors.mint,
                                              signal,
                                            )!,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _Banner(layout: layout, colors: colors),
                  Expanded(
                    child: _ConversationView(layout: layout, colors: colors),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: colors.line)),
                    ),
                    child: Row(
                      children: [
                        Expanded(child: _composer(colors)),
                        const SizedBox(width: 8),
                        _QueueControl(
                          label: 'Send',
                          accent: colors.accent,
                          size: const Size.square(44),
                          frozen: _frozen,
                          enabled: enabled,
                          onTap: _submit,
                          builder: (pressed) => _SendFace(
                            enabled: enabled,
                            pressed: pressed,
                            animate: !_reduced && !_frozen,
                            colors: colors,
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
      ),
    );
  }

  Widget _composer(_QueueColors colors) {
    final radius = BorderRadius.circular(22);
    final showFocus =
        _inputFocus.hasFocus &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return AnimatedContainer(
      height: 44,
      duration: _reduced || _frozen
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: _cssEase,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: colors.bubble,
        border: Border.all(
          color: showFocus ? colors.accent : Colors.transparent,
          width: 2,
        ),
      ),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: _frozen
          ? null
          : Focus(
              canRequestFocus: false,
              onKeyEvent: (_, event) {
                if (event is! KeyDownEvent ||
                    (event.logicalKey != LogicalKeyboardKey.enter &&
                        event.logicalKey != LogicalKeyboardKey.numpadEnter)) {
                  return KeyEventResult.ignored;
                }
                // Let the IME consume Enter when confirming a composition.
                if (!_input.value.composing.isCollapsed) {
                  return KeyEventResult.ignored;
                }
                _submit(fromKeyboard: true);
                return KeyEventResult.handled;
              },
              child: Semantics(
                label: 'Message',
                child: TextField(
                  controller: _input,
                  focusNode: _inputFocus,
                  style: TextStyle(
                    color: colors.ink,
                    fontSize: 14,
                    letterSpacing: -.14,
                  ),
                  cursorColor: colors.accent,
                  textInputAction: TextInputAction.send,
                  autofillHints: null,
                  inputFormatters: [LengthLimitingTextInputFormatter(60)],
                  onEditingComplete: () => _submit(fromKeyboard: true),
                  decoration: const InputDecoration.collapsed(hintText: null),
                ),
              ),
            ),
    );
  }
}

class _QueueColors {
  const _QueueColors(this.brightness);

  final Brightness brightness;
  bool get dark => brightness == Brightness.dark;
  Color get page => Color(dark ? 0xff07080d : 0xfff4f2ee);
  Color get surface => Color(dark ? 0xff13141c : 0xffffffff);
  Color get bubble => Color(dark ? 0xff1a1b25 : 0xfff5f3ef);
  Color get rail => Color(dark ? 0xff252632 : 0xffeae7e1);
  Color get ink => Color(dark ? 0xfff4f0e8 : 0xff16151b);
  Color get muted => Color(dark ? 0x6bf4f0e8 : 0xff8e8a97);
  Color get line => Color(dark ? 0x14ffffff : 0x1716151b);
  Color get accent => Color(dark ? 0xffb7a4ff : 0xff6a57f2);
  Color get soft => accent.withValues(alpha: dark ? .15 : .12);
  Color get onAccent => Color(dark ? 0xff0b0c12 : 0xffffffff);
  Color get mint => Color(dark ? 0xff7ee8c0 : 0xff119c72);
  Color get shadow => Color(dark ? 0xb8000000 : 0x4d281e50);
}

class _Avatars extends StatelessWidget {
  const _Avatars({required this.surface});

  final Color surface;
  static const _gradients = [
    [Color(0xff22c3a6), Color(0xff0ea5e9)],
    [Color(0xff8b6cff), Color(0xff5b8cff)],
    [Color(0xffff7a93), Color(0xffb04fd0)],
  ];

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 72,
    height: 30,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        for (final (index, gradient) in _gradients.indexed)
          Positioned(
            left: index * 21,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: surface, spreadRadius: 2.5)],
                gradient: LinearGradient(
                  begin: const Alignment(-.64, -.77),
                  end: const Alignment(.64, .77),
                  colors: gradient,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _QueueControl extends StatefulWidget {
  const _QueueControl({
    required this.label,
    required this.size,
    required this.accent,
    required this.frozen,
    required this.onTap,
    required this.builder,
    this.enabled = true,
    this.toggled,
  });

  final String label;
  final Size size;
  final Color accent;
  final bool frozen;
  final bool enabled;
  final bool? toggled;
  final VoidCallback onTap;
  final Widget Function(bool pressed) builder;

  @override
  State<_QueueControl> createState() => _QueueControlState();
}

class _QueueControlState extends State<_QueueControl> {
  final _focusNode = FocusNode();
  bool _focused = false;
  bool _pressed = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final face = SizedBox.fromSize(
      size: widget.size,
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          widget.builder(widget.enabled && _pressed),
          if (_focused && !widget.frozen)
            Positioned.fill(
              left: -4,
              top: -4,
              right: -4,
              bottom: -4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: widget.enabled
                        ? widget.accent
                        : widget.accent.withValues(alpha: .35),
                    width: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    if (widget.frozen) return face;

    void activate() {
      if (widget.enabled) widget.onTap();
    }

    return Semantics(
      label: widget.label,
      button: widget.toggled == null ? true : null,
      toggled: widget.toggled,
      enabled: widget.enabled,
      onTap: widget.enabled ? activate : null,
      child: FocusableActionDetector(
        focusNode: _focusNode,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        mouseCursor: SystemMouseCursors.click,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => activate(),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: () {
            _focusNode.requestFocus();
            activate();
          },
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: face,
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.layout, required this.colors});

  final _Conversation layout;
  final _QueueColors colors;

  @override
  Widget build(BuildContext context) {
    final green = layout.motion(layout.green, 400, _cssEase);
    final foreground = Color.lerp(colors.page, colors.onAccent, green)!;
    final elapsed = layout.now - layout.since;
    final scanning =
        !layout.reduced &&
        (layout.state == _Connection.offline || layout.connecting);
    final period = layout.connecting ? 900.0 : 1800.0;
    final arcs = List.generate(3, (index) {
      if (scanning) {
        return .25 + .75 * _pulse(elapsed - index * 200, period, .3, .7);
      }
      return layout.state == _Connection.back ? 1.0 : .25;
    });
    final height = layout.motion(layout.banner, 450, _ease);
    if (height == 0) return const SizedBox.shrink();

    return ClipRect(
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: height,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color.lerp(colors.ink, colors.mint, green),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: foreground.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    alignment: Alignment.center,
                    child: _QueueIcon(
                      _IconShape.bannerWifi,
                      22,
                      foreground,
                      arcs: arcs,
                      slash: 1 - layout.motion(layout.slash, 450, _ease),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      excludeSemantics: true,
                      label: '${layout.bannerTitle}. ${layout.bannerSubtitle}',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            layout.bannerTitle,
                            style: TextStyle(
                              color: foreground,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              height: 18 / 13.5,
                              letterSpacing: -.27,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            layout.bannerSubtitle,
                            style: TextStyle(
                              color: foreground.withValues(alpha: .72),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              height: 16 / 12,
                              letterSpacing: -.12,
                            ),
                          ),
                        ],
                      ),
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

class _ConversationView extends StatelessWidget {
  const _ConversationView({required this.layout, required this.colors});

  final _Conversation layout;
  final _QueueColors colors;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [Colors.transparent, Colors.white],
        stops: [0, bounds.height <= 22 ? 1 : 22 / bounds.height],
      ).createShader(bounds),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: LayoutBuilder(
          builder: (context, constraints) => OverflowBox(
            alignment: Alignment.bottomCenter,
            maxHeight: double.infinity,
            minHeight: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                for (final row in layout.visible)
                  Align(
                    key: ObjectKey(row),
                    alignment: row.outgoing
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * .8,
                      ),
                      child: _MessageBubble(
                        layout: layout,
                        row: row,
                        colors: colors,
                      ),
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

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.layout,
    required this.row,
    required this.colors,
  });

  final _Conversation layout;
  final _QueueRow row;
  final _QueueColors colors;

  @override
  Widget build(BuildContext context) {
    final age = layout.now - row.since;
    final release = layout.now - (row.releasedAt ?? -_rowMs);
    final queue = row.queued
        ? 1.0
        : layout.reduced
        ? 0.0
        : 1 - _phase(release, _colorMs, _cssEase);
    final entry = layout.reduced ? 1.0 : _phase(age, _rowMs, _spring);
    final pop = layout.reduced
        ? 0.0
        : release < .4 * _rowMs
        ? _phase(release, .4 * _rowMs, _spring)
        : 1 - _phase(release - .4 * _rowMs, .6 * _rowMs, _spring);
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(row.outgoing ? 18 : 6),
      bottomRight: Radius.circular(row.outgoing ? 6 : 18),
    );
    final status = row.statusAt(layout.now);
    final metaColor = row.queued ? colors.accent : colors.muted;

    return Semantics(
      container: true,
      liveRegion: true,
      excludeSemantics: true,
      label: row.typing
          ? 'Typing'
          : row.outgoing
          ? '${row.text}. $status'
          : row.text,
      child: Opacity(
        opacity: entry.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - entry)),
          child: Transform.scale(
            scale: .96 + .04 * entry,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: row.outgoing
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Transform.scale(
                  scale: 1 + .05 * pop,
                  child: CustomPaint(
                    foregroundPainter: queue > 0
                        ? _DashedOutline(
                            radius,
                            colors.accent.withValues(alpha: queue),
                          )
                        : null,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        color: row.outgoing
                            ? Color.lerp(colors.accent, colors.soft, queue)
                            : colors.bubble,
                      ),
                      child: Padding(
                        padding: row.typing
                            ? const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              )
                            : const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 9,
                              ),
                        child: row.typing
                            ? _typing(age)
                            : Text(
                                row.text,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  height: 1.45,
                                  letterSpacing: -.14,
                                  color: row.outgoing
                                      ? Color.lerp(
                                          colors.onAccent,
                                          colors.ink,
                                          queue,
                                        )
                                      : colors.ink,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
                if (row.outgoing)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 3, 4, 0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Text(
                          status,
                          style: TextStyle(
                            color: metaColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            height: 14 / 11,
                            letterSpacing: -.11,
                          ),
                        ),
                        Transform.rotate(
                          angle: row.queued && !layout.reduced
                              ? age % 2000 / 2000 * 2 * math.pi
                              : 0,
                          child: _QueueIcon(
                            row.queued ? _IconShape.clock : _IconShape.check,
                            14,
                            metaColor,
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

  Widget _typing(double age) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      for (var index = 0; index < 3; index++)
        Transform.translate(
          offset: Offset(
            0,
            layout.reduced ? 0 : -4 * _pulse(age - 150 * index, 1000, .3, 1),
          ),
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.muted,
            ),
          ),
        ),
    ],
  );
}

class _DashedOutline extends CustomPainter {
  const _DashedOutline(this.radius, this.color);

  final BorderRadius radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(radius.toRRect(Offset.zero & size).deflate(.75));
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    for (final segment in outline.computeMetrics()) {
      for (var start = 0.0; start < segment.length; start += 7) {
        canvas.drawPath(
          segment.extractPath(start, math.min(start + 4.5, segment.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.color != color;
}

class _SendFace extends StatelessWidget {
  const _SendFace({
    required this.enabled,
    required this.animate,
    required this.pressed,
    required this.colors,
  });

  final bool enabled;
  final bool animate;
  final bool pressed;
  final _QueueColors colors;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: enabled ? 1 : .35,
    curve: _cssEase,
    duration: animate ? const Duration(milliseconds: 200) : Duration.zero,
    child: AnimatedScale(
      scale: pressed ? .88 : 1,
      curve: _spring,
      duration: animate ? const Duration(milliseconds: 300) : Duration.zero,
      child: DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, color: colors.accent),
        child: Center(child: _QueueIcon(_IconShape.send, 18, colors.onAccent)),
      ),
    ),
  );
}

enum _IconShape { switchWifi, bannerWifi, clock, check, send }

class _QueueIcon extends StatelessWidget {
  const _QueueIcon(
    this.shape,
    this.size,
    this.color, {
    this.arcs,
    this.slash = 0,
  });

  final _IconShape shape;
  final double size;
  final Color color;
  final List<double>? arcs;
  final double slash;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _QueueIconPainter(shape, color, arcs, slash),
  );
}

class _QueueIconPainter extends CustomPainter {
  const _QueueIconPainter(this.shape, this.color, this.arcs, this.slash);

  final _IconShape shape;
  final Color color;
  final List<double>? arcs;
  final double slash;

  @override
  void paint(Canvas canvas, Size size) {
    final viewBox = switch (shape) {
      _IconShape.switchWifi => 16.0,
      _IconShape.bannerWifi => 24.0,
      _IconShape.send => 18.0,
      _ => 14.0,
    };
    final stroke = switch (shape) {
      _IconShape.switchWifi => 2.4,
      _IconShape.bannerWifi || _IconShape.send => 2.2,
      _ => 1.8,
    };
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    void arc(
      double x,
      double y,
      double end,
      double radius, [
      double opacity = 1,
    ]) {
      final path = Path()
        ..moveTo(x, y)
        ..arcToPoint(Offset(end, y), radius: Radius.circular(radius));
      canvas.drawPath(
        path,
        paint..color = color.withValues(alpha: color.a * opacity),
      );
    }

    canvas.save();
    canvas.scale(size.width / viewBox, size.height / viewBox);
    final path = Path();
    switch (shape) {
      case _IconShape.switchWifi:
        arc(5.6, 10.2, 10.4, 3.4);
        arc(3.4, 7.8, 12.6, 6.6);
        canvas.drawCircle(const Offset(8, 12.6), .6, paint);
      case _IconShape.bannerWifi:
        final opacity = arcs!;
        arc(2.8, 9.2, 21.2, 13.2, opacity[2]);
        arc(5.7, 12.4, 18.3, 9, opacity[1]);
        arc(8.6, 15.6, 15.4, 4.8, opacity[0]);
        canvas.drawCircle(const Offset(12, 19), 1.3, Paint()..color = color);
        final start = const Offset(4.5, 3.5);
        final end = const Offset(19.5, 20.5);
        final length = (end - start).distance;
        final fraction = 1 - 24 * (1 - slash) / length;
        if (fraction > 0) {
          canvas.drawLine(
            start,
            Offset.lerp(start, end, fraction)!,
            paint..color = color,
          );
        }
      case _IconShape.clock:
        canvas.drawCircle(const Offset(7, 7), 5.2, paint);
        path
          ..moveTo(7, 4.4)
          ..lineTo(7, 7)
          ..lineTo(8.8, 8.2);
      case _IconShape.check:
        path
          ..moveTo(1.6, 7.4)
          ..lineTo(4, 9.8)
          ..lineTo(9, 4.8)
          ..moveTo(6.4, 9.4)
          ..lineTo(6.8, 9.8)
          ..lineTo(11.8, 4.8);
      case _IconShape.send:
        path
          ..moveTo(9, 14.5)
          ..lineTo(9, 3.5)
          ..moveTo(4, 8)
          ..lineTo(9, 3.5)
          ..lineTo(14, 8);
    }
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_QueueIconPainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.color != color ||
      oldDelegate.slash != slash ||
      !identical(oldDelegate.arcs, arcs);
}
