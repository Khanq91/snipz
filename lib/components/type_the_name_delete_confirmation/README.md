---
id: type_the_name_delete_confirmation
title: Type-the-name delete confirmation
kind: composite
tags: [confirmation, dialog, undo, animation]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: type_the_name_delete_confirmation.dart
files:
  - type_the_name_delete_confirmation.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#269"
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

# Type-the-name delete confirmation

A project settings card opens a confirmation dialog. Typing the exact project name unlocks deletion. The card scatters into fragments and the Undo notice stays available for six seconds.

## Install

Copy `type_the_name_delete_confirmation.dart` and retain the license below. Flutter is the only dependency.

```dart
TypeTheNameDeleteConfirmation(
  key: ValueKey(project.id),
  projectName: project.name,
  projectDetails: project.deploymentSummary,
  onDelete: hideProject,
  onUndo: restoreProject,
  onUndoExpired: finalizeDeletion,
)
```

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| `projectName` | `String` | Required | Nonempty name used for an exact, case-sensitive match. |
| `projectDetails` | `String` | Required | Supporting line inside the project card. |
| `onDelete` | `VoidCallback?` | `null` | Called once on each confirmed provisional removal. |
| `onUndo` | `VoidCallback?` | `null` | Called after restoring the card inside the undo window. |
| `onUndoExpired` | `VoidCallback?` | `null` | Called if the visible undo window expires while the widget is mounted. |
| `initiallyOpen` | `bool` | `false` | Opens the dialog at mount. |
| `initialInput` | `String` | Empty | Initial field value when mounted open. Reopening clears the field. |
| `animate` | `bool` | `true` | Disables decorative motion when false. The timer bar still indicates the remaining undo time. |
| `frozenAt` | `double?` | `null` | Samples seconds after confirmation, or a static dialog if initially open. The sample has no ticker or callbacks. |

The widget manages its local presentation. Keep it mounted through the undo window to receive either the undo or expiration callback. The host owns project changes and persistence. Use a new key for a different project.

## Motion and controls

The dim layer fades over 300 ms. The dialog moves 16 px and scales from 96% over 350 ms with `cubic-bezier(.3, 1.3, .5, 1)`, with a separate 200 ms fade. The field takes focus after 200 ms. A matching prefix changes color over 150 ms. Adding an incorrect character shakes the field by ±4 px over 350 ms. Delete button opacity changes over 200 ms.

Confirmation starts a 19 × 6 grid of 16 × 11 fragments. Pieces travel 40–160 px down, drift sideways, rotate, and shrink to 40% over 700–1000 ms with `cubic-bezier(.5, 0, .8, .6)`. Column-based delay reaches 220 ms with up to 80 ms jitter. Fragments clear by 1400 ms. The empty card fades in over 400 ms after 500 ms. The Undo notice springs in and out over 450 ms with `cubic-bezier(.3, 1.4, .5, 1)`. Its bar shrinks linearly over 6000 ms.

Escape, Cancel, and the backdrop dismiss the dialog and restore focus. Tab stays inside the dialog and Enter submits an exact match once IME composition ends. Undo gets focus after deletion. Reduced motion switches the dialog, empty state, and Undo notice immediately and leaves the countdown available. `TickerMode` pauses the local clock. Frame deltas are capped at 64 ms.

## Caveats

The Gallery scales the 340 × 340 card for narrow frames. Flutter text metrics, focus rings, dashed outline and shadows can differ from Chromium. Fragments use a fixed seed, with the source’s ranges. Matching color follows whole graphemes, while the full string must match exactly. Long project names wrap in the visual prompt and may be clipped there, with the entire name still available to accessibility services. Restarted transitions use their current pose and full destination duration.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #269.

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
