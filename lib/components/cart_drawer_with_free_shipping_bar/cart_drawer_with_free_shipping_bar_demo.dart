import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'cart_drawer_with_free_shipping_bar.dart';

const _linen = CartDrawerProduct(
  id: 'linen-shirt',
  name: 'Linen shirt',
  variant: 'Ivory · L',
  unitPriceCents: 3900,
);
const _pants = CartDrawerProduct(
  id: 'half-pants',
  name: 'Half pants',
  variant: 'Navy · M',
  unitPriceCents: 3200,
  thumbnailColor: Color(0xffbfdbfe),
);
const _hat = CartDrawerProduct(
  id: 'bucket-hat',
  name: 'Bucket hat',
  variant: 'Beige · One size',
  unitPriceCents: 1900,
  thumbnailColor: Color(0xfffde68a),
);
const _existing = [CartDrawerLine(_pants), CartDrawerLine(_hat)];
const _open = [CartDrawerLine(_linen), ..._existing];
const _unlocked = [CartDrawerLine(_linen, quantity: 2), ..._existing];

final cartDrawerWithFreeShippingBarDemo = ComponentDemo(
  id: 'cart_drawer_with_free_shipping_bar',
  builder: (_) => const _Preview(),
  thumbnailBuilder: (_) =>
      const _Preview(open: true, lines: _open, interactive: false),
  variants: [
    DemoVariant(
      id: 'product',
      label: 'Product',
      builder: (_) => const _Preview(key: ValueKey('product')),
      frozenBuilder: (_) => const _Preview(interactive: false),
    ),
    DemoVariant(
      id: 'cart',
      label: 'Cart',
      builder: (_) =>
          const _Preview(key: ValueKey('cart'), open: true, lines: _open),
      frozenBuilder: (_) =>
          const _Preview(open: true, lines: _open, interactive: false),
    ),
    DemoVariant(
      id: 'free-shipping',
      label: 'Free shipping',
      builder: (_) => const _Preview(
        key: ValueKey('free-shipping'),
        open: true,
        lines: _unlocked,
      ),
      frozenBuilder: (_) =>
          const _Preview(open: true, lines: _unlocked, interactive: false),
    ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({
    super.key,
    this.open = false,
    this.lines = _existing,
    this.interactive = true,
  });

  final bool open;
  final List<CartDrawerLine> lines;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xff07080d) : const Color(0xfff4f2ee),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: IgnorePointer(
            ignoring: !interactive,
            child: ExcludeFocus(
              excluding: !interactive,
              child: CartDrawerWithFreeShippingBar(
                product: _linen,
                productArtwork: const _LinenArtwork(),
                initialLines: lines,
                initiallyOpen: open,
                animate: interactive,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LinenArtwork extends StatelessWidget {
  const _LinenArtwork();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: const Alignment(-.33, -1),
          end: const Alignment(.33, 1),
          colors: dark
              ? const [Color(0xff2b2927), Color(0xff121110)]
              : const [Color(0xfff5f5f4), Color(0xffd6d3d1)],
        ),
      ),
      child: Center(
        child: Transform.translate(
          offset: const Offset(0, 6.5),
          child: Container(
            width: 110,
            height: 130,
            decoration: BoxDecoration(
              color: dark ? const Color(0xffe4e1dc) : const Color(0xfffafaf9),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(30),
                bottom: Radius.circular(10),
              ),
              boxShadow: [
                BoxShadow(
                  color: dark
                      ? const Color(0xcc000000)
                      : const Color(0x59000000),
                  offset: const Offset(0, 20),
                  blurRadius: 30,
                  spreadRadius: -18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
