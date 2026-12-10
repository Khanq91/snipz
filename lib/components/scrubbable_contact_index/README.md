---
id: scrubbable_contact_index
title: Scrubbable contact index
kind: composite
tags: [contacts, index, scrubbing, navigation]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: scrubbable_contact_index.dart
files:
  - scrubbable_contact_index.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#296"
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

# Scrubbable contact index

Hover or drag on the alphabet index to move the list. The active group stays pinned at the top while the bubble follows the pointer and nearby letters grow and shift left.

## Install

Copy `scrubbable_contact_index.dart` and retain the license below. Flutter is the only dependency.

```dart
ScrubbableContactIndex(
  groups: const [
    ScrubbableContactGroup('A', ['Aaron Kim', 'Ada Park']),
    ScrubbableContactGroup('B', ['Ben Cho', 'Bora Yun']),
  ],
  onGroupChanged: showCurrentGroup,
)
```

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| `groups` | `List<ScrubbableContactGroup>` | Required | Ordered labels and contact names. Provide a new list when data changes. |
| `title` | `String` | `'Contacts'` | Header above the list. |
| `initialGroup` | `int` | `0` | Starting group index, clamped to the supplied data. Changing it selects the new group. |
| `onGroupChanged` | `ValueChanged<String>?` | `null` | Called when user input selects a different group. |
| `animate` | `bool` | `true` | Set to false for immediate list and bubble transitions. |
| `frozenAt` | `double?` | `null` | Samples the initial group or a scripted scrub at a given time in seconds. A sample is non-interactive. |
| `sampleScrubFraction` | `double?` | `null` | Position from 0 to 1 along the index for frozen samples. The sample starts at 0 s and releases at .55 s. |

## Motion and controls

Scrubbing retargets the list in 120 ms with CSS `ease-out`. Activating a focused letter uses 280 ms with `cubic-bezier(.3, .9, .3, 1)`. The current header and bubble letter update as soon as the group changes. Letters within 70 px of the pointer shift left by up to 26 px and grow to 160%, using the source sine falloff.

The bubble fades over 200 ms and scales from 40% to 100% over 300 ms with `cubic-bezier(.3, 1.6, .5, 1)`. Release, pointer cancellation and leaving the rail clear the deflection. A held pointer keeps scrubbing beyond the rail until it is released. Tab and Shift+Tab focus letters. Enter and Space jump to the focused group, and accessibility actions can jump to each labeled group.

Reduced motion makes list and bubble transitions immediate. The direct finger-position response remains available.

## Caveats

The Gallery scales down the entire 300 × 480 card for narrow frames. Font, shadows, focus rings and edge smoothing can differ from Chromium. A new target interrupts the current animation and runs the destination duration from the current position. Flutter keeps a fixed pointer hit region while letters deform. Large group counts shrink the keys to fit the rail. Like the source, the list stops at its bottom edge while the pinned label still shows the selected final group.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #296.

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
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
