import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'social_sign_in_buttons.dart';

const _accounts = {
  SocialSignInProvider.kakao: SocialSignInAccount(
    name: 'Seoyeon Kim',
    email: 'seoyeon.kim@example.com',
  ),
  SocialSignInProvider.google: SocialSignInAccount(
    name: 'Seoyeon Kim',
    email: 'seoyeon@example.com',
  ),
  SocialSignInProvider.apple: SocialSignInAccount(
    name: 'Seoyeon Kim',
    email: 's.kim@example.com',
  ),
};

final socialSignInButtonsDemo = ComponentDemo(
  id: 'social_sign_in_buttons',
  builder: (context) => const _Preview(),
  thumbnailBuilder: (context) => const _Preview(interactive: false),
  variants: [
    DemoVariant(
      id: 'providers',
      label: 'Choose provider',
      builder: (context) => const _Preview(),
      frozenBuilder: (context) => const _Preview(interactive: false),
    ),
    DemoVariant(
      id: 'connected',
      label: 'Account connected',
      builder: (context) =>
          const _Preview(key: ValueKey('connected'), connected: true),
      frozenBuilder: (context) =>
          const _Preview(connected: true, interactive: false),
    ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({super.key, this.interactive = true, this.connected = false});

  final bool interactive;
  final bool connected;

  Future<SocialSignInAccount?> _connect(SocialSignInProvider provider) async =>
      _accounts[provider];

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
              width: math.min(340, math.max(260, box.maxWidth)),
              child: IgnorePointer(
                ignoring: !interactive,
                child: ExcludeFocus(
                  excluding: !interactive,
                  child: SocialSignInButtons(
                    onConnect: _connect,
                    // The standalone preview demonstrates the email feedback.
                    onEmail: () {},
                    lastUsedProvider: SocialSignInProvider.google,
                    initialConnection: connected
                        ? (
                            SocialSignInProvider.apple,
                            _accounts[SocialSignInProvider.apple]!,
                          )
                        : null,
                    animate: interactive,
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
