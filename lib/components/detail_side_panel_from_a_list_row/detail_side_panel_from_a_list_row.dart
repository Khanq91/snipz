// Lucian UX/UI Prompt #273 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#273
/// Detail side panel from a list row
/// Origin: adapted from Lucian UX/UI Prompt #273
/// Deps: Flutter only
/// Flutter: 3.44.5
/// Entry file. Copy this file into another Flutter project to use it.
library;

import 'dart:math' as math;
import 'dart:ui' show FontFeature, lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Data for one row and its matching detail page.
@immutable
class SidePanelCustomer {
  const SidePanelCustomer({
    required this.id,
    required this.name,
    required this.organization,
    required this.plan,
    required this.lifetimeValue,
    required this.seats,
    this.activity = const [],
    this.avatarColor = const Color(0xff6a57f2),
  });

  final String id;
  final String name;
  final String organization;
  final String plan;
  final String lifetimeValue;
  final int seats;
  final List<String> activity;
  final Color avatarColor;
}

/// An inline customer list that opens a detail panel within its own bounds.
class DetailSidePanelFromAListRow extends StatefulWidget {
  const DetailSidePanelFromAListRow({
    super.key,
    required this.customers,
    this.title = 'Customers',
    this.initialCustomerId,
    this.onCustomerSelected,
    this.onDismissed,
    this.animate = true,
  });

  final List<SidePanelCustomer> customers;
  final String title;
  final String? initialCustomerId;
  final ValueChanged<SidePanelCustomer>? onCustomerSelected;
  final VoidCallback? onDismissed;
  final bool animate;

  @override
  State<DetailSidePanelFromAListRow> createState() => _DetailSidePanelState();
}

const _slideCurve = Cubic(.3, 1.1, .4, 1);
const _cssEase = Cubic(.25, .1, .25, 1);
const _panelDuration = Duration(milliseconds: 450);
const _pageLifetime = Duration(milliseconds: 420);
const _rowDuration = Duration(milliseconds: 200);
const _tabular = [FontFeature.tabularFigures()];

double _progress(double elapsedMs, double durationMs, Curve curve) =>
    curve.transform((elapsedMs / durationMs).clamp(0.0, 1.0));

class _DetailSidePanelState extends State<DetailSidePanelFromAListRow>
    with TickerProviderStateMixin {
  late final AnimationController _panel;
  final Map<String, FocusNode> _rows = {};
  final _list = ScrollController();
  final _previous = FocusNode(debugLabel: 'Previous customer');
  final _next = FocusNode(debugLabel: 'Next customer');
  final _close = FocusNode(debugLabel: 'Close panel');
  late final AnimationController _page = AnimationController(
    vsync: this,
    duration: _pageLifetime,
    value: 1,
  );

  String? _selectedId;
  bool _open = false;
  bool _reduceMotion = false;
  double _panelStart = 0;
  double _veilStart = 0;
  int _direction = 0;
  SidePanelCustomer? _outgoing;
  double _outgoingTop = 0;
  double _outgoingAlpha = 1;

  int get _index => widget.customers.indexWhere((c) => c.id == _selectedId);
  bool get _motion => widget.animate && !_reduceMotion;
  double get _target => _open ? 1 : 0;
  double get _panelAmount =>
      lerpDouble(_panelStart, _target, _slideCurve.transform(_panel.value))!;
  double get _veilAmount => lerpDouble(
    _veilStart,
    _target,
    _progress(_panel.value * 450, 300, _cssEase),
  )!;
  double get _incomingTop =>
      _direction * 40 * (1 - _progress(_page.value * 420, 400, _slideCurve));
  double get _incomingAlpha => _progress(_page.value * 420, 300, _cssEase);

  @override
  void initState() {
    super.initState();
    _updateRows();
    _selectedId = widget.initialCustomerId;
    _open = _index >= 0;
    _panelStart = _veilStart = _target;
    _panel = AnimationController(
      vsync: this,
      duration: _panelDuration,
      value: 1,
    );
    if (_open) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _revealRow(_index);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_motion) _finishMotion();
  }

  @override
  void didUpdateWidget(DetailSidePanelFromAListRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateRows();
    if (_selectedId != null && _index < 0) {
      _open = false;
      _selectedId = null;
      _finishMotion();
    }
    if (!_motion && oldWidget.animate) _finishMotion();
  }

  void _updateRows() {
    final ids = widget.customers.map((customer) => customer.id).toSet();
    assert(
      ids.length == widget.customers.length,
      'Customer IDs must be unique.',
    );
    for (final id in _rows.keys.toList()) {
      if (!ids.contains(id)) _rows.remove(id)?.dispose();
    }
    for (final id in ids) {
      _rows.putIfAbsent(id, () => FocusNode(debugLabel: 'Customer $id'));
    }
  }

  void _finishMotion() {
    _panelStart = _veilStart = _target;
    _panel.value = 1;
    _outgoing = null;
    _page.value = 1;
  }

  void _revealRow(int index) {
    if (!_list.hasClients || index < 0) return;
    final top = index * 52.0;
    final position = _list.position;
    final bottom = top + 52 - position.viewportDimension;
    final offset = position.pixels;
    final target = top < offset ? top : math.max(offset, bottom);
    if (target != offset) {
      _list.jumpTo(target.clamp(0.0, position.maxScrollExtent));
    }
  }

  void _show(int index, {int direction = 0}) {
    if (index < 0 || index >= widget.customers.length) return;
    final customer = widget.customers[index];
    if (_open && customer.id == _selectedId) return;
    final opening = !_open;
    final previousIndex = _index;
    if (!opening && direction != 0 && previousIndex >= 0 && _motion) {
      _outgoing = widget.customers[previousIndex];
      _outgoingTop = _incomingTop;
      _outgoingAlpha = _incomingAlpha;
      _direction = direction;
      _page.forward(from: 0);
    } else {
      _outgoing = null;
      _page.value = 1;
    }
    if (!opening &&
        (index == 0 && direction < 0 ||
            index == widget.customers.length - 1 && direction > 0)) {
      _close.requestFocus();
    }
    setState(() {
      _selectedId = customer.id;
      if (opening) _setOpen(true);
    });
    _revealRow(index);
    if (opening) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _open) _close.requestFocus();
      });
    }
    widget.onCustomerSelected?.call(customer);
  }

  void _dismiss() {
    if (!_open) return;
    setState(() => _setOpen(false));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_open) {
        _revealRow(_index);
        _rows[_selectedId]?.requestFocus();
      }
    });
    widget.onDismissed?.call();
  }

  void _setOpen(bool open) {
    _panelStart = _panelAmount;
    _veilStart = _veilAmount;
    _open = open;
    if (_motion) {
      _panel.forward(from: 0);
    } else {
      _finishMotion();
    }
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (!_open || event is KeyUpEvent) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.escape:
        _dismiss();
      case LogicalKeyboardKey.keyJ:
        _show(_index + 1, direction: 1);
      case LogicalKeyboardKey.keyK:
        _show(_index - 1, direction: -1);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _panel.dispose();
    _page.dispose();
    _list.dispose();
    _previous.dispose();
    _next.dispose();
    _close.dispose();
    for (final node in _rows.values) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _Palette(Theme.of(context).brightness == Brightness.dark);
    final index = _index;
    const radius = BorderRadius.all(Radius.circular(30));
    return Focus(
      onKeyEvent: _handleKey,
      canRequestFocus: false,
      child: SizedBox.square(
        dimension: 340,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: radius,
            boxShadow: [
              BoxShadow(color: palette.line, spreadRadius: 1),
              BoxShadow(
                color: palette.dark
                    ? const Color(0xb8000000)
                    : const Color(0x4d281e50),
                offset: const Offset(0, 30),
                blurRadius: 60,
                spreadRadius: -36,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              children: [
                Positioned(
                  left: 18,
                  top: 18,
                  right: 18,
                  child: Semantics(
                    header: true,
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: palette.text(16, FontWeight.w900, tracking: -.48),
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  right: 10,
                  top: 52,
                  bottom: 10,
                  child: ExcludeFocus(
                    excluding: _open,
                    child: ExcludeSemantics(
                      excluding: _open,
                      child: ListView.builder(
                        controller: _list,
                        padding: EdgeInsets.zero,
                        primary: false,
                        itemExtent: 52,
                        itemCount: widget.customers.length,
                        findChildIndexCallback: (key) {
                          final i = widget.customers.indexWhere(
                            (customer) =>
                                customer.id == (key as ValueKey<String>).value,
                          );
                          return i < 0 ? null : i;
                        },
                        itemBuilder: (context, i) {
                          final customer = widget.customers[i];
                          return _CustomerRow(
                            key: ValueKey(customer.id),
                            customer: customer,
                            palette: palette,
                            selected: index == i,
                            duration: _motion ? _rowDuration : Duration.zero,
                            focusNode: _rows[customer.id]!,
                            onPressed: () => _show(i),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                if (index >= 0) ...[
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: !_open,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        excludeFromSemantics: true,
                        onTap: _dismiss,
                        child: AnimatedBuilder(
                          animation: _panel,
                          builder: (context, _) => ColoredBox(
                            color: const Color(
                              0xff0a0a14,
                            ).withValues(alpha: .12 * _veilAmount),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    bottom: 8,
                    child: AnimatedBuilder(
                      animation: _panel,
                      child: _buildPanel(palette, index),
                      builder: (context, child) {
                        if (!_open && _panel.isCompleted) {
                          return const SizedBox.shrink();
                        }
                        return Transform.translate(
                          offset: Offset(224 * (1 - _panelAmount), 0),
                          child: child,
                        );
                      },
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

  Widget _buildPanel(_Palette palette, int index) {
    final customer = widget.customers[index];
    const radius = BorderRadius.all(Radius.circular(22));
    return ExcludeSemantics(
      excluding: !_open,
      child: ExcludeFocus(
        excluding: !_open,
        child: IgnorePointer(
          ignoring: !_open,
          child: Container(
            width: 208,
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: radius,
              boxShadow: [
                BoxShadow(color: palette.line, spreadRadius: 1),
                const BoxShadow(
                  color: Color(0x59000000),
                  offset: Offset(-16, 0),
                  blurRadius: 40,
                  spreadRadius: -18,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                    child: Row(
                      children: [
                        _ToolbarButton(
                          palette: palette,
                          node: _previous,
                          icon: _Glyph.up,
                          onPressed: index == 0
                              ? null
                              : () => _show(index - 1, direction: -1),
                        ),
                        const SizedBox(width: 3),
                        _ToolbarButton(
                          palette: palette,
                          node: _next,
                          icon: _Glyph.down,
                          onPressed: index == widget.customers.length - 1
                              ? null
                              : () => _show(index + 1, direction: 1),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            '${index + 1} of ${widget.customers.length}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: palette.text(
                              10,
                              FontWeight.w800,
                              color: palette.muted,
                              tabular: true,
                            ),
                          ),
                        ),
                        _ToolbarButton(
                          palette: palette,
                          node: _close,
                          icon: _Glyph.close,
                          onPressed: _dismiss,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ClipRect(
                      child: AnimatedBuilder(
                        animation: _page,
                        child: Semantics(
                          liveRegion: true,
                          container: true,
                          label:
                              '${customer.name}, ${index + 1} of ${widget.customers.length}',
                          child: _DetailPage(
                            key: ValueKey(customer.id),
                            customer: customer,
                            palette: palette,
                          ),
                        ),
                        builder: (context, current) => Stack(
                          fit: StackFit.expand,
                          children: [
                            if (_outgoing case final outgoing?
                                when !_page.isCompleted)
                              ExcludeSemantics(
                                child: IgnorePointer(
                                  child: Transform.translate(
                                    offset: Offset(
                                      0,
                                      lerpDouble(
                                        _outgoingTop,
                                        -_direction * 40,
                                        _progress(
                                          _page.value * 420,
                                          400,
                                          _slideCurve,
                                        ),
                                      )!,
                                    ),
                                    child: Opacity(
                                      opacity:
                                          _outgoingAlpha * (1 - _incomingAlpha),
                                      child: _DetailPage(
                                        customer: outgoing,
                                        palette: palette,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            Transform.translate(
                              offset: Offset(0, _incomingTop),
                              child: Opacity(
                                opacity: _incomingAlpha,
                                alwaysIncludeSemantics: true,
                                child: current,
                              ),
                            ),
                          ],
                        ),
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

class _CustomerRow extends StatelessWidget {
  const _CustomerRow({
    super.key,
    required this.customer,
    required this.palette,
    required this.selected,
    required this.duration,
    required this.focusNode,
    required this.onPressed,
  });

  final SidePanelCustomer customer;
  final _Palette palette;
  final bool selected;
  final Duration duration;
  final FocusNode focusNode;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(13));
    return _Control(
      node: focusNode,
      label: '${customer.name}, ${customer.organization}, ${customer.plan}',
      selected: selected,
      onPressed: onPressed,
      builder: (focused, hovered) => AnimatedContainer(
        key: ValueKey(duration),
        duration: duration,
        curve: _cssEase,
        decoration: BoxDecoration(
          borderRadius: radius,
          color: selected
              ? palette.accent.withValues(alpha: .1)
              : hovered
              ? palette.raised
              : palette.surface.withValues(alpha: 0),
        ),
        foregroundDecoration: focused
            ? BoxDecoration(
                border: Border.all(color: palette.accent, width: 2),
                borderRadius: radius,
              )
            : null,
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedOpacity(
                  duration: duration,
                  curve: _cssEase,
                  opacity: selected ? 1 : 0,
                  child: CustomPaint(painter: _SelectionStripe(palette.accent)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    _Avatar(customer: customer, palette: palette, size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(
                            child: Text(
                              customer.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: palette.text(12, FontWeight.w800),
                            ),
                          ),
                          Flexible(
                            child: Text(
                              customer.organization,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: palette.text(
                                10,
                                FontWeight.w600,
                                color: palette.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      constraints: const BoxConstraints(maxWidth: 92),
                      decoration: BoxDecoration(
                        color: palette.raised,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      child: Text(
                        customer.plan,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: palette.text(
                          9.5,
                          FontWeight.w800,
                          color: palette.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionStripe extends CustomPainter {
  const _SelectionStripe(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rounded = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(13),
    );
    final stripe = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(rounded)
      ..addRRect(rounded.shift(const Offset(3, 0)));
    canvas.drawPath(stripe, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SelectionStripe oldDelegate) =>
      color != oldDelegate.color;
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.customer,
    required this.palette,
    required this.size,
  });

  final SidePanelCustomer customer;
  final _Palette palette;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: customer.avatarColor,
        shape: BoxShape.circle,
      ),
      child: Text(
        String.fromCharCodes(customer.name.runes.take(1)),
        style: palette.text(
          size == 32 ? 12 : 16,
          FontWeight.w800,
          color: Colors.white,
        ),
      ),
    ),
  );
}

class _DetailPage extends StatelessWidget {
  const _DetailPage({super.key, required this.customer, required this.palette});

  final SidePanelCustomer customer;
  final _Palette palette;

  Widget _metric(String label, String value) => Expanded(
    child: Container(
      decoration: BoxDecoration(
        color: palette.raised,
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: palette.text(9, FontWeight.w800, color: palette.muted),
          ),
          const SizedBox(height: 2),
          Text(value, style: palette.text(12, FontWeight.w900, tabular: true)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    primary: false,
    padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Avatar(customer: customer, palette: palette, size: 44),
        const SizedBox(height: 10),
        Text(customer.name, style: palette.text(15, FontWeight.w900)),
        const SizedBox(height: 1),
        Text(
          '${customer.organization} · ${customer.plan}',
          style: palette.text(10.5, FontWeight.w600, color: palette.muted),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _metric('Lifetime value', customer.lifetimeValue),
            const SizedBox(width: 6),
            _metric('Seats', '${customer.seats}'),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Recent activity',
          style: palette.text(10, FontWeight.w800, color: palette.muted),
        ),
        const SizedBox(height: 6),
        for (final activity in customer.activity)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: palette.accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    activity,
                    style: palette.text(
                      10.5,
                      FontWeight.w700,
                      color: palette.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.palette,
    required this.node,
    required this.icon,
    this.onPressed,
  });

  final _Palette palette;
  final FocusNode node;
  final _Glyph icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => _Control(
    node: node,
    label: node.debugLabel!,
    onPressed: onPressed,
    builder: (focused, _) => Opacity(
      opacity: onPressed == null ? .35 : 1,
      child: SizedBox.square(
        dimension: 28,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.raised,
            borderRadius: BorderRadius.circular(8),
            border: focused
                ? Border.all(color: palette.accent, width: 2)
                : null,
          ),
          child: Center(
            child: CustomPaint(
              size: const Size.square(11),
              painter: _GlyphPainter(icon, palette.secondary),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Control extends StatefulWidget {
  const _Control({
    required this.node,
    required this.label,
    required this.builder,
    this.selected,
    this.onPressed,
  });

  final FocusNode node;
  final String label;
  final bool? selected;
  final Widget Function(bool focused, bool hovered) builder;
  final VoidCallback? onPressed;

  @override
  State<_Control> createState() => _ControlState();
}

class _ControlState extends State<_Control> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return Semantics(
      label: widget.label,
      button: true,
      enabled: enabled,
      selected: widget.selected,
      onTap: widget.onPressed,
      child: FocusableActionDetector(
        focusNode: widget.node,
        enabled: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        onShowHoverHighlight: (value) => setState(() => _hovered = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => widget.onPressed?.call(),
          ),
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) => widget.onPressed?.call(),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: enabled
              ? () {
                  widget.node.requestFocus();
                  widget.onPressed?.call();
                }
              : null,
          child: ExcludeSemantics(child: widget.builder(_focused, _hovered)),
        ),
      ),
    );
  }
}

enum _Glyph { up, down, close }

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color);

  final _Glyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    switch (glyph) {
      case _Glyph.up:
        path.moveTo(2, 7);
        path.lineTo(5.5, 3.5);
        path.lineTo(9, 7);
      case _Glyph.down:
        path.moveTo(2, 4);
        path.lineTo(5.5, 7.5);
        path.lineTo(9, 4);
      case _Glyph.close:
        path.moveTo(2.5, 2.5);
        path.lineTo(8.5, 8.5);
        path.moveTo(8.5, 2.5);
        path.lineTo(2.5, 8.5);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      glyph != oldDelegate.glyph || color != oldDelegate.color;
}

class _Palette {
  const _Palette(this.dark);

  final bool dark;
  Color get surface => dark ? const Color(0xff13141c) : Colors.white;
  Color get raised => dark ? const Color(0xff1a1b25) : const Color(0xfff5f3ef);
  Color get ink => dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
  Color get secondary =>
      dark ? const Color(0xadf4f0e8) : const Color(0xff57535f);
  Color get muted => dark ? const Color(0x6bf4f0e8) : const Color(0xff8e8a97);
  Color get line => dark ? const Color(0x14ffffff) : const Color(0x1716151b);
  Color get accent => dark ? const Color(0xffb7a4ff) : const Color(0xff6a57f2);

  TextStyle text(
    double size,
    FontWeight weight, {
    Color? color,
    double? tracking,
    bool tabular = false,
  }) => TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color ?? ink,
    height: 1.33,
    letterSpacing: tracking ?? -size * .01,
    fontFeatures: tabular ? _tabular : null,
  );
}
