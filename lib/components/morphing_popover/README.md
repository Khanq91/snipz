---
id: morphing_popover
title: Morphing popover
kind: composite
tags: [popover, menu, morph, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: morphing_popover.dart
files:
  - morphing_popover.dart: "entry, menu actions and motion"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#475"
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

# Morphing popover

The New pill expands into a menu with staggered rows. Choosing an action closes the menu, draws a checkmark, and temporarily resizes the pill around the confirmation label. The component uses the original light and dark palettes based on the surrounding Flutter theme's brightness.

## Install

Copy `morphing_popover.dart` into your project. Flutter is the only dependency.

~~~dart
MorphingPopover(
  actions: [
    MorphingPopoverAction(
      label: 'New folder',
      confirmation: 'Folder created',
      glyph: MorphingPopoverGlyph.folder,
      onSelected: createFolder,
    ),
  ],
)
~~~

The callback runs immediately when the action is chosen. Supply confirmation text appropriate to the action. The widget presents this text on its own timeline.

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| label | String | 'New' | Resting trigger label and accessible menu name. |
| actions | List<MorphingPopoverAction> | Required | Nonempty, ordered menu entries. Each entry supplies a label, confirmation, glyph, and optional onSelected callback. |
| initiallyOpen | bool | false | Starts in the settled open state when mounted. |
| animate | bool | true | Set to false to use the reduced-motion behavior. |

Arrow Up or Arrow Down opens the menu and focuses the first row. Use the arrows to wrap through the rows, Home or End to jump, and Enter or Space to select. Escape closes and returns focus to the trigger. Tab from a menu row closes the menu and follows the surrounding focus order. A pointer press outside the surface also closes it.

## Caveats

- The menu reserves space in the layout. With four actions the preferred footprint is 340 × 300 logical pixels, with a 236 × 228 open surface and a 44-pixel pill. Allow enough vertical room for the rows. The Gallery scales the preview down when its stage is shorter.
- Flutter uses the surrounding theme's font, weight 600 for the trigger, and Flutter's rendering for shadows, blur, and antialiasing. Focus rings follow Flutter's platform focus visibility. Text measurement can change the fitted pill width from the browser example.
- An interrupted transition starts from its current value with the destination duration. A second selection supersedes pending confirmation from the first.
- Reduced motion removes interpolated movement. It keeps the original CSS row delays and the 1.4-second confirmation hold.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #475.

## Test History

| Date | Flutter | Dart | Deps resolved | Platform | Result | Note |
|---|---|---|---|---|---|---|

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
