/// Lucian UX/UI Prompt #332 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#332
/// Collapsing large title
/// Origin: adapted from Lucian Labs. Deps: Flutter only. Flutter: 3.44.5.
/// Entry file. Copy this file into another Flutter project to use it.
library;

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _cardHeight = 500.0;
const _barHeight = 54.0;
const _titleHeight = 43.0;
const _rowHeight = 63.0;
const _searchHeight = 46.0;
const _listGap = 8.0;
const _bottomPadding = 30.0;
const _sampleSpeed = 64.0;
const _glassThreshold = 20.0;
const _glassDuration = Duration(milliseconds: 250);
const _cssEase = Cubic(.25, .1, .25, 1);

@immutable
class CollapsingTitleMail {
  const CollapsingTitleMail({
    required this.sender,
    required this.subject,
    required this.time,
    this.unread = false,
  });

  final String sender;
  final String subject;
  final String time;
  final bool unread;
}

/// A scroll-driven title handoff and search collapse over an inbox list.
class CollapsingLargeTitle extends StatefulWidget {
  const CollapsingLargeTitle({
    super.key,
    required this.messages,
    this.title = 'Inbox',
    this.searchPlaceholder = 'Search mail',
    this.onSearchChanged,
    this.onEdit,
    this.initialScrollOffset = 0,
    this.animate = true,
    this.frozenAt,
  }) : assert(
         initialScrollOffset > double.negativeInfinity &&
             initialScrollOffset < double.infinity,
       ),
       assert(
         frozenAt == null || (frozenAt >= 0 && frozenAt < double.infinity),
       );

  final List<CollapsingTitleMail> messages;
  final String title;
  final String searchPlaceholder;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onEdit;
  final double initialScrollOffset;
  final bool animate;

  /// Samples a 64 px/s scroll from [initialScrollOffset], with no live input.
  final double? frozenAt;

  @override
  State<CollapsingLargeTitle> createState() => _CollapsingLargeTitleState();
}

double _unit(double value) => value.clamp(0.0, 1.0);
double _rounded(double value, double precision) =>
    (value * precision).round() / precision;

class _TitleFrame {
  const _TitleFrame(this.offset);
  final double offset;

  double get _searchProgress => _unit(offset / _searchHeight);
  double get searchHeight =>
      _rounded(_searchHeight * (1 - _searchProgress), 10);
  double get searchOpacity => _unit(_rounded(1 - _searchProgress * 1.6, 100));
  double get searchScale => _rounded(1 - _searchProgress * .5, 100);
  double get largeOpacity => _rounded(1 - _unit((offset - 2) / 22), 100);
  double get smallOpacity => _rounded(_unit((offset - 26) / 18), 100);
  double get largeScale => _rounded(
    offset < 0
        ? 1 + math.min(.12, -offset / 400)
        : 1 - math.min(.08, offset / 300),
    1000,
  );
  bool get stuck => offset > _glassThreshold;

  static double maxOffset(int count) {
    final collapsed =
        _barHeight +
        _titleHeight +
        _listGap +
        count * _rowHeight +
        _bottomPadding -
        _cardHeight;
    return collapsed >= _searchHeight
        ? collapsed
        : math.max(0.0, (collapsed + _searchHeight) / 2);
  }
}

class _CollapsingLargeTitleState extends State<CollapsingLargeTitle> {
  ScrollController? _controller;
  final _query = TextEditingController();
  final _listFocus = FocusNode(debugLabel: 'Inbox list');
  final _searchFocus = FocusNode(debugLabel: 'Search mail');

  ScrollController get _scroll => _controller ??= ScrollController(
    initialScrollOffset: math.min(
      widget.initialScrollOffset,
      _TitleFrame.maxOffset(widget.messages.length),
    ),
  );
  bool get _frozen => widget.frozenAt != null;

  @override
  void dispose() {
    _controller?.dispose();
    _query.dispose();
    _listFocus.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (!node.hasPrimaryFocus || event is KeyUpEvent || !_scroll.hasClients) {
      return KeyEventResult.ignored;
    }
    final position = _scroll.position;
    final page = math.max(0.0, position.viewportDimension - 40);
    final offset = switch (event.logicalKey) {
      LogicalKeyboardKey.home => position.minScrollExtent,
      LogicalKeyboardKey.end => position.maxScrollExtent,
      LogicalKeyboardKey.arrowUp => position.pixels - 40,
      LogicalKeyboardKey.arrowDown => position.pixels + 40,
      LogicalKeyboardKey.pageUp => position.pixels - page,
      LogicalKeyboardKey.pageDown => position.pixels + page,
      _ => null,
    };
    if (offset == null) return KeyEventResult.ignored;
    final target = offset.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      position.jumpTo(target);
    } else {
      position.animateTo(
        target,
        duration: const Duration(milliseconds: 180),
        curve: _cssEase,
      );
    }
    return KeyEventResult.handled;
  }

  void _clear() {
    _query.clear();
    _searchFocus.requestFocus();
    widget.onSearchChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final colors = _InboxColors(
      Theme.of(context).brightness == Brightness.dark,
    );
    final animated =
        widget.animate && (_frozen || !MediaQuery.disableAnimationsOf(context));
    return SizedBox(
      width: 300,
      height: _cardHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(36),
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
          borderRadius: BorderRadius.circular(36),
          child: Material(
            color: Colors.transparent,
            child: FocusTraversalGroup(
              policy: OrderedTraversalPolicy(),
              child: _frozen
                  ? _frozenFrame(colors, animated)
                  : AnimatedBuilder(
                      animation: _scroll,
                      builder: (context, _) {
                        final offset = _scroll.hasClients
                            ? _scroll.offset
                            : _scroll.initialScrollOffset;
                        return _scene(_TitleFrame(offset), colors, animated);
                      },
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _frozenFrame(_InboxColors colors, bool animated) {
    final offset = math.min(
      widget.initialScrollOffset + widget.frozenAt! * _sampleSpeed,
      _TitleFrame.maxOffset(widget.messages.length),
    );
    final frame = _TitleFrame(offset);
    final glass = !frame.stuck
        ? 0.0
        : (!animated || widget.initialScrollOffset > _glassThreshold)
        ? 1.0
        : _cssEase.transform(
            _unit((offset - _glassThreshold) / (_sampleSpeed * .25)),
          );
    return _scene(frame, colors, animated, sampledGlass: glass);
  }

  Widget _scene(
    _TitleFrame frame,
    _InboxColors colors,
    bool animated, {
    double? sampledGlass,
  }) {
    final content = _contents(frame, colors);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_frozen)
          ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: 0,
              maxHeight: double.infinity,
              child: Transform.translate(
                offset: Offset(0, -frame.offset),
                child: content,
              ),
            ),
          )
        else
          FocusTraversalOrder(
            order: const NumericFocusOrder(1),
            child: Focus(
              focusNode: _listFocus,
              onKeyEvent: _key,
              child: Semantics(
                label: '${widget.title} list',
                container: true,
                explicitChildNodes: true,
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(
                    context,
                  ).copyWith(scrollbars: false, overscroll: false),
                  child: SingleChildScrollView(
                    controller: _scroll,
                    primary: false,
                    physics: const BouncingScrollPhysics(),
                    child: content,
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: _barHeight,
          child: _bar(frame, colors, animated, sampledGlass),
        ),
      ],
    );
  }

  Widget _bar(
    _TitleFrame frame,
    _InboxColors colors,
    bool animated,
    double? sampledGlass,
  ) {
    final glass = sampledGlass ?? (frame.stuck ? 1.0 : 0.0);
    final bar = AnimatedContainer(
      duration: sampledGlass == null && animated
          ? _glassDuration
          : Duration.zero,
      curve: _cssEase,
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: .78 * glass),
        border: Border(
          bottom: BorderSide(
            color: colors.line.withValues(alpha: colors.line.a * glass),
          ),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: ExcludeSemantics(
              child: Center(
                child: Opacity(
                  opacity: frame.smallOpacity,
                  child: Transform.translate(
                    offset: Offset(0, (1 - frame.smallOpacity) * 8),
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.ink,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.155,
                        height: 21 / 15.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 18),
              child: FocusTraversalOrder(
                order: const NumericFocusOrder(0),
                child: TextButton(
                  onPressed: _frozen ? null : (widget.onEdit ?? () {}),
                  style: ButtonStyle(
                    padding: const WidgetStatePropertyAll(EdgeInsets.zero),
                    minimumSize: const WidgetStatePropertyAll(Size(0, 34)),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.standard,
                    foregroundColor: WidgetStatePropertyAll(colors.accent),
                    overlayColor: const WidgetStatePropertyAll(
                      Colors.transparent,
                    ),
                    side: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.focused)
                          ? BorderSide(color: colors.accent, width: 2)
                          : BorderSide.none,
                    ),
                  ),
                  child: Text(
                    'Edit',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      fontFamily: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.fontFamily,
                      letterSpacing: -.145,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    // The reference changes blur immediately and tweens the tint and border.
    return ClipRect(
      child: BackdropFilter(
        enabled: frame.stuck,
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: bar,
      ),
    );
  }

  Widget _contents(_TitleFrame frame, _InboxColors colors) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: _barHeight),
      SizedBox(
        height: _titleHeight,
        child: Semantics(
          header: true,
          label: widget.title,
          excludeSemantics: true,
          child: Opacity(
            opacity: frame.largeOpacity,
            alwaysIncludeSemantics: true,
            child: Transform.scale(
              scale: frame.largeScale,
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.ink,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.28,
                    height: _titleHeight / 32,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      _search(frame, colors),
      const SizedBox(height: _listGap),
      for (final message in widget.messages) _message(message, colors),
      const SizedBox(height: _bottomPadding),
    ],
  );

  Widget _search(_TitleFrame frame, _InboxColors colors) {
    if (frame.searchHeight == 0) return const SizedBox.shrink();
    final available = frame.searchOpacity > 0 && !_frozen;
    return SizedBox(
      height: frame.searchHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minHeight: _searchHeight,
            maxHeight: _searchHeight,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Transform.scale(
                alignment: Alignment.topCenter,
                scaleY: frame.searchScale,
                child: Opacity(
                  opacity: frame.searchOpacity,
                  child: IgnorePointer(
                    ignoring: !available,
                    child: ExcludeFocus(
                      excluding: !available,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.secondary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            spacing: 8,
                            children: [
                              CustomPaint(
                                size: const Size.square(16),
                                painter: _SearchGlyph(colors.muted),
                              ),
                              Expanded(child: _searchInput(colors)),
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
        ),
      ),
    );
  }

  Widget _searchInput(_InboxColors colors) {
    final style = TextStyle(
      color: colors.ink,
      fontSize: 14.5,
      letterSpacing: -.145,
    );
    final hint = style.copyWith(color: colors.placeholder);
    if (_frozen) {
      return Text(widget.searchPlaceholder, style: hint, maxLines: 1);
    }
    final input = Row(
      children: [
        Expanded(
          child: FocusTraversalOrder(
            order: const NumericFocusOrder(2),
            child: Semantics(
              label: widget.searchPlaceholder,
              child: TextField(
                controller: _query,
                focusNode: _searchFocus,
                onChanged: widget.onSearchChanged,
                onEditingComplete: _searchFocus.unfocus,
                textInputAction: TextInputAction.search,
                cursorColor: colors.ink,
                style: style,
                decoration: InputDecoration.collapsed(
                  hintText: widget.searchPlaceholder,
                  hintStyle: hint,
                ),
              ),
            ),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: _query,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : FocusTraversalOrder(
                  order: const NumericFocusOrder(3),
                  child: Tooltip(
                    message: 'Clear search',
                    child: TextButton(
                      onPressed: _clear,
                      style: const ButtonStyle(
                        fixedSize: WidgetStatePropertyAll(Size(22, 24)),
                        minimumSize: WidgetStatePropertyAll(Size.zero),
                        padding: WidgetStatePropertyAll(EdgeInsets.zero),
                        visualDensity: VisualDensity.standard,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: CustomPaint(
                        size: const Size.square(16),
                        painter: _SearchGlyph(
                          colors.dark ? Colors.white : const Color(0xff365b9f),
                          clear: true,
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
    return ListenableBuilder(
      listenable: _searchFocus,
      child: SizedBox(height: 38, child: input),
      builder: (context, child) => Stack(
        clipBehavior: Clip.none,
        children: [
          child!,
          if (_searchFocus.hasFocus)
            Positioned.fill(
              left: -6,
              right: -5,
              top: 3,
              bottom: 3,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: colors.accent, width: 2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _message(CollapsingTitleMail message, _InboxColors colors) => SizedBox(
    height: _rowHeight,
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: message.unread ? colors.accent : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          message.sender,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            height: 19 / 14,
                            letterSpacing: -.14,
                          ),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 100),
                        child: Text(
                          message.time,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.muted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            height: 16 / 11.5,
                            letterSpacing: -.115,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message.subject,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.secondaryInk,
                      fontSize: 13,
                      height: 17 / 13,
                      letterSpacing: -.13,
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

class _InboxColors {
  const _InboxColors(this.dark);
  final bool dark;

  Color get surface => Color(dark ? 0xff13141c : 0xffffffff);
  Color get secondary => Color(dark ? 0xff1a1b25 : 0xfff5f3ef);
  Color get ink => Color(dark ? 0xfff4f0e8 : 0xff16151b);
  Color get secondaryInk => Color(dark ? 0xadf4f0e8 : 0xff57535f);
  Color get muted => Color(dark ? 0x6bf4f0e8 : 0xff8e8a97);
  Color get placeholder => const Color(0xff757575);
  Color get accent => Color(dark ? 0xffb7a4ff : 0xff6a57f2);
  Color get line => Color(dark ? 0x14ffffff : 0x1716151b);
  Color get shadow => Color(dark ? 0xb8000000 : 0x4d281e50);
}

class _SearchGlyph extends CustomPainter {
  const _SearchGlyph(this.color, {this.clear = false});
  final Color color;
  final bool clear;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    if (clear) {
      canvas.drawLine(const Offset(4.5, 4.5), const Offset(11.5, 11.5), stroke);
      canvas.drawLine(const Offset(11.5, 4.5), const Offset(4.5, 11.5), stroke);
    } else {
      canvas.drawCircle(const Offset(7, 7), 5, stroke);
      canvas.drawLine(const Offset(11, 11), const Offset(14.5, 14.5), stroke);
    }
  }

  @override
  bool shouldRepaint(_SearchGlyph oldDelegate) =>
      color != oldDelegate.color || clear != oldDelegate.clear;
}
