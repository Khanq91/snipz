// Lucian UX/UI Prompt #066 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#066
/// Social sign-in buttons. Copy this file into another Flutter project.
/// Origin: adapted from Lucian Labs. Deps: Flutter only. Flutter: 3.44.5.
library;

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

enum SocialSignInProvider {
  kakao('Kakao'),
  google('Google'),
  apple('Apple');

  const SocialSignInProvider(this.label);
  final String label;
}

class SocialSignInAccount {
  const SocialSignInAccount({required this.name, required this.email});

  final String name;
  final String email;
}

class SocialSignInButtons extends StatefulWidget {
  const SocialSignInButtons({
    super.key,
    required this.onConnect,
    required this.onEmail,
    this.lastUsedProvider,
    this.initialConnection,
    this.title = 'Ready to start?',
    this.subtitle = 'Use an account you already have',
    this.animate = true,
    this.frozenAt,
  });

  final Future<SocialSignInAccount?> Function(SocialSignInProvider) onConnect;
  final VoidCallback onEmail;
  final SocialSignInProvider? lastUsedProvider;
  final (SocialSignInProvider, SocialSignInAccount)? initialConnection;
  final String title;
  final String subtitle;
  final bool animate;

  /// Samples a stationary connecting spinner at this elapsed time in seconds.
  final double? frozenAt;

  @override
  State<SocialSignInButtons> createState() => _SocialSignInButtonsState();
}

const _ease = Cubic(.2, .8, .2, 1);
const _spring = Cubic(.34, 1.45, .64, 1);
const _foldDuration = Duration(milliseconds: 530); // 450 + 80 ms
const _turnDuration = Duration(milliseconds: 700);

typedef _RowFrame = ({
  double extent,
  double gap,
  double opacity,
  double height,
  double radius,
  double statusWidth,
  double check,
});

class _SocialSignInButtonsState extends State<SocialSignInButtons>
    with TickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: _foldDuration,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );
  late final _spinner = AnimationController(
    vsync: this,
    duration: _turnDuration,
  );
  final _firstProvider = FocusNode(debugLabel: 'Kakao');
  late SocialSignInProvider? _provider = widget.initialConnection?.$1;
  late SocialSignInAccount? _account = widget.initialConnection?.$2;
  late String _message = _account == null ? '' : _connectedMessage;
  late List<_RowFrame> _fromRows = _targetRows();
  late double _fromEmail = _provider == null ? 1 : 0;
  late double _fromBackOpacity = _account == null ? 0 : 1;
  late double _fromBackOffset = _account == null ? 12 : 0;
  bool _reduce = false;

  bool get _animate => widget.animate && !_reduce;
  bool get _connecting => _provider != null && _account == null;
  String get _connectedMessage => '${_provider!.label} account connected';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    _syncMotion();
  }

  @override
  void didUpdateWidget(covariant SocialSignInButtons oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncMotion();
  }

  void _syncMotion() {
    if (!_animate) _motion.value = 1;
    if (_animate && _connecting && widget.frozenAt == null) {
      if (!_spinner.isAnimating) _spinner.repeat();
    } else {
      _spinner.reset();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    _spinner.dispose();
    _firstProvider.dispose();
    super.dispose();
  }

  List<_RowFrame> _targetRows() => [
    for (final provider in SocialSignInProvider.values) _targetRow(provider),
  ];

  _RowFrame _targetRow(SocialSignInProvider provider) {
    final picked = provider == _provider;
    final folded = _provider != null && !picked;
    final connected = picked && _account != null;
    return (
      extent: folded ? 4 : (connected ? 76 : 58),
      gap: folded ? 0 : 10,
      opacity: folded ? 0 : 1,
      height: connected ? 72 : 54,
      radius: connected ? 20 : 16,
      statusWidth: picked ? 22 : 0,
      check: connected ? 1 : 0,
    );
  }

  double _sample(
    double from,
    double to,
    int duration,
    Curve curve, {
    int delay = 0,
  }) {
    if (!_animate || _motion.isCompleted || from == to) return to;
    final ms = _motion.value * _foldDuration.inMilliseconds;
    final t = ((ms - delay) / duration).clamp(0.0, 1.0);
    return lerpDouble(from, to, curve.transform(t))!;
  }

  _RowFrame _rowFrame(SocialSignInProvider provider) {
    final to = _targetRow(provider);
    final from = _fromRows[provider.index];
    // The CSS applies the index delay only while the row has the gone class.
    final delay = to.opacity == 0 ? provider.index * 40 : 0;
    return (
      extent: _sample(from.extent, to.extent, 450, _ease, delay: delay),
      gap: _sample(from.gap, to.gap, 450, _ease, delay: delay),
      opacity: _sample(
        from.opacity,
        to.opacity,
        300,
        Curves.ease,
        delay: delay,
      ),
      height: _sample(from.height, to.height, 450, _ease),
      radius: _sample(from.radius, to.radius, 450, Curves.ease),
      statusWidth: _sample(from.statusWidth, to.statusWidth, 300, Curves.ease),
      check: _sample(from.check, to.check, 400, _ease),
    );
  }

  double get _emailOpacity =>
      _sample(_fromEmail, _provider == null ? 1 : 0, 300, Curves.ease);
  double get _backOpacity =>
      _sample(_fromBackOpacity, _account == null ? 0 : 1, 300, Curves.ease);
  double get _backOffset =>
      _sample(_fromBackOffset, _account == null ? 12 : 0, 400, _spring);

  void _transition(
    SocialSignInProvider? provider,
    SocialSignInAccount? account,
    String message,
  ) {
    _fromRows = [
      for (final provider in SocialSignInProvider.values) _rowFrame(provider),
    ];
    _fromEmail = _emailOpacity;
    _fromBackOpacity = _backOpacity;
    _fromBackOffset = _backOffset;
    setState(() {
      _provider = provider;
      _account = account;
      _message = message;
    });
    if (_animate) _motion.forward(from: 0);
    _syncMotion();
  }

  Future<void> _connect(SocialSignInProvider provider) async {
    if (_provider != null) return;
    _transition(provider, null, 'Opening ${provider.label}…');
    final minimum = Future<void>.delayed(
      Duration(milliseconds: _reduce ? 300 : 1500),
    );
    SocialSignInAccount? account;
    try {
      account = await widget.onConnect(provider);
    } catch (_) {
      // A failed authentication restores the available methods.
    }
    await minimum;
    if (!mounted) return;
    if (account == null) {
      _transition(null, null, 'Could not connect to ${provider.label}');
    } else {
      _transition(provider, account, '${provider.label} account connected');
    }
  }

  void _reset() {
    _transition(null, null, '');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _provider == null) _firstProvider.requestFocus();
    });
  }

  void _openEmail() {
    setState(() => _message = 'Taking you to the email screen');
    widget.onEmail();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _SocialColors(
      Theme.of(context).brightness == Brightness.dark,
    );
    final cardRadius = BorderRadius.circular(30);
    return SizedBox(
      width: 340,
      height: 420,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: cardRadius,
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
          borderRadius: cardRadius,
          child: AnimatedBuilder(
            animation: _motion,
            builder: (context, _) {
              final frames = [
                for (final provider in SocialSignInProvider.values)
                  _rowFrame(provider),
              ];
              final listHeight = frames.fold<double>(
                0,
                (height, frame) => height + frame.extent + frame.gap,
              );
              final emailTop =
                  103 + listHeight + 8 + 16 + 14 + (_message.isEmpty ? 0 : 46);
              return Stack(
                children: [
                  Positioned(
                    left: 24,
                    right: 24,
                    top: 28,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 31,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Semantics(
                              header: true,
                              child: _label(
                                widget.title,
                                colors.ink,
                                23,
                                FontWeight.w900,
                                spacing: -1.035,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 18,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: _label(
                              widget.subtitle,
                              colors.muted,
                              13.5,
                              FontWeight.w400,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        for (final provider in SocialSignInProvider.values)
                          _providerRow(
                            provider,
                            frames[provider.index],
                            colors,
                          ),
                        if (_message.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 20,
                            child: Center(
                              child: Semantics(
                                liveRegion: true,
                                child: _label(
                                  _message,
                                  colors.muted,
                                  13.5,
                                  FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                        const SizedBox(height: 8),
                        Opacity(
                          opacity: _emailOpacity,
                          child: ExcludeSemantics(
                            excluding: _provider != null,
                            child: SizedBox(
                              height: 16,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: ColoredBox(
                                      color: colors.divider,
                                      child: const SizedBox(height: 1),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  _label(
                                    'or',
                                    colors.muted,
                                    12,
                                    FontWeight.w700,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ColoredBox(
                                      color: colors.divider,
                                      child: const SizedBox(height: 1),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Opacity(
                          opacity: _emailOpacity,
                          child: SizedBox(
                            height: (396 - emailTop).clamp(22.0, 50.0),
                            child: _SocialButton(
                              available: _provider == null,
                              onTap: _openEmail,
                              accent: colors.accent,
                              radius: 15,
                              background: colors.softSurface,
                              child: Center(
                                child: _label(
                                  'Continue with email',
                                  colors.ink,
                                  14.5,
                                  FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 24,
                    height: 46,
                    child: Transform.translate(
                      offset: Offset(0, _backOffset),
                      child: Opacity(
                        opacity: _backOpacity,
                        child: _SocialButton(
                          available: _account != null,
                          onTap: _reset,
                          accent: colors.accent,
                          radius: 15,
                          border: colors.divider,
                          child: Center(
                            child: _label(
                              'Use another method',
                              colors.secondary,
                              14,
                              FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _providerRow(
    SocialSignInProvider provider,
    _RowFrame frame,
    _SocialColors colors,
  ) {
    final picked = _provider == provider;
    final account = picked ? _account : null;
    final (background, foreground) = switch (provider) {
      SocialSignInProvider.kakao => (
        const Color(0xfffee500),
        const Color(0xff191600),
      ),
      SocialSignInProvider.google => (colors.surface, colors.ink),
      SocialSignInProvider.apple => (colors.ink, colors.page),
    };
    final detail =
        account?.email ??
        (provider == widget.lastUsedProvider ? 'Last used' : null);
    return Padding(
      padding: EdgeInsets.only(bottom: frame.gap),
      child: SizedBox(
        height: frame.extent,
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minHeight: frame.height + 4,
            maxHeight: frame.height + 4,
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Opacity(
                opacity: frame.opacity,
                child: _SocialButton(
                  available: _provider == null || picked,
                  animatePress: _animate,
                  focusNode: provider == SocialSignInProvider.kakao
                      ? _firstProvider
                      : null,
                  onTap: () => _connect(provider),
                  accent: colors.accent,
                  radius: frame.radius,
                  background: background,
                  border: provider == SocialSignInProvider.google
                      ? colors.divider
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        ExcludeSemantics(
                          child: SizedBox.square(
                            dimension: 24,
                            child: Center(
                              child: CustomPaint(
                                size: const Size.square(22),
                                painter: _ProviderLogo(provider, foreground),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label(
                                account == null
                                    ? 'Continue with ${provider.label}'
                                    : 'Continue as ${account.name}',
                                foreground,
                                15,
                                FontWeight.w700,
                              ),
                              if (detail != null)
                                _label(
                                  detail,
                                  foreground.withValues(alpha: .7),
                                  12,
                                  FontWeight.w600,
                                ),
                            ],
                          ),
                        ),
                        if (frame.statusWidth > 0)
                          Padding(
                            padding: EdgeInsets.only(
                              left: frame.statusWidth * 12 / 22,
                            ),
                            child: ClipRect(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                widthFactor: frame.statusWidth / 22,
                                child: AnimatedBuilder(
                                  animation: _spinner,
                                  builder: (context, _) => CustomPaint(
                                    size: const Size.square(22),
                                    painter: _ProviderStatus(
                                      color: foreground,
                                      spin: picked && _connecting,
                                      angle: _spinnerAngle,
                                      check: frame.check,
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
              ),
            ),
          ),
        ),
      ),
    );
  }

  double get _spinnerAngle {
    if (!_animate) return 0;
    final frozen = widget.frozenAt;
    final turns = frozen == null ? _spinner.value : (frozen / .7) % 1;
    return turns * 2 * math.pi;
  }
}

Widget _label(
  String text,
  Color color,
  double size,
  FontWeight weight, {
  double? spacing,
}) => Text(
  text,
  maxLines: 1,
  overflow: TextOverflow.ellipsis,
  style: TextStyle(
    color: color,
    fontSize: size,
    fontWeight: weight,
    height: 1.25,
    letterSpacing: spacing ?? -.01 * size,
    decoration: TextDecoration.none,
  ),
);

class _SocialColors {
  const _SocialColors(this.dark);
  final bool dark;

  Color get page => dark ? const Color(0xff07080d) : const Color(0xfff4f2ee);
  Color get surface => dark ? const Color(0xff13141c) : Colors.white;
  Color get softSurface =>
      dark ? const Color(0xff1a1b25) : const Color(0xfff5f3ef);
  Color get ink => dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
  Color get secondary =>
      dark ? ink.withValues(alpha: .68) : const Color(0xff57535f);
  Color get muted =>
      dark ? ink.withValues(alpha: .42) : const Color(0xff8e8a97);
  Color get line =>
      (dark ? Colors.white : ink).withValues(alpha: dark ? .08 : .09);
  Color get divider =>
      (dark ? Colors.white : ink).withValues(alpha: dark ? .16 : .17);
  Color get accent => dark ? const Color(0xffb7a4ff) : const Color(0xff6a57f2);
  Color get shadow => dark ? const Color(0xb8000000) : const Color(0x4d281e50);
}

class _SocialButton extends StatefulWidget {
  const _SocialButton({
    required this.available,
    required this.onTap,
    required this.accent,
    required this.radius,
    required this.child,
    this.background,
    this.border,
    this.focusNode,
    this.animatePress = false,
  });

  final bool available;
  final VoidCallback onTap;
  final Color accent;
  final double radius;
  final Widget child;
  final Color? background;
  final Color? border;
  final FocusNode? focusNode;
  final bool animatePress;

  @override
  State<_SocialButton> createState() => _SocialButtonState();
}

class _SocialButtonState extends State<_SocialButton> {
  bool _hover = false;
  bool _press = false;
  bool _showFocus = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.available;
    final showFocus = enabled && _showFocus;
    final duration = Duration(milliseconds: widget.animatePress ? 300 : 0);
    final control = ExcludeSemantics(
      excluding: !enabled,
      child: Semantics(
        button: true,
        onTap: enabled ? widget.onTap : null,
        child: FocusableActionDetector(
          enabled: enabled,
          focusNode: widget.focusNode,
          mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
          onShowFocusHighlight: (value) => setState(() => _showFocus = value),
          onShowHoverHighlight: (value) => setState(() => _hover = value),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => widget.onTap(),
            ),
            ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
              onInvoke: (_) => widget.onTap(),
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: widget.onTap,
            onTapDown: (_) => setState(() => _press = true),
            onTapUp: (_) => setState(() => _press = false),
            onTapCancel: () => setState(() => _press = false),
            child: AnimatedScale(
              duration: duration,
              curve: _spring,
              scale: widget.animatePress && _press && enabled ? .98 : 1,
              child: TweenAnimationBuilder<double>(
                duration: duration,
                curve: _spring,
                tween: Tween(
                  end: widget.animatePress && _hover && !_press && enabled
                      ? -1
                      : 0,
                ),
                builder: (context, y, child) =>
                    Transform.translate(offset: Offset(0, y), child: child),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: widget.background,
                    borderRadius: BorderRadius.circular(widget.radius),
                    border: widget.border == null
                        ? null
                        : Border.all(color: widget.border!, width: 1.5),
                  ),
                  position: DecorationPosition.background,
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: showFocus
                        ? BoxDecoration(
                            border: Border.all(
                              color: widget.accent,
                              width: 2,
                              strokeAlign: BorderSide.strokeAlignOutside,
                            ),
                            borderRadius: BorderRadius.circular(widget.radius),
                          )
                        : const BoxDecoration(),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return IgnorePointer(ignoring: !enabled, child: control);
  }
}

class _ProviderStatus extends CustomPainter {
  const _ProviderStatus({
    required this.color,
    required this.spin,
    required this.angle,
    required this.check,
  });

  final Color color;
  final bool spin;
  final double angle;
  final double check;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke;
    if (spin) {
      paint.strokeWidth = 2.5;
      canvas.drawArc(
        const Rect.fromLTWH(1.25, 1.25, 19.5, 19.5),
        math.pi / 4 + angle,
        3 * math.pi / 2,
        false,
        paint,
      );
    }
    if (check > 0) {
      paint
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final path = Path()
        ..moveTo(5, 11.5)
        ..lineTo(9, 15.5)
        ..lineTo(17, 7);
      final metric = path.computeMetrics().first;
      canvas.drawPath(
        metric.extractPath(0, math.min(metric.length, 22 * check)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ProviderStatus oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.spin != spin ||
      oldDelegate.angle != angle ||
      oldDelegate.check != check;
}

class _ProviderLogo extends CustomPainter {
  const _ProviderLogo(this.provider, this.color);

  final SocialSignInProvider provider;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    void fill(Path path, Color color) =>
        canvas.drawPath(path, Paint()..color = color);

    switch (provider) {
      case SocialSignInProvider.kakao:
        fill(
          Path()
            ..moveTo(12, 4)
            ..cubicTo(7, 4, 3, 7.1, 3, 11)
            ..relativeCubicTo(0, 2.5, 1.7, 4.7, 4.2, 6)
            ..relativeLineTo(-1, 3.6)
            ..relativeCubicTo(-.1, .3, .3, .6, .6, .4)
            ..relativeLineTo(4.2, -2.8)
            ..relativeCubicTo(.3, 0, .7, .1, 1, .1)
            ..relativeCubicTo(5, 0, 9, -3.1, 9, -7)
            ..cubicTo(21, 7.4, 17, 4, 12, 4)
            ..close(),
          color,
        );
      case SocialSignInProvider.google:
        fill(
          Path()
            ..moveTo(21.6, 12.2)
            ..relativeCubicTo(0, -.7, -.1, -1.3, -.2, -1.9)
            ..lineTo(12, 10.3)
            ..relativeLineTo(0, 3.7)
            ..relativeLineTo(5.4, 0)
            ..relativeArcToPoint(
              const Offset(-2, 3),
              radius: const Radius.circular(4.6),
            )
            ..relativeLineTo(0, 2.5)
            ..relativeLineTo(3.2, 0)
            ..relativeCubicTo(1.9, -1.7, 3, -4.3, 3, -7.3)
            ..close(),
          const Color(0xff4285f4),
        );
        fill(
          Path()
            ..moveTo(12, 22)
            ..relativeCubicTo(2.7, 0, 5, -.9, 6.6, -2.4)
            ..relativeLineTo(-3.2, -2.5)
            ..relativeCubicTo(-.9, .6, -2, 1, -3.4, 1)
            ..relativeCubicTo(-2.6, 0, -4.8, -1.8, -5.6, -4.1)
            ..lineTo(3.1, 14)
            ..relativeLineTo(0, 2.6)
            ..arcToPoint(
              const Offset(12, 22),
              radius: const Radius.circular(10),
              clockwise: false,
            )
            ..close(),
          const Color(0xff34a853),
        );
        fill(
          Path()
            ..moveTo(6.4, 14)
            ..relativeCubicTo(-.2, -.6, -.3, -1.3, -.3, -2)
            ..relativeCubicTo(0, -.7, .1, -1.4, .3, -2)
            ..lineTo(6.4, 7.4)
            ..lineTo(3.1, 7.4)
            ..arcToPoint(
              const Offset(2, 12),
              radius: const Radius.circular(10),
              clockwise: false,
            )
            ..relativeCubicTo(0, 1.6, .4, 3.1, 1.1, 4.6)
            ..close(),
          const Color(0xfffbbc05),
        );
        fill(
          Path()
            ..moveTo(12, 6)
            ..relativeCubicTo(1.5, 0, 2.8, .5, 3.8, 1.5)
            ..relativeLineTo(2.9, -2.9)
            ..arcToPoint(
              const Offset(3.1, 7.4),
              radius: const Radius.circular(10),
              clockwise: false,
            )
            ..lineTo(6.4, 10)
            ..cubicTo(7.2, 7.7, 9.4, 6, 12, 6)
            ..close(),
          const Color(0xffea4335),
        );
      case SocialSignInProvider.apple:
        fill(
          Path()
            ..moveTo(16.4, 12.6)
            ..relativeCubicTo(0, -2.3, 1.9, -3.4, 2, -3.5)
            ..relativeArcToPoint(
              const Offset(-3.4, -1.8),
              radius: const Radius.circular(4.3),
              clockwise: false,
            )
            ..relativeCubicTo(-1.4, -.1, -2.8, .9, -3.5, .9)
            ..relativeCubicTo(-.7, 0, -1.9, -.9, -3.1, -.8)
            ..relativeArcToPoint(
              const Offset(-3.9, 2.4),
              radius: const Radius.circular(4.6),
              clockwise: false,
            )
            ..relativeCubicTo(-1.7, 2.9, -.4, 7.2, 1.2, 9.5)
            ..relativeCubicTo(.8, 1.1, 1.7, 2.4, 2.9, 2.4)
            ..relativeCubicTo(1.2, 0, 1.6, -.8, 3, -.8)
            ..relativeCubicTo(1.4, 0, 1.8, .8, 3, .7)
            ..relativeCubicTo(1.2, -.1, 2, -1.1, 2.8, -2.3)
            ..relativeArcToPoint(
              const Offset(1.3, -2.6),
              radius: const Radius.circular(9.6),
              clockwise: false,
            )
            ..relativeCubicTo(-.1, 0, -2.3, -.9, -2.3, -4.1)
            ..close()
            ..moveTo(14.1, 5.8)
            ..relativeArcToPoint(
              const Offset(.9, -2.8),
              radius: const Radius.circular(3.9),
              clockwise: false,
            )
            ..relativeArcToPoint(
              const Offset(-2.6, 1.4),
              radius: const Radius.circular(4),
              clockwise: false,
            )
            ..relativeArcToPoint(
              const Offset(-.9, 2.7),
              radius: const Radius.circular(3.7),
              clockwise: false,
            )
            ..relativeArcToPoint(
              const Offset(2.6, -1.3),
              radius: const Radius.circular(3.3),
              clockwise: false,
            )
            ..close(),
          color,
        );
    }
  }

  @override
  bool shouldRepaint(_ProviderLogo oldDelegate) =>
      oldDelegate.provider != provider || oldDelegate.color != color;
}
