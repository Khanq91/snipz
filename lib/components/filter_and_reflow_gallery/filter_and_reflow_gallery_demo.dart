import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'filter_and_reflow_gallery.dart';

const _tiles = [
  ReflowGalleryTile(
    id: 'salmon',
    shape: ReflowGalleryShape.circle,
    color: Color(0xffff8787),
  ),
  ReflowGalleryTile(
    id: 'orange',
    shape: ReflowGalleryShape.square,
    color: Color(0xffffa94d),
  ),
  ReflowGalleryTile(
    id: 'yellow',
    shape: ReflowGalleryShape.triangle,
    color: Color(0xffffd43b),
  ),
  ReflowGalleryTile(
    id: 'green',
    shape: ReflowGalleryShape.circle,
    color: Color(0xff69db7c),
  ),
  ReflowGalleryTile(
    id: 'mint',
    shape: ReflowGalleryShape.triangle,
    color: Color(0xff38d9a9),
  ),
  ReflowGalleryTile(
    id: 'blue',
    shape: ReflowGalleryShape.square,
    color: Color(0xff4dabf7),
  ),
  ReflowGalleryTile(
    id: 'indigo',
    shape: ReflowGalleryShape.square,
    color: Color(0xff748ffc),
  ),
  ReflowGalleryTile(
    id: 'orchid',
    shape: ReflowGalleryShape.circle,
    color: Color(0xffda77f2),
  ),
  ReflowGalleryTile(
    id: 'pink',
    shape: ReflowGalleryShape.triangle,
    color: Color(0xfff783ac),
  ),
  ReflowGalleryTile(
    id: 'lime',
    shape: ReflowGalleryShape.circle,
    color: Color(0xffa9e34b),
  ),
  ReflowGalleryTile(
    id: 'cyan',
    shape: ReflowGalleryShape.square,
    color: Color(0xff3bc9db),
  ),
  ReflowGalleryTile(
    id: 'violet',
    shape: ReflowGalleryShape.triangle,
    color: Color(0xff9775fa),
  ),
];

final filterAndReflowGalleryDemo = ComponentDemo(
  id: 'filter_and_reflow_gallery',
  builder: (_) => const _Preview(),
  thumbnailBuilder: (_) => const _Preview(interactive: false),
  variants: [
    DemoVariant(
      id: 'all',
      label: 'All',
      builder: (_) => const _Preview(key: ValueKey('all')),
      frozenBuilder: (_) => const _Preview(interactive: false),
    ),
    for (final shape in ReflowGalleryShape.values)
      DemoVariant(
        id: shape.name,
        label: shape.label,
        builder: (_) => _Preview(key: ValueKey(shape), shape: shape),
        frozenBuilder: (_) => _Preview(shape: shape, interactive: false),
      ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({super.key, this.shape, this.interactive = true});

  final ReflowGalleryShape? shape;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xff07080d) : const Color(0xfff4f2ee),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: ExcludeFocus(
              excluding: !interactive,
              child: IgnorePointer(
                ignoring: !interactive,
                child: FilterAndReflowGallery(
                  tiles: _tiles,
                  initialFilter: shape,
                  animate: interactive,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
