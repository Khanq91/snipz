---
id: play_pause_morph
title: Play–pause morph
kind: composite
tags: [playback, morph, waveform, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: play_pause_morph.dart
files:
  - play_pause_morph.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#007"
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

# Play–pause morph

Two polygons share the play triangle and separate into pause bars. Playback advances a progress ring and a 44-bar waveform. Tapping or dragging the waveform seeks within the track.

## Install

Copy `play_pause_morph.dart` into your project and retain the MIT license notice below when distributing it. Flutter is the only dependency.

```dart
const PlayPauseMorph(
  title: 'Midnight Drive',
  subtitle: 'Lumen · Synthwave',
  duration: Duration(seconds: 220),
  initialPosition: Duration(seconds: 72),
)
```

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| `title` / `subtitle` | `String` | Required | Track and artist text above the button. |
| `duration` | `Duration` | `220 seconds` | Playback length, with a minimum of one second. |
| `initialPosition` | `Duration` | `Duration.zero` | Starting time, clamped to the playback interval. |
| `initialPlaying` | `bool` | `false` | Starts the simulated player when mounted. |
| `colorA` / `colorB` | `Color` | `#8B6CFF` / `#FF6B8B` | Gradient endpoints for the button, ring, pulse, and active bars. |
| `onPlayingChanged` | `ValueChanged<bool>?` | `null` | Receives the new state after the user toggles play or pause. |
| `onSeek` | `ValueChanged<Duration>?` | `null` | Receives a committed pointer seek or keyboard seek. |
| `animate` | `bool` | `true` | Set to `false` for immediate play/pause poses and static waveform heights. Progress still advances while playing. |
| `frozenAt` | `double?` | `null` | Samples the initial state at a time in seconds. A sample has no ticker or interactive controls and takes precedence over the motion preference. |

Changing the duration or a starting value resets playback to the supplied state. The playback clock simulates a track and loops at the end. Callbacks allow the host to handle playback and seek commands.

## Motion and controls

The two polygons interpolate their vertices over 420 ms with the source's polynomial `1 + 2.2x³ + 1.2x²`, where `x` is normalized time minus one. It briefly overshoots the target. Toggling again starts from the current geometry. Hover and press scale the button to 104% and 92% with a 500 ms spring.

The playing pulse scales from 90% to 150% of its 148 px diameter over 2400 ms with `cubic-bezier(.2, .8, .2, 1)`. Its opacity goes from .45 to zero. The first four waveform bars remain still. The remaining active bars alternate between .82× and 1.06× height over 900 ms per direction with CSS `ease-in-out` and a phase offset of `(index % 7) / 7` seconds. A bar turns on with the gradient immediately and fades back to its inactive color over 250 ms when turned off. Reduced motion switches glyphs immediately, removes the pulse and bar motion, and keeps playback and seeking active.

Tab moves from Play/Pause to the waveform. Enter and Space toggle playback. The waveform responds to arrow keys in five-second steps, with Home at zero and End at the last playable second. Pointer seeks include the exact end. `TickerMode` pauses the playback and animation clocks. Frame deltas are capped at 64 ms after a stall.

## Caveats

The card follows the 320 × 320 reference. The Gallery scales the entire square to fit narrower views. Flutter draws the graphics and inner shadows on Canvas, so font metrics, shadow falloff, and edge smoothing differ slightly from Chromium. Interrupted inactive-bar fades continue from the current color with the full duration. The component uses a simulated clock and has no audio source.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #007.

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
