---
id: airport_autocomplete
title: Airport autocomplete
kind: composite
tags: [input, search, autocomplete, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: airport_autocomplete.dart
files:
  - airport_autocomplete.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#034"
author: "Seokwoooo"
license: MIT

created: 2026-12-10
created_flutter: 3.44.5
created_dart: 3.12.2
created_deps: []
platforms_initial: [android]
version: 1.0.0
latest_known_good: null
last_verified: null
status: verified
---

# Airport autocomplete

Type a city, airport name, or airport code and choose from up to four matches. The incomplete city name appears faintly in the field. Arrow keys move the highlight, Tab accepts the faint completion, and Enter or a tap selects the highlighted airport.

## Install

Copy the entry file into your project. Flutter is the only dependency.

~~~dart
AirportAutocomplete(
  airports: availableDestinations,
  onSelected: setArrivalAirport,
)
~~~

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| airports | List<AirportAutocompleteOption> | Required | Search data in display order. An option has a city, airport, code, travel time, and a pair of badge gradient colors. |
| onSelected | ValueChanged<AirportAutocompleteOption?>? | null | Receives the chosen option, or null when an existing choice is cleared by editing or Escape. |
| initialQuery | String | Empty | Initial query and filter. When an initial selection is supplied, an empty query uses its city. |
| initialSelection | AirportAutocompleteOption? | null | Airport shown as selected on mount. |
| label | String | 'Arriving at' | Visible label and accessible input name. |
| placeholder | String | 'City or airport code' | Hint shown when the field is empty. |
| animate | bool | true | Set false for immediate state changes. The platform's reduced-motion setting is also honored. |

## Caveats

Matching follows the reference. City prefixes and airport-name substrings are case-sensitive. Airport code prefixes are case-insensitive. Filtering trims outer whitespace, while the faint completion uses the exact untrimmed city prefix. Choosing an airport keeps the current results visible, and Escape clears the input and restores the first four results. A tap also sets the active row so touch selection and the visible highlight agree.

The highlight uses the reference's 350 ms spring. New rows use the same 350 ms spring with 35 ms between rows. The focus ring transitions in 250 ms. Selection fades the code in over 200 ms, scales it over 450 ms, changes the plane stroke over 300 ms, and moves the plane over 600 ms. Interrupted transitions begin from the displayed values and run for the destination's full duration.

Flutter commits a tap on release, and the mobile keyboard's Done action chooses the active match. The component can scroll vertically when the available height shrinks. Text rendering, shadows, the focus ring, and native text selection can differ from Chromium. The Gallery reflows in narrow viewports with space for the focus ring, so long airport names can be clipped or shortened. Assistive technology receives a labeled native text field, a list with selected rows, and a live empty state using Flutter semantics.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #034.

## License

MIT License
Copyright (c) 2026 Seokwoooo

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
