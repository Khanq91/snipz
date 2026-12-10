---
id: day_night_toggle
title: Day–Night Toggle
kind: composite
tags: [theme, dark-mode, switch, toggle, animated, sun, moon]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: day_night_toggle.dart
files:
  - day_night_toggle.dart: "entry, controlled switch and canvas rendering"
vendored_from: null
assets_required: []
shaders_required: []

deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#447"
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
status: null
preview: null
---

# Day–Night Toggle

A Flutter port of Lucian UX/UI Prompt #447. The sun rolls into a cratered moon as the clouds sink and stars appear. The painted track has its own day and night palettes. Keyboard focus uses the surrounding theme's primary color.

## Install

Copy `day_night_toggle.dart` into your project. Flutter is the only dependency.

```dart
DayNightToggle(
  value: isDark,
  onChanged: (dark) => setState(() => isDark = dark),
)
```

Pass your theme setting as `value` to use the switch as a theme control. The Gallery preview owns its own `value`.

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| `value` | `bool` | required | `false` shows day and `true` shows night. |
| `onChanged` | `ValueChanged<bool>?` | required | Receives the requested next state. Pass `null` for a disabled switch. |
| `semanticLabel` | `String` | `'Dark mode'` | Switch label for assistive technology. |
| `animate` | `bool` | `true` | Set `false` for instant state changes and a still scene. |
| `frozenAt` | `double?` | `null` | Sample the ambient motion at a fixed time in seconds with the switch in its settled state. |

The track is 176 × 74 logical pixels and scales down to fit smaller constraints. A focused switch responds to Space and Enter. The system's reduce-motion setting shows an instant state change with stationary clouds and stars.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #447.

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
