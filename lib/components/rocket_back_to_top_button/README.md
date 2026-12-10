---
id: rocket_back_to_top_button
title: Rocket back-to-top button
kind: composite
tags: [scroll, navigation, progress, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: rocket_back_to_top_button.dart
files:
  - rocket_back_to_top_button.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#343"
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

# Rocket back-to-top button

Scroll past 120 logical pixels to reveal a button with a reading-progress ring. Press it to launch a rocket and return the article to the top. The Gallery includes the original sample article, a reading-progress variant, and a launch timeline.

## Install

Copy `rocket_back_to_top_button.dart` into your project. Flutter is the only dependency. Pass article content as `child`. The component provides a 340 × 340 scroll viewport that can shrink under parent constraints.

~~~dart
RocketBackToTopButton(
  articleLabel: 'Release notes, scroll to read',
  child: Text(releaseNotes),
)
~~~

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| child | Widget | Required | Contents of the component's own vertical scroll view. |
| articleLabel | String | 'Article, scroll to read' | Accessible name of the scroll region. |
| buttonLabel | String | 'Back to top' | Accessible name of the button. |
| initialScrollOffset | double | 0 | Starting reading position in logical pixels. |
| animate | bool | true | Set false to reveal or hide the button immediately and jump to the top on activation. |
| frozenAt | double? | null | Shows a still of the launch at the given time in seconds, starting from `initialScrollOffset`. Use an initial offset above 120 to sample the rocket. |

## Caveats

The button fades over 300 ms and springs into place over 500 ms. On launch, the arrow fades over 200 ms while the rocket appears, moves down by 4 px, and climbs up by 260 px. The flame alternates every 120 ms. The article returns in 900 ms using the reference's cubic equation. The rocket reappears at rest for 200 ms before the button hides. With reduced motion, the scroll jumps immediately and a stationary rocket remains for 200 ms.

The Gallery scales the full card below 340 px. Flutter text metrics, shadows, and focus rendering differ slightly from Chromium. Keyboard scrolling within the article uses immediate steps. The hidden button is removed from tab order and accessibility, and keyboard focus returns to the article when the button hides after launch. Touch scrolling uses Flutter's clamping physics. A reversed reveal or hide transition runs for the destination's full duration from the current values.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #343.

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
