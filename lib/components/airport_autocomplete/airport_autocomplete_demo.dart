import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'airport_autocomplete.dart';

const _narita = AirportAutocompleteOption(
  city: 'Tokyo',
  airport: 'Narita International',
  code: 'NRT',
  travelTime: '2h 25m',
  colors: (Color(0xffff7a93), Color(0xfff0264d)),
);
const _haneda = AirportAutocompleteOption(
  city: 'Tokyo',
  airport: 'Haneda Airport',
  code: 'HND',
  travelTime: '2h 20m',
  colors: (Color(0xffff8a65), Color(0xffe5484d)),
);
const _airports = [
  _narita,
  _haneda,
  AirportAutocompleteOption(
    city: 'Doha',
    airport: 'Hamad International',
    code: 'DOH',
    travelTime: '10h 40m',
    colors: (Color(0xffb07cff), Color(0xff7b61ff)),
  ),
  AirportAutocompleteOption(
    city: 'Osaka',
    airport: 'Kansai International',
    code: 'KIX',
    travelTime: '1h 50m',
    colors: (Color(0xffffb547), Color(0xffff7a45)),
  ),
  AirportAutocompleteOption(
    city: 'Auckland',
    airport: 'Auckland Airport',
    code: 'AKL',
    travelTime: '11h 30m',
    colors: (Color(0xff22c3a6), Color(0xff0ea5e9)),
  ),
  AirportAutocompleteOption(
    city: 'Bangkok',
    airport: 'Suvarnabhumi Airport',
    code: 'BKK',
    travelTime: '5h 50m',
    colors: (Color(0xff5b8cff), Color(0xff22c3a6)),
  ),
  AirportAutocompleteOption(
    city: 'Da Nang',
    airport: 'Da Nang International',
    code: 'DAD',
    travelTime: '4h 30m',
  ),
];

final airportAutocompleteDemo = ComponentDemo(
  id: 'airport_autocomplete',
  builder: (_) => const _Preview(),
  thumbnailBuilder: (_) => const _Preview(interactive: false),
  variants: [
    DemoVariant(
      id: 'suggestions',
      label: 'Suggestions',
      builder: (_) => const _Preview(key: ValueKey('suggestions')),
      frozenBuilder: (_) => const _Preview(interactive: false),
    ),
    DemoVariant(
      id: 'selected',
      label: 'Airport selected',
      builder: (_) =>
          const _Preview(key: ValueKey('selected'), selection: _haneda),
      frozenBuilder: (_) =>
          const _Preview(selection: _haneda, interactive: false),
    ),
    DemoVariant(
      id: 'empty',
      label: 'No matches',
      builder: (_) => const _Preview(key: ValueKey('empty'), query: 'tok'),
      frozenBuilder: (_) => const _Preview(query: 'tok', interactive: false),
    ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({
    super.key,
    this.query = 'To',
    this.selection,
    this.interactive = true,
  });

  final String query;
  final AirportAutocompleteOption? selection;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xff07080d) : const Color(0xfff4f2ee),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: LayoutBuilder(
            builder: (context, box) => FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: box.maxWidth.clamp(260.0, 340.0),
                child: ExcludeFocus(
                  excluding: !interactive,
                  child: IgnorePointer(
                    ignoring: !interactive,
                    child: AirportAutocomplete(
                      airports: _airports,
                      initialQuery: query,
                      initialSelection: selection,
                      animate: interactive,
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
}
