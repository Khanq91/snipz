import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';
import 'sign_in_card_feedback.dart';

final signInCardFeedbackDemo = ComponentDemo(
  id: 'sign_in_card_feedback',
  builder: (context) => const _Preview(),
  thumbnailBuilder: (context) => const _Preview(interactive: false),
  variants: [
    DemoVariant(
      id: 'form',
      label: 'Sign in',
      builder: (context) => const _Preview(),
      frozenBuilder: (context) => const _Preview(interactive: false),
    ),
    DemoVariant(
      id: 'welcome',
      label: 'Welcome',
      builder: (context) =>
          const _Preview(key: ValueKey('welcome'), signedIn: true),
      frozenBuilder: (context) =>
          const _Preview(interactive: false, signedIn: true),
    ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({super.key, this.interactive = true, this.signedIn = false});
  final bool interactive, signedIn;

  Future<bool> _checkDemoPassword(String email, String password) async =>
      password == 'lumen2026';

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xff07080d) : const Color(0xfff4f2ee),
      child: Center(
        child: LayoutBuilder(
          builder: (context, box) => FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: math.min(340, box.maxWidth),
              child: IgnorePointer(
                ignoring: !interactive,
                child: ExcludeFocus(
                  excluding: !interactive,
                  child: SignInCardFeedback(
                    initialEmail: 'seoyeon@example.com',
                    subtitle: 'Sign in with your Lumen account',
                    welcomeTitle: 'Welcome in, Seoyeon',
                    welcomeSubtitle: 'Last seen · yesterday 9:12 PM',
                    onSignIn: _checkDemoPassword,
                    onForgotPassword: () {},
                    animate: interactive,
                    initiallySignedIn: signedIn,
                    frozenAt: interactive ? null : 0,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
