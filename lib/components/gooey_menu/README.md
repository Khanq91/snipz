---
id: gooey_menu
title: Gooey menu
kind: composite
tags: [menu, buttons, gooey, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: gooey_menu.dart
files:
  - gooey_menu.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#460"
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

# Gooey menu

A floating create button splits into four actions and gathers them back into a single drop. The surface keeps the original light and dark accent colors.

## Install

Copy `gooey_menu.dart` into your project. Flutter is the only dependency.

~~~dart
GooeyMenu(onSelected: handleCreateAction)
~~~

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| onSelected | ValueChanged<GooeyMenuAction>? | null | Called once when an option is activated. |
| label | String | 'Create' | Accessible label for the main button. |
| labels | List<String> | Source labels | Four option labels, in photo, camera, voice memo, file order. |
| initiallyOpen | bool | false | Mount with the menu open. |
| animate | bool | true | Set false to snap to final states. |

## Caveats

Arrow keys move through the options. Tab traverses them when open. Escape closes and returns focus to Create. The original SVG blur and alpha threshold use Flutter Canvas layers here. The shadow is drawn per circle. Occlusion, antialiasing and interrupted hover motion may differ. Reduced motion snaps the options into place together. The 340 × 300 visual area scales down in smaller spaces.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #460.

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
