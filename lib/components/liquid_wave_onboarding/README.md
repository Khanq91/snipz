---
id: liquid_wave_onboarding
title: Liquid-wave onboarding
kind: composite
tags: [onboarding, wave, pager, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: liquid_wave_onboarding.dart
files:
  - liquid_wave_onboarding.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#383"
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

# Liquid-wave onboarding

Next raises a wave of the destination color across the card. The new illustration, title, and description float in after the wave clears the top. The footer dot stretches to mark the new page.

## Install

Copy `liquid_wave_onboarding.dart` into your project and retain the MIT license notice below when distributing it. Flutter is the only dependency.

```dart
LiquidWaveOnboarding(
  pages: const [
    LiquidOnboardingPage(
      title: 'Start calmly',
      description: 'Take a few minutes to catch your breath.',
      color: Color(0xff5f3dc4),
      illustration: Icon(Icons.self_improvement, color: Colors.white, size: 96),
    ),
    LiquidOnboardingPage(
      title: 'Watch it add up',
      description: 'See your progress at a glance.',
      color: Color(0xff0c8599),
      illustration: Icon(Icons.bar_chart, color: Colors.white, size: 96),
    ),
  ],
  onGetStarted: openHome,
)
```

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| `pages` | `List<LiquidOnboardingPage>` | Required | Ordered pages with an opaque background color, title, description, and decorative 170 × 170 illustration. An empty list displays an empty view. |
| `initialPage` | `int` | `0` | Starting index, clamped to the available pages. Changing it or changing the number of pages resets the card to this index. |
| `nextLabel` | `String` | `'Next'` | Label of the primary button before the last page. |
| `skipLabel` | `String` | `'Skip'` | Label of the button that jumps to the last page. |
| `getStartedLabel` | `String` | `'Get started'` | Label of the primary button on the last page. |
| `onPageChanged` | `ValueChanged<int>?` | `null` | Receives the new index when a requested transition lands. |
| `onGetStarted` | `VoidCallback?` | `null` | Runs when the primary button is activated on the last page. The card loops to page zero like the reference, and the callback can navigate out of onboarding. |
| `animate` | `bool` | `true` | Set to `false` to switch pages immediately, including their content. |
| `frozenAt` | `double?` | `null` | Samples one Next transition from `initialPage` in seconds. It takes precedence over the motion preference and disables the card's controls and ticker while sampling. |

## Motion

The 1100 ms wave uses the reference ease-in-out quadratic and the two original sine terms, sampled every 10 px in the 300 × 500 coordinate space. The previous content rises by 20 px, fading over 450 ms with CSS `ease`. After the wave lands, the new content rises from 30 px below its resting position with the same fade duration. Both translations use `cubic-bezier(.34, 1.45, .64, 1)` for 700 ms. Illustration, title, and description have delays of 0, 60, and 120 ms in each direction.

At landing, the background and label switch immediately. The dot width changes between 8 and 24 px over 450 ms with the spring curve. The dot color and primary text color use CSS `ease` over 300 and 400 ms. The primary button presses to 94% scale with the 350 ms spring. Input during the wave leaves its destination in place. The next action can start during the entrance and continues from the currently visible content with the full outgoing timing.

With reduced motion, the destination and footer snap immediately. Title and description appear at the original 60 and 120 ms delays without sliding. `TickerMode` pauses the timeline, and frame deltas are capped at 64 ms after a stall.

## Caveats

The card follows the original 300 × 500 layout. The Gallery scales the whole card to fit smaller viewports. Keep labels and page copy short for the fixed composition. Page colors are shared across both themes. Text metrics, shadows, edge smoothing, focus outlines, and the native keyboard press feedback can differ from Chromium. A page change updates a polite live region with the new title and description.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #383.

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
