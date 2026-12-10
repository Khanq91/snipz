// Lucian UX/UI Prompt #240 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#240
/// Cart drawer with free-shipping bar. Copy this file into another Flutter project.
/// Origin: adapted from Lucian Labs. Deps: Flutter only. Flutter: 3.44.5.
library;

import 'dart:math' as math;
import 'dart:ui' show FontFeature, SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _ease = Cubic(.25, .1, .25, 1);
const _drawerCurve = Cubic(.3, 1, .3, 1);
const _barCurve = Cubic(.3, 1.2, .5, 1);
const _digitCurve = Cubic(.3, 1.25, .5, 1);
const _slideOut = Cubic(.5, 0, .75, 0);
const _foldOut = Cubic(.3, .8, .3, 1);
const _green = Color(0xff10b981);

@immutable
class CartDrawerProduct {
  const CartDrawerProduct({
    required this.id,
    required this.name,
    required this.variant,
    required this.unitPriceCents,
    this.thumbnailColor = const Color(0xffe7e5e4),
  }) : assert(unitPriceCents >= 0);

  final String id;
  final String name;
  final String variant;
  final int unitPriceCents;
  final Color thumbnailColor;
}

@immutable
class CartDrawerLine {
  const CartDrawerLine(this.product, {this.quantity = 1})
    : assert(quantity >= 1 && quantity <= 9);

  final CartDrawerProduct product;
  final int quantity;
}

class CartDrawerWithFreeShippingBar extends StatefulWidget {
  const CartDrawerWithFreeShippingBar({
    super.key,
    required this.product,
    required this.productArtwork,
    this.initialLines = const [],
    this.freeShippingThresholdCents = 10000,
    this.formatAmount,
    this.onCartChanged,
    this.onCheckout,
    this.initiallyOpen = false,
    this.animate = true,
  }) : assert(freeShippingThresholdCents > 0);

  final CartDrawerProduct product;
  final Widget productArtwork;
  final List<CartDrawerLine> initialLines;
  final int freeShippingThresholdCents;
  final String Function(int cents)? formatAmount;
  final ValueChanged<List<CartDrawerLine>>? onCartChanged;
  final ValueChanged<List<CartDrawerLine>>? onCheckout;
  final bool initiallyOpen;
  final bool animate;

  @override
  State<CartDrawerWithFreeShippingBar> createState() =>
      _CartDrawerWithFreeShippingBarState();
}

class _CartDrawerWithFreeShippingBarState
    extends State<CartDrawerWithFreeShippingBar>
    with SingleTickerProviderStateMixin {
  late final _entries = [
    for (final line in widget.initialLines)
      _CartEntry(line.product, line.quantity),
  ];
  late bool _open = widget.initiallyOpen;
  late final _panel = AnimationController(vsync: this, value: _open ? 1 : 0)
    ..addListener(_maybeFocusClose);
  final _addFocus = FocusNode(debugLabel: 'Add to cart');
  final _closeFocus = FocusNode(debugLabel: 'Close cart');
  final _drawerScope = FocusScopeNode(debugLabel: 'Cart drawer');
  bool _waitingToFocus = false;

  bool get _animate =>
      widget.animate && !MediaQuery.disableAnimationsOf(context);

  void _maybeFocusClose() {
    final elapsed = _panel.lastElapsedDuration ?? Duration.zero;
    if (_waitingToFocus &&
        (_panel.value == 1 || elapsed.inMilliseconds >= 300)) {
      _waitingToFocus = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            _open &&
            (!_drawerScope.hasFocus || _drawerScope.hasPrimaryFocus)) {
          _closeFocus.requestFocus();
        }
      });
    }
  }

  void _show(bool open) {
    if (_open == open) return;
    setState(() => _open = open);
    _waitingToFocus = open;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _open != open) return;
      if (open) {
        if (!_drawerScope.hasFocus) _drawerScope.requestScopeFocus();
      } else {
        _addFocus.requestFocus();
      }
    });
    final target = open ? 1.0 : 0.0;
    if (_animate) {
      _panel.animateTo(
        target,
        duration: const Duration(milliseconds: 450),
        curve: _drawerCurve,
      );
    } else {
      _panel.value = target;
    }
  }

  void _snapIfReduced() {
    if (!_animate && _panel.isAnimating) _panel.value = _open ? 1 : 0;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _snapIfReduced();
  }

  @override
  void didUpdateWidget(CartDrawerWithFreeShippingBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _snapIfReduced();
  }

  List<CartDrawerLine> _snapshot() => List.unmodifiable(
    _entries
        .where((entry) => !entry.removed)
        .map(
          (entry) => CartDrawerLine(entry.product, quantity: entry.quantity),
        ),
  );

  void _add() {
    if (_open) return;
    final existing = _entries
        .where(
          (entry) => !entry.removed && entry.product.id == widget.product.id,
        )
        .firstOrNull;
    final changed = existing == null || existing.quantity < 9;
    setState(() {
      if (existing == null) {
        _entries.insert(0, _CartEntry(widget.product, 1)..flash = 1);
      } else {
        if (changed) existing.quantity++;
        existing.flash++;
      }
    });
    _show(true);
    if (changed) widget.onCartChanged?.call(_snapshot());
  }

  void _quantity(_CartEntry entry, int delta) {
    final quantity = entry.quantity + delta;
    if (entry.removed || quantity < 1 || quantity > 9) return;
    setState(() => entry.quantity = quantity);
    widget.onCartChanged?.call(_snapshot());
  }

  void _remove(_CartEntry entry, bool wasFocused) {
    if (entry.removed) return;
    setState(() {
      entry.removed = true;
      if (!_animate) _entries.remove(entry);
    });
    if (wasFocused) _closeFocus.requestFocus();
    widget.onCartChanged?.call(_snapshot());
  }

  @override
  void dispose() {
    _panel.dispose();
    _addFocus.dispose();
    _closeFocus.dispose();
    _drawerScope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _CartPalette(
      Theme.of(context).brightness == Brightness.dark,
    );
    final format = widget.formatAmount ?? _usd;
    final animate = _animate;
    final active = _entries.where((entry) => !entry.removed);
    final count = active.fold(0, (sum, entry) => sum + entry.quantity);
    final subtotal = active.fold(
      0,
      (sum, entry) => sum + entry.product.unitPriceCents * entry.quantity,
    );
    final backdrop = GestureDetector(
      excludeFromSemantics: true,
      onTap: () => _show(false),
      child: const ColoredBox(color: Color(0x660a0a14)),
    );
    const radius = BorderRadius.all(Radius.circular(32));
    return SizedBox(
      width: 300,
      height: 480,
      child: DefaultTextStyle(
        style: Theme.of(
          context,
        ).textTheme.bodyMedium!.copyWith(color: palette.ink),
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
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                fit: StackFit.expand,
                children: [
                  ExcludeSemantics(
                    excluding: _open,
                    child: ExcludeFocus(
                      excluding: _open,
                      child: IgnorePointer(
                        ignoring: _open,
                        child: _productPage(
                          palette,
                          format,
                          box.maxHeight,
                          animate,
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    ignoring: !_open,
                    child: animate
                        ? AnimatedOpacity(
                            duration: const Duration(milliseconds: 350),
                            opacity: _open ? 1 : 0,
                            curve: _ease,
                            child: backdrop,
                          )
                        : Opacity(opacity: _open ? 1 : 0, child: backdrop),
                  ),
                  Positioned(
                    top: 0,
                    bottom: 0,
                    right: 0,
                    width: math.min(268, box.maxWidth),
                    child: AnimatedBuilder(
                      animation: _panel,
                      builder: (context, child) => FractionalTranslation(
                        translation: Offset(1.05 * (1 - _panel.value), 0),
                        child: child,
                      ),
                      child: _drawer(palette, format, animate, count, subtotal),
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

  Widget _productPage(
    _CartPalette palette,
    String Function(int) format,
    double height,
    bool animate,
  ) => Stack(
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            height: math.min(270, height * .5625),
            child: widget.productArtwork,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _type(17, FontWeight.w900, palette.ink, 22),
                ),
                const SizedBox(height: 4),
                Text(
                  format(widget.product.unitPriceCents),
                  style: _type(15, FontWeight.w800, palette.muted, 20),
                ),
              ],
            ),
          ),
        ],
      ),
      Positioned(
        left: 20,
        right: 20,
        bottom: 24,
        height: 48,
        child: _CartButton(
          label: 'Add to cart',
          focusNode: _addFocus,
          radius: 14,
          color: palette.ink,
          accent: palette.accent,
          pressScale: animate,
          onPressed: _add,
          child: Text(
            'Add to cart',
            style: _type(13.5, FontWeight.w800, palette.surface, 18),
          ),
        ),
      ),
    ],
  );

  Widget _drawer(
    _CartPalette palette,
    String Function(int) format,
    bool animate,
    int count,
    int subtotal,
  ) {
    const radius = BorderRadius.horizontal(left: Radius.circular(24));
    return ExcludeSemantics(
      excluding: !_open,
      child: ExcludeFocus(
        excluding: !_open,
        child: IgnorePointer(
          ignoring: !_open,
          child: FocusScope(
            node: _drawerScope,
            onKeyEvent: (_, event) {
              if (_open &&
                  event is KeyDownEvent &&
                  event.logicalKey == LogicalKeyboardKey.escape) {
                _show(false);
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: Semantics(
              container: true,
              role: SemanticsRole.dialog,
              label: 'Cart',
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: radius,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x59000000),
                      offset: Offset(-20, 0),
                      blurRadius: 40,
                      spreadRadius: -20,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(palette, count),
                    _ShippingProgress(
                      palette: palette,
                      subtotal: subtotal,
                      threshold: widget.freeShippingThresholdCents,
                      format: format,
                      animate: animate,
                    ),
                    Expanded(
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(
                          context,
                        ).copyWith(scrollbars: false),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Column(
                            children: [
                              for (final entry in _entries)
                                _CartRow(
                                  key: ObjectKey(entry),
                                  line: CartDrawerLine(
                                    entry.product,
                                    quantity: entry.quantity,
                                  ),
                                  flash: entry.flash,
                                  removed: entry.removed,
                                  animate: animate,
                                  palette: palette,
                                  extendedPrice: format(
                                    entry.product.unitPriceCents *
                                        entry.quantity,
                                  ),
                                  decrease: () => _quantity(entry, -1),
                                  increase: () => _quantity(entry, 1),
                                  remove: (focused) => _remove(entry, focused),
                                  onDismissed: () =>
                                      setState(() => _entries.remove(entry)),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    _footer(palette, format(subtotal), animate),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(_CartPalette palette, int count) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 22, 14, 10),
    child: Row(
      children: [
        Text('Cart', style: _type(16, FontWeight.w900, palette.ink, 20)),
        const SizedBox(width: 6),
        Container(
          height: 18,
          constraints: const BoxConstraints(minWidth: 18),
          padding: const EdgeInsets.symmetric(horizontal: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.accent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            '$count',
            style: _type(10, FontWeight.w800, palette.accentInk, 13),
          ),
        ),
        const Spacer(),
        SizedBox.square(
          dimension: 30,
          child: _CartButton(
            label: 'Close cart',
            color: palette.surface2,
            accent: palette.accent,
            radius: 15,
            focusNode: _closeFocus,
            onPressed: () => _show(false),
            child: CustomPaint(
              size: const Size.square(11),
              painter: _CartIcon(palette.muted, close: true),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _footer(_CartPalette palette, String subtotal, bool animate) =>
      DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: palette.line)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 24,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        'Subtotal',
                        style: _type(11, FontWeight.w700, palette.muted, 14),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _RollingSubtotal(
                            subtotal,
                            palette.ink,
                            animate,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 44,
                child: _CartButton(
                  label: 'Checkout',
                  color: palette.accent,
                  accent: palette.accent,
                  radius: 12,
                  onPressed: () => widget.onCheckout?.call(_snapshot()),
                  child: Text(
                    'Checkout',
                    style: _type(13, FontWeight.w800, palette.accentInk, 17),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _CartEntry {
  _CartEntry(this.product, this.quantity);

  final CartDrawerProduct product;
  int quantity;
  int flash = 0;
  bool removed = false;
}

class _ShippingProgress extends StatelessWidget {
  const _ShippingProgress({
    required this.palette,
    required this.subtotal,
    required this.threshold,
    required this.format,
    required this.animate,
  });

  final _CartPalette palette;
  final int subtotal;
  final int threshold;
  final String Function(int) format;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final unlocked = subtotal >= threshold;
    final messageStyle = _type(
      10.5,
      FontWeight.w700,
      unlocked ? palette.shippingInk : palette.muted,
      14,
    );
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 2, 18, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: unlocked ? _green.withValues(alpha: .14) : palette.surface2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            liveRegion: true,
            child: Text.rich(
              unlocked
                  ? const TextSpan(text: 'You’ve unlocked free shipping!')
                  : TextSpan(
                      children: [
                        TextSpan(
                          text: format(threshold - subtotal),
                          style: TextStyle(
                            color: palette.ink,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const TextSpan(text: ' more for free shipping'),
                      ],
                    ),
              style: messageStyle,
            ),
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: ColoredBox(
              color: palette.surface3,
              child: SizedBox(
                height: 6,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: math.min(1, subtotal / threshold)),
                  duration: Duration(milliseconds: animate ? 600 : 0),
                  curve: _barCurve,
                  builder: (context, fraction, child) => FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: fraction.clamp(0, 1),
                    child: child,
                  ),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: animate ? 300 : 0),
                    curve: _ease,
                    decoration: BoxDecoration(
                      color: unlocked ? _green : palette.accent,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartRow extends StatefulWidget {
  const _CartRow({
    super.key,
    required this.line,
    required this.flash,
    required this.removed,
    required this.animate,
    required this.palette,
    required this.extendedPrice,
    required this.decrease,
    required this.increase,
    required this.remove,
    required this.onDismissed,
  });

  final CartDrawerLine line;
  final int flash;
  final bool removed;
  final bool animate;
  final _CartPalette palette;
  final String extendedPrice;
  final VoidCallback decrease;
  final VoidCallback increase;
  final ValueChanged<bool> remove;
  final VoidCallback onDismissed;

  @override
  State<_CartRow> createState() => _CartRowState();
}

class _CartRowState extends State<_CartRow> with TickerProviderStateMixin {
  late final _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
    value: 1,
  );
  late final _exit =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 600),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onDismissed();
      });
  late final _motion = Listenable.merge([_flash, _exit]);
  final _removeFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.animate && widget.flash > 0 && !widget.removed) {
      _flash.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(_CartRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate) {
      if (widget.removed && !oldWidget.removed) _exit.forward();
      if (!widget.removed && widget.flash != oldWidget.flash) {
        _flash.forward(from: 0);
      }
    } else {
      _flash.value = 1;
      if (widget.removed) {
        _exit.stop();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onDismissed();
        });
      }
    }
  }

  @override
  void dispose() {
    _exit.dispose();
    _flash.dispose();
    _removeFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    return ExcludeSemantics(
      excluding: widget.removed,
      child: ExcludeFocus(
        excluding: widget.removed,
        child: IgnorePointer(
          ignoring: widget.removed,
          child: AnimatedBuilder(
            animation: _motion,
            builder: (context, child) {
              if (widget.removed && !widget.animate) {
                return const SizedBox.shrink();
              }
              final ms = _exit.value * 600;
              final fade = 1 - _ease.transform((ms / 250).clamp(0, 1));
              final fold = _foldOut.transform(((ms - 150) / 400).clamp(0, 1));
              final slide = _slideOut.transform((ms / 300).clamp(0, 1));
              final flash = _flash.value;
              final tint = flash < .2
                  ? _ease.transform(flash / .2)
                  : 1 - _ease.transform((flash - .2) / .8);
              return ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: 1 - fold,
                  child: Opacity(
                    opacity: fade,
                    child: FractionalTranslation(
                      translation: Offset(1.1 * slide, 0),
                      child: ColoredBox(
                        color: palette.accent.withValues(alpha: .12 * tint),
                        child: child!,
                      ),
                    ),
                  ),
                ),
              );
            },
            child: _contents(palette),
          ),
        ),
      ),
    );
  }

  Widget _contents(_CartPalette palette) {
    final product = widget.line.product;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: palette.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 10, 6, 11),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: LinearGradient(
                  begin: const Alignment(-.54, -1),
                  end: const Alignment(.54, 1),
                  colors: [
                    product.thumbnailColor,
                    Color.lerp(product.thumbnailColor, Colors.black, .30)!,
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _type(12, FontWeight.w800, palette.ink, 16),
                  ),
                  Text(
                    product.variant,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _type(9.5, FontWeight.w600, palette.faint, 12),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: palette.line),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _step(
                          '−',
                          'Decrease quantity',
                          widget.decrease,
                          palette,
                        ),
                        SizedBox(
                          width: 16,
                          child: Text(
                            '${widget.line.quantity}',
                            textAlign: TextAlign.center,
                            style: _type(
                              11,
                              FontWeight.w800,
                              palette.ink,
                              14,
                              tabular: true,
                            ),
                          ),
                        ),
                        _step(
                          '+',
                          'Increase quantity',
                          widget.increase,
                          palette,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  widget.extendedPrice,
                  style: _type(
                    11.5,
                    FontWeight.w800,
                    palette.ink,
                    15,
                    tabular: true,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox.square(
                  dimension: 22,
                  child: _CartButton(
                    label: '${product.name} remove',
                    radius: 6,
                    accent: palette.accent,
                    hoverColor: palette.surface2,
                    focusNode: _removeFocus,
                    onPressed: () => widget.remove(_removeFocus.hasFocus),
                    hoverChild: const CustomPaint(
                      size: Size.square(12),
                      painter: _CartIcon(Color(0xffe11d48)),
                    ),
                    child: CustomPaint(
                      size: const Size.square(12),
                      painter: _CartIcon(palette.faint),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _step(
    String text,
    String label,
    VoidCallback callback,
    _CartPalette palette,
  ) => SizedBox.square(
    dimension: 24,
    child: _CartButton(
      label: label,
      radius: 3,
      accent: palette.accent,
      onPressed: callback,
      child: Text(text, style: _type(14, FontWeight.w700, palette.muted, 14)),
    ),
  );
}

class _RollingSubtotal extends StatelessWidget {
  const _RollingSubtotal(this.value, this.ink, this.animate);

  final String value;
  final Color ink;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final style = _type(18, FontWeight.w900, ink, 21.6, tabular: true);
    final height = MediaQuery.textScalerOf(context).scale(18) * 1.2;
    return Semantics(
      label: value,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final character in value.split(''))
            if (int.tryParse(character) case final int digit)
              TweenAnimationBuilder<double>(
                tween: Tween(end: digit.toDouble()),
                duration: Duration(milliseconds: animate ? 450 : 0),
                curve: _digitCurve,
                builder: (context, offset, child) => SizedBox(
                  height: height,
                  child: ClipRect(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Opacity(opacity: 0, child: Text('0', style: style)),
                        Positioned(
                          top: -height * offset,
                          left: 0,
                          right: 0,
                          child: child!,
                        ),
                      ],
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    for (var number = 0; number < 10; number++)
                      SizedBox(
                        height: height,
                        child: Center(child: Text('$number', style: style)),
                      ),
                  ],
                ),
              )
            else
              Text(character, style: style),
        ],
      ),
    );
  }
}

class _CartButton extends StatefulWidget {
  const _CartButton({
    required this.label,
    required this.radius,
    required this.accent,
    required this.onPressed,
    required this.child,
    this.focusNode,
    this.color = Colors.transparent,
    this.hoverColor,
    this.hoverChild,
    this.pressScale = false,
  });

  final String label;
  final double radius;
  final Color accent;
  final Color color;
  final Color? hoverColor;
  final Widget child;
  final Widget? hoverChild;
  final FocusNode? focusNode;
  final VoidCallback onPressed;
  final bool pressScale;

  @override
  State<_CartButton> createState() => _CartButtonState();
}

class _CartButtonState extends State<_CartButton> {
  bool _focused = false;
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final face = Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: _hovered ? widget.hoverColor ?? widget.color : widget.color,
            borderRadius: BorderRadius.circular(widget.radius),
          ),
          child: Center(
            child: _hovered ? widget.hoverChild ?? widget.child : widget.child,
          ),
        ),
        if (_focused)
          Positioned(
            left: -4,
            right: -4,
            top: -4,
            bottom: -4,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(width: 2, color: widget.accent),
                  borderRadius: BorderRadius.circular(widget.radius + 4),
                ),
              ),
            ),
          ),
      ],
    );
    return FocusableActionDetector(
      focusNode: widget.focusNode,
      mouseCursor: SystemMouseCursors.click,
      onShowFocusHighlight: (focused) => setState(() => _focused = focused),
      onShowHoverHighlight: widget.hoverColor == null
          ? null
          : (hovered) => setState(() => _hovered = hovered),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) => widget.onPressed(),
        ),
      },
      child: Semantics(
        button: true,
        label: widget.label,
        onTap: widget.onPressed,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapDown: widget.pressScale
              ? (_) => setState(() => _pressed = true)
              : null,
          onTapUp: widget.pressScale
              ? (_) => setState(() => _pressed = false)
              : null,
          onTapCancel: widget.pressScale
              ? () => setState(() => _pressed = false)
              : null,
          onTap: widget.onPressed,
          child: widget.pressScale
              ? AnimatedScale(
                  duration: const Duration(milliseconds: 150),
                  curve: _ease,
                  scale: _pressed ? .98 : 1,
                  child: face,
                )
              : face,
        ),
      ),
    );
  }
}

class _CartIcon extends CustomPainter {
  const _CartIcon(this.color, {this.close = false});

  final Color color;
  final bool close;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke;
    if (close) {
      canvas.drawPath(
        Path()
          ..moveTo(2, 2)
          ..lineTo(9, 9)
          ..moveTo(9, 2)
          ..lineTo(2, 9),
        paint
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(2.5, 3.5)
          ..lineTo(9.5, 3.5)
          ..moveTo(4.8, 3.5)
          ..lineTo(4.8, 2.3)
          ..lineTo(7.2, 2.3)
          ..lineTo(7.2, 3.5)
          ..moveTo(3.5, 3.5)
          ..lineTo(4, 9.7)
          ..lineTo(8, 9.7)
          ..lineTo(8.5, 3.5),
        paint
          ..strokeWidth = 1.3
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_CartIcon old) => color != old.color || close != old.close;
}

class _CartPalette {
  const _CartPalette(this.dark);

  final bool dark;
  Color get surface => dark ? const Color(0xff13141c) : Colors.white;
  Color get surface2 =>
      dark ? const Color(0xff1a1b25) : const Color(0xfff5f3ef);
  Color get surface3 =>
      dark ? const Color(0xff252632) : const Color(0xffeae7e1);
  Color get ink => dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
  Color get muted => dark ? const Color(0xadf4f0e8) : const Color(0xff57535f);
  Color get faint => dark ? const Color(0x6bf4f0e8) : const Color(0xff8e8a97);
  Color get line => dark ? const Color(0x14ffffff) : const Color(0x1716151b);
  Color get accent => dark ? const Color(0xffb7a4ff) : const Color(0xff6a57f2);
  Color get accentInk => dark ? const Color(0xff0b0c12) : Colors.white;
  Color get shippingInk =>
      dark ? const Color(0xff6ee7b7) : const Color(0xff047857);
}

TextStyle _type(
  double size,
  FontWeight weight,
  Color color,
  double line, {
  bool tabular = false,
}) => TextStyle(
  fontSize: size,
  height: line / size,
  fontWeight: weight,
  color: color,
  letterSpacing: -.01 * size,
  fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
);

String _usd(int cents) {
  final whole = (cents ~/ 100).toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  final fraction = cents % 100;
  return fraction == 0
      ? '\$$whole'
      : '\$$whole.${fraction.toString().padLeft(2, '0')}';
}
