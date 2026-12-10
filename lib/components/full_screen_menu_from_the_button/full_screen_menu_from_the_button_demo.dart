import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';
import 'full_screen_menu_from_the_button.dart';

Widget _preview(
  BuildContext context, {
  bool open = false,
  bool interactive = true,
}) => Center(
  child: FittedBox(
    fit: BoxFit.scaleDown,
    child: IgnorePointer(
      ignoring: !interactive,
      child: ExcludeFocus(
        excluding: !interactive,
        child: FullScreenMenuFromButton(
          brand: 'Atelier',
          links: const ['Magazine', 'Spaces', 'People', 'Subscribe'],
          footerLink: 'Instagram',
          footerAction: 'Sign in',
          initiallyOpen: open,
          animate: interactive,
          child: const _Issue(),
        ),
      ),
    ),
  ),
);

final fullScreenMenuFromTheButtonDemo = ComponentDemo(
  id: 'full_screen_menu_from_the_button',
  builder: _preview,
  thumbnailBuilder: (context) =>
      _preview(context, open: true, interactive: false),
  variants: [
    DemoVariant(
      id: 'closed',
      label: 'Closed',
      builder: _preview,
      frozenBuilder: (context) => _preview(context, interactive: false),
    ),
    DemoVariant(
      id: 'open',
      label: 'Open',
      builder: (context) => KeyedSubtree(
        key: const ValueKey('open'),
        child: _preview(context, open: true),
      ),
      frozenBuilder: (context) =>
          _preview(context, open: true, interactive: false),
    ),
  ],
);

class _Issue extends StatelessWidget {
  const _Issue();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? const Color(0xfff4f0e8) : const Color(0xff16151b);
    return SingleChildScrollView(
      primary: false,
      padding: const EdgeInsets.fromLTRB(20, 78, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Container(
              height: 200,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(-.55, -1),
                  end: Alignment(.55, 1),
                  colors: [
                    Color(0xffffb547),
                    Color(0xffff6b8b),
                    Color(0xff7b61ff),
                  ],
                  stops: [0, .45, 1],
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const Positioned(
                    right: -40,
                    top: -50,
                    width: 190,
                    height: 190,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [Color(0x99ffffff), Color(0x00ffffff)],
                          stops: [0, .65],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: -30,
                    right: -30,
                    bottom: -60,
                    height: 130,
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0x47140a28),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 18,
                    bottom: 16,
                    child: Text(
                      'SPRING ISSUE · 04',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .96,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Twelve studios\nfull of light',
            style: TextStyle(
              color: ink,
              fontSize: 25,
              height: 1.18,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.125,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'We visited the spaces of people who work quietly',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: dark
                  ? ink.withValues(alpha: .42)
                  : const Color(0xff8e8a97),
            ),
          ),
          const SizedBox(height: 16),
          ExcludeSemantics(
            child: Row(
              spacing: 8,
              children: [
                for (var i = 0; i < 3; i++)
                  Expanded(
                    child: Container(
                      height: 64,
                      decoration: BoxDecoration(
                        color: dark
                            ? const Color(0xff1a1b25)
                            : const Color(0xfff5f3ef),
                        borderRadius: BorderRadius.circular(16),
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
}
