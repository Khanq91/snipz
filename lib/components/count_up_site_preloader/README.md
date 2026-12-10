---
id: count_up_site_preloader
title: Count-up site preloader
kind: composite
tags: [preloader, progress, hero, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: count_up_site_preloader.dart
files:
  - count_up_site_preloader.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#256"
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

# Count-up site preloader

A percentage counts to 100 with uneven steps and pauses. Two curtain halves slide apart while the brand, hero artwork, headline, and caption appear in sequence. Reload replays the scene.

## Install

Copy `count_up_site_preloader.dart` into your project and retain the MIT license notice below when distributing it. Flutter is the only dependency.

```dart
const CountUpSitePreloader(
  brand: 'Studio Nara',
  headline: 'We build spaces\nand brands together',
  caption: 'Seoul · since 2016',
  navigationLabels: ['Work', 'About', 'Contact'],
)
```

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| `brand` | `String` | Required | Label on the curtain and in the portfolio header. |
| `headline` | `String` | Required | Title revealed below the hero. `\n` inserts a line break. |
| `caption` | `String` | Required | Short footer text. |
| `navigationLabels` | `List<String>` | `[]` | Decorative header labels in display order. |
| `hero` | `Widget?` | `null` | Optional hero content within the clipped panel. The default artwork uses Canvas. |
| `loadingLabel` | `String` | `'Loading work'` | Counter caption and accessibility label for the progress bar. |
| `reloadLabel` | `String` | `'Reload'` | Text and accessible name of the replay button. |
| `showReload` | `bool` | `true` | Shows the replay button after the reveal. |
| `onReload` | `VoidCallback?` | `null` | Runs after user activation restarts the preloader. |
| `seed` | `int` | `256` | Seed for a reproducible first run. Reload advances the seed by one. |
| `animate` | `bool` | `true` | Set `false` to display the completed scene immediately. |
| `frozenAt` | `double?` | `null` | Samples the initial run at the given time in seconds, with no ticker or replay interaction. Takes precedence over `animate` and the system motion preference. |

## Motion

The count normally advances every 45 ms, with an 18% chance of an unchanged value per step and a 12% chance of a 260 ms interval. Increments range from 2 to 10 through 80% and from 2 to 5 above 80%. It holds for 300 ms after reaching 100%.

The curtain travels 101% of each half's height in 900 ms with `cubic-bezier(.76, 0, .24, 1)`. The counter and loading brand fade in 300 ms. The portfolio starts its four reveals at 150, 250, 450, and 600 ms. Each fades over 600 ms with CSS `ease`. The brand, headline, and caption rise 16 px over 800 ms. The hero scales from 1.08 to 1 over 1200 ms and removes its 12% vertical and 8% horizontal inset over 1100 ms. The entrance transforms and clip use `cubic-bezier(.2, .8, .2, 1)`. Reload fades in over 300 ms after a 600 ms delay.

The system reduced-motion preference immediately reveals the portfolio and stops interpolation. Reload appears after the original 600 ms delay. With animation explicitly disabled by `animate: false`, Reload is available immediately.

## Caveats

The reference card measures 340 × 340 and keeps its cream-and-ink palette in both themes. The Gallery scales the entire card when space is tight. Keep header labels and footer text short within the fixed composition. Flutter renders text, focus outlines, shadows, and the Canvas artwork with its own renderer.

The portable widget starts on mount when ticking is enabled. The count represents a simulated load and follows a seeded sequence. Unusually long frames advance by at most 64 ms to avoid a large jump after suspension. Reload becomes actionable when it begins to appear and is skipped by Tab during the new run. The progress bar is removed from accessibility navigation when the curtain starts to open.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #256.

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
