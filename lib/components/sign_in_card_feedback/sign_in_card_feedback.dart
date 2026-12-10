// Lucian UX/UI Prompt #062 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#062
/// Sign-in card feedback. Copy this file into another Flutter project.
/// Origin: adapted from Lucian Labs. Deps: Flutter only. Flutter: 3.44.5.
library;

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SignInCardFeedback extends StatefulWidget {
  const SignInCardFeedback({
    super.key,
    required this.onSignIn,
    this.onForgotPassword,
    this.initialEmail = '',
    this.title = 'Welcome back',
    this.subtitle = 'Sign in with your account',
    this.welcomeTitle = 'Welcome in',
    this.welcomeSubtitle = '',
    this.animate = true,
    this.frozenAt,
    this.initiallySignedIn = false,
  }) : assert(frozenAt == null || frozenAt >= 0);

  final Future<bool> Function(String email, String password) onSignIn;
  final VoidCallback? onForgotPassword;
  final String initialEmail, title, subtitle, welcomeTitle, welcomeSubtitle;
  final bool animate;
  final bool initiallySignedIn;
  final double? frozenAt;

  @override
  State<SignInCardFeedback> createState() => _SignInState();
}

const _ease = Cubic(.2, .8, .2, 1);
const _spring = Cubic(.34, 1.45, .64, 1);
const _shakeEase = Cubic(.36, .07, .19, .97);

enum _Phase { form, busy, accepted, welcome }

class _SignInState extends State<SignInCardFeedback>
    with TickerProviderStateMixin {
  late final _email = TextEditingController(text: widget.initialEmail);
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  final _backFocus = FocusNode();
  late final _gate = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
    value: 1,
  );
  late final _spinner = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late _Phase _phase = widget.initiallySignedIn ? _Phase.welcome : _Phase.form;
  bool _reduced = false, _visible = false, _caps = false;
  int _left = 3;
  String? _error;

  bool get _small => _phase != _Phase.form;
  bool get _welcome => _phase == _Phase.welcome;
  bool get _accepted => _phase == _Phase.accepted || _welcome;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _setMotionPreference();
  }

  @override
  void didUpdateWidget(SignInCardFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    _setMotionPreference();
  }

  void _setMotionPreference() {
    _reduced = !widget.animate || MediaQuery.disableAnimationsOf(context);
    _spin();
  }

  void _spin() {
    if (_phase == _Phase.busy && !_reduced && widget.frozenAt == null) {
      if (!_spinner.isAnimating) _spinner.repeat();
    } else {
      _spinner.stop();
    }
  }

  Future<void> _wait(int milliseconds) {
    _gate.duration = Duration(milliseconds: milliseconds);
    return _gate.forward(from: 0).orCancel;
  }

  Future<void> _signIn() async {
    if (_phase != _Phase.form) return;
    final attemptedPassword = _password.text;
    final attemptedEmail = _email.text;
    setState(() => _phase = _Phase.busy);
    _spin();
    final check = Future<bool>.sync(
      () => widget.onSignIn(attemptedEmail, attemptedPassword),
    ).then<bool?>((ok) => ok, onError: (Object _) => null);
    try {
      await _wait(1100);
      final accepted = await check;
      if (!mounted) return;
      if (accepted == true) {
        setState(() => _phase = _Phase.accepted);
        _spin();
        await _wait(650);
        if (!mounted) return;
        setState(() => _phase = _Phase.welcome);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _welcome) _backFocus.requestFocus();
        });
      } else {
        setState(() {
          _phase = _Phase.form;
          if (accepted == null) {
            _error = 'Could not sign in. Try again.';
          } else {
            _left = math.max(0, _left - 1);
            _error = _left == 0
                ? 'Try again later or reset your password'
                : (_left == 1
                      ? 'Wrong password · 1 try left'
                      : 'Wrong password · 2 tries left');
          }
        });
        _spin();
        if (!_reduced) unawaited(_shake.forward(from: 0));
        _passwordFocus.requestFocus();
        _password.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _password.text.length,
        );
      }
    } on TickerCanceled {
      // This card was removed while the request or its feedback was in flight.
    }
  }

  void _back() {
    setState(() {
      _phase = _Phase.form;
      _left = 3;
      _password.clear();
      _error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_welcome) _passwordFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _gate.dispose();
    _shake.dispose();
    _spinner.dispose();
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    _backFocus.dispose();
    super.dispose();
  }

  Duration _duration(int ms) =>
      _reduced ? Duration.zero : Duration(milliseconds: ms);

  @override
  Widget build(BuildContext context) {
    final c = _SignColors(Theme.of(context).brightness == Brightness.dark);
    return SizedBox(
      width: 340,
      height: 480,
      child: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) {
          const x = [0.0, -9.0, 8.0, -6.0, 4.0, -2.0, 0.0];
          const angles = [0.0, -.6, .5, 0.0, 0.0, 0.0, 0.0];
          final value = _reduced ? 1.0 : _shake.value;
          final i = math.min(5, (value / .15).floor());
          final t = _shakeEase.transform(
            ((value - i * .15) / (i == 5 ? .25 : .15)).clamp(0.0, 1.0),
          );
          return Transform.translate(
            offset: Offset(x[i] + (x[i + 1] - x[i]) * t, 0),
            child: Transform.rotate(
              angle:
                  (angles[i] + (angles[i + 1] - angles[i]) * t) * math.pi / 180,
              child: child,
            ),
          );
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(color: c.line, spreadRadius: 1),
              BoxShadow(
                color: c.shadow,
                offset: const Offset(0, 30),
                blurRadius: 60,
                spreadRadius: -36,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _pane(
                  hidden: _welcome,
                  offset: const Offset(-.3, 0),
                  child: Material(
                    type: MaterialType.transparency,
                    child: _form(c),
                  ),
                ),
                _pane(
                  hidden: !_welcome,
                  offset: const Offset(1, 0),
                  child: _greeting(c),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pane({
    required bool hidden,
    required Offset offset,
    required Widget child,
  }) => ExcludeSemantics(
    excluding: hidden,
    child: ExcludeFocus(
      excluding: hidden,
      child: IgnorePointer(
        ignoring: hidden,
        child: AnimatedSlide(
          offset: hidden ? offset : Offset.zero,
          curve: _ease,
          duration: _duration(600),
          child: AnimatedOpacity(
            opacity: hidden ? 0 : 1,
            duration: _duration(400),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 30, 26, 26),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _form(_SignColors c) => AutofillGroup(
    onDisposeAction: AutofillContextAction.cancel,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.only(bottom: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: c.gradient,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x995b48ff),
                        offset: Offset(0, 10),
                        blurRadius: 20,
                        spreadRadius: -10,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(widget.title, style: _title(c)),
                const SizedBox(height: 4),
                Text(
                  widget.subtitle,
                  style: TextStyle(color: c.muted, fontSize: 13.5),
                ),
                const SizedBox(height: 22),
                _fieldLabel('Email', c),
                _FieldBox(
                  colors: c,
                  duration: _duration(250),
                  child: Semantics(
                    label: 'Email',
                    child: TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.username],
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => _passwordFocus.requestFocus(),
                      style: _inputStyle(c),
                      decoration: _inputDecoration(c, 'Email address'),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _fieldLabel('Password', c),
                    Flexible(
                      child: ExcludeSemantics(
                        excluding: !_caps,
                        child: AnimatedOpacity(
                          opacity: _caps ? 1 : 0,
                          duration: _duration(200),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              'Caps Lock is on',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: c.warn,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Focus(
                  canRequestFocus: false,
                  onKeyEvent: (node, event) {
                    final caps = HardwareKeyboard.instance.lockModesEnabled
                        .contains(KeyboardLockMode.capsLock);
                    if (caps != _caps) setState(() => _caps = caps);
                    return KeyEventResult.ignored;
                  },
                  child: _FieldBox(
                    colors: c,
                    bad: _error != null,
                    duration: _duration(250),
                    child: Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            label: 'Password',
                            child: TextField(
                              controller: _password,
                              focusNode: _passwordFocus,
                              obscureText: !_visible,
                              autofillHints: const [AutofillHints.password],
                              textInputAction: TextInputAction.done,
                              style: _inputStyle(c),
                              decoration: _inputDecoration(c, 'Enter password'),
                              onSubmitted: (_) => _signIn(),
                              onChanged: (_) {
                                if (_error != null) {
                                  setState(() => _error = null);
                                }
                              },
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: IconButton(
                            tooltip: _visible
                                ? 'Hide password'
                                : 'Show password',
                            onPressed: () =>
                                setState(() => _visible = !_visible),
                            constraints: const BoxConstraints.tightFor(
                              width: 44,
                              height: 44,
                            ),
                            style: IconButton.styleFrom(
                              foregroundColor: c.muted,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: TweenAnimationBuilder<double>(
                              tween: Tween(end: _visible ? 1 : 0),
                              duration: _duration(350),
                              curve: _spring,
                              builder: (context, lid, _) =>
                                  TweenAnimationBuilder<double>(
                                    tween: Tween(end: _visible ? 1 : 0),
                                    duration: _duration(350),
                                    curve: _ease,
                                    builder: (context, slash, _) => CustomPaint(
                                      size: const Size.square(22),
                                      painter: _Eye(c.muted, lid, slash),
                                    ),
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _errorMessage(c),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 30),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: c.accent,
                    ),
                    onPressed: widget.onForgotPassword,
                    child: const Text(
                      'Forgot password?',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        _submit(c),
      ],
    ),
  );

  Widget _errorMessage(_SignColors c) {
    final message = _error;
    final content = message == null
        ? const SizedBox(width: double.infinity)
        : Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: TextStyle(
                  color: c.danger,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
    if (_reduced) return content;
    return AnimatedSize(
      duration: const Duration(milliseconds: 350),
      curve: _ease,
      alignment: Alignment.topCenter,
      child: content,
    );
  }

  Widget _fieldLabel(String label, _SignColors c) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: c.secondary,
      ),
    ),
  );

  TextStyle _title(_SignColors c) => TextStyle(
    color: c.ink,
    fontSize: 24,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.08,
  );
  TextStyle _inputStyle(_SignColors c) =>
      TextStyle(color: c.ink, fontSize: 15, fontWeight: FontWeight.w600);
  InputDecoration _inputDecoration(_SignColors c, String hint) =>
      InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: c.muted,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        border: InputBorder.none,
        isCollapsed: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      );

  Widget _submit(_SignColors c) => Align(
    alignment: Alignment.center,
    child: LayoutBuilder(
      builder: (context, box) => TweenAnimationBuilder<double>(
        tween: Tween(end: _small ? 1 : 0),
        curve: _spring,
        duration: _duration(450),
        builder: (context, t, child) => SizedBox(
          width: math.max(0, box.maxWidth + (54 - box.maxWidth) * t),
          height: 54,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(17 + 10 * t),
            child: child,
          ),
        ),
        child: AnimatedContainer(
          duration: _duration(400),
          decoration: BoxDecoration(color: _accepted ? c.mint : c.ink),
          child: Semantics(
            container: true,
            button: true,
            label: _accepted ? 'Signed in' : (_small ? 'Checking' : 'Sign in'),
            child: TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                foregroundColor: c.page,
                shape: const RoundedRectangleBorder(),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: _small ? null : _signIn,
              child: ExcludeSemantics(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedOpacity(
                      opacity: _small ? 0 : 1,
                      duration: _duration(200),
                      child: const Text(
                        'Sign in',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (_phase == _Phase.busy)
                      AnimatedBuilder(
                        animation: _spinner,
                        builder: (context, _) => CustomPaint(
                          size: const Size.square(22),
                          painter: _FeedbackMark(
                            c.page,
                            spin: _reduced
                                ? 0
                                : (widget.frozenAt == null
                                      ? _spinner.value
                                      : (widget.frozenAt! / .7) % 1),
                          ),
                        ),
                      ),
                    if (_accepted)
                      AnimatedBuilder(
                        animation: _gate,
                        builder: (context, _) => CustomPaint(
                          size: const Size.square(26),
                          painter: _FeedbackMark(
                            c.accentInk,
                            check: _welcome || _reduced
                                ? 1
                                : _ease.transform(
                                    ((_gate.value * 650 - 100) / 400).clamp(
                                      0.0,
                                      1.0,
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
  );

  Widget _greeting(_SignColors c) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            center: Alignment(-.24, -.36),
            colors: [Color(0xffffe2c2), Color(0xfff2a27a), Color(0xffb5577a)],
            stops: [0, .45, 1],
          ),
          boxShadow: [
            BoxShadow(color: c.mint, spreadRadius: 8),
            BoxShadow(color: c.surface, spreadRadius: 6),
          ],
        ),
      ),
      const SizedBox(height: 22),
      Text(widget.welcomeTitle, style: _title(c), textAlign: TextAlign.center),
      const SizedBox(height: 4),
      if (widget.welcomeSubtitle.isNotEmpty)
        Text(
          widget.welcomeSubtitle,
          style: TextStyle(color: c.muted, fontSize: 13.5),
          textAlign: TextAlign.center,
        ),
      const SizedBox(height: 22),
      TextButton(
        focusNode: _backFocus,
        onPressed: _back,
        style: TextButton.styleFrom(
          backgroundColor: c.well,
          foregroundColor: c.ink,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          minimumSize: const Size(0, 44),
        ),
        child: const Text(
          'Use another account',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
      ),
    ],
  );
}

class _FieldBox extends StatefulWidget {
  const _FieldBox({
    required this.colors,
    required this.child,
    required this.duration,
    this.bad = false,
  });
  final _SignColors colors;
  final Widget child;
  final Duration duration;
  final bool bad;
  @override
  State<_FieldBox> createState() => _FieldBoxState();
}

class _FieldBoxState extends State<_FieldBox> {
  bool _focus = false;
  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    return Focus(
      canRequestFocus: false,
      onFocusChange: (value) => setState(() => _focus = value),
      child: AnimatedContainer(
        height: 52,
        duration: widget.duration,
        curve: Curves.ease,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          color: widget.bad
              ? Color.alphaBlend(c.danger.withValues(alpha: .06), c.surface)
              : (_focus ? c.surface : c.well),
          border: Border.all(
            width: 1.5,
            color: widget.bad
                ? c.danger
                : (_focus ? c.accent : Colors.transparent),
          ),
          boxShadow: [
            BoxShadow(
              color: c.accent.withValues(
                alpha: _focus && !widget.bad ? (c.dark ? .15 : .12) : 0,
              ),
              spreadRadius: 4,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: widget.child,
      ),
    );
  }
}

class _Eye extends CustomPainter {
  const _Eye(this.color, this.lid, this.slash);
  final Color color;
  final double lid, slash;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final eye = Path()
      ..moveTo(2.5, 12)
      ..cubicTo(2.5, 12, 6, 5.5, 12, 5.5)
      ..cubicTo(18, 5.5, 21.5, 12, 21.5, 12)
      ..cubicTo(21.5, 12, 18, 18.5, 12, 18.5)
      ..cubicTo(6, 18.5, 2.5, 12, 2.5, 12)
      ..close();
    canvas.save();
    canvas.translate(0, 12);
    canvas.scale(1, .5 + .5 * lid);
    canvas.translate(0, -12);
    canvas.drawPath(eye, stroke);
    canvas.drawCircle(const Offset(12, 12), 3, stroke);
    canvas.restore();
    final line = Path()
      ..moveTo(4, 4)
      ..lineTo(20, 20);
    final metric = line.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, math.max(0, metric.length - 24 * slash)),
      stroke,
    );
  }

  @override
  bool shouldRepaint(_Eye oldDelegate) =>
      color != oldDelegate.color ||
      lid != oldDelegate.lid ||
      slash != oldDelegate.slash;
}

class _FeedbackMark extends CustomPainter {
  const _FeedbackMark(this.color, {this.spin, this.check = 0});
  final Color color;
  final double? spin;
  final double check;
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke;
    if (spin != null) {
      canvas.drawArc(
        const Rect.fromLTWH(1.25, 1.25, 19.5, 19.5),
        math.pi / 4 + 2 * math.pi * spin!,
        1.5 * math.pi,
        false,
        stroke..strokeWidth = 2.5,
      );
      return;
    }
    final metric =
        (Path()
              ..moveTo(6, 13.5)
              ..lineTo(10.5, 18)
              ..lineTo(20, 8.5))
            .computeMetrics()
            .first;
    canvas.drawPath(
      metric.extractPath(0, math.min(metric.length, 26 * check)),
      stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_FeedbackMark oldDelegate) =>
      color != oldDelegate.color ||
      spin != oldDelegate.spin ||
      check != oldDelegate.check;
}

class _SignColors {
  const _SignColors(this.dark);
  final bool dark;
  Color get surface => dark ? const Color(0xff13141c) : Colors.white;
  Color get page => dark ? const Color(0xff07080d) : const Color(0xfff4f2ee);
  Color get well => dark ? const Color(0xff1a1b25) : const Color(0xfff5f3ef);
  Color get ink => dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
  Color get muted =>
      dark ? ink.withValues(alpha: .42) : const Color(0xff8e8a97);
  Color get secondary =>
      dark ? ink.withValues(alpha: .68) : const Color(0xff57535f);
  Color get accent => dark ? const Color(0xffb7a4ff) : const Color(0xff6a57f2);
  Color get accentInk => dark ? const Color(0xff0b0c12) : Colors.white;
  Color get mint => dark ? const Color(0xff7ee8c0) : const Color(0xff119c72);
  Color get danger => dark ? const Color(0xffff7d8c) : const Color(0xffd93a55);
  Color get warn => dark ? const Color(0xffffb26b) : const Color(0xffd6731e);
  Color get line => dark ? const Color(0x14ffffff) : const Color(0x1716151b);
  Color get shadow => dark ? const Color(0xb8000000) : const Color(0x4d281e50);
  LinearGradient get gradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: dark
        ? const [Color(0xffb7a4ff), Color(0xff7db4ff), Color(0xffa5f2d3)]
        : const [Color(0xff7b61ff), Color(0xff3d8bff), Color(0xff1fb89a)],
    stops: const [0, .55, 1],
  );
}
