---
id: vinyl_record_player_card
title: Vinyl record player card
kind: composite
tags: [vinyl, playback, music, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: vinyl_record_player_card.dart
files:
  - vinyl_record_player_card.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#055"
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

# Vinyl record player card

Play slides the record out of its sleeve and starts spinning it before the tonearm lowers. Previous and Next swap the sleeve and label. The heart toggles a card-wide like, and the seek bar supports pointer dragging and keyboard shortcuts.

## Install

Copy `vinyl_record_player_card.dart` into your project and retain the MIT license notice below when distributing it. Flutter is the only dependency.

```dart
const VinylRecordPlayerCard(
  tracks: [
    VinylPlayerTrack(
      title: 'Soft Spring',
      subtitle: 'Lumen · 2026',
      duration: Duration(seconds: 220),
      sleeveText: 'SOFT\nSPRING',
      colorA: Color(0xffff8a65),
      colorB: Color(0xffb04fd0),
    ),
  ],
  initialPosition: Duration(seconds: 68),
)
```

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| `tracks` | `List<VinylPlayerTrack>` | Required | Ordered tracks with a title, subtitle, duration, sleeve text, and two colors. The card uses whole-second tracks and renders an empty view when the list is empty. |
| `initialTrack` | `int` | `0` | Initial index, clamped to the available tracks. |
| `initialPosition` | `Duration` | `Duration.zero` | Initial seek position, clamped to the track duration. |
| `initialPlaying` | `bool` | `false` | Starts playback when the card mounts. |
| `initialLiked` | `bool` | `false` | Sets the initial heart state. The like persists across track changes. |
| `onPlayingChanged` | `ValueChanged<bool>?` | `null` | Receives user Play and Pause actions. |
| `onTrackChanged` | `ValueChanged<int>?` | `null` | Receives the requested index on a skip or auto-advance. The sleeve and metadata swap after the exit animation. |
| `onSeek` | `ValueChanged<Duration>?` | `null` | Receives a committed pointer seek, keyboard seek, or Previous action that rewinds the current track. |
| `onLikeChanged` | `ValueChanged<bool>?` | `null` | Receives the updated heart state. |
| `animate` | `bool` | `true` | Set to `false` for immediate visual changes. The simulated playback clock still runs. |
| `frozenAt` | `double?` | `null` | Samples the initial track in seconds, with no controls or ticker. With `initialPlaying: true`, it samples the Play animation, spin, and whole-second playback clock through the end of that track. |

Changing a starting value or the track count resets the session to the supplied starting state. The card simulates time, as the HTML reference does. The callbacks let a host connect its own audio transport.

## Motion and controls

The record moves 86 px in 900 ms on the reference spring `cubic-bezier(.34, 1.45, .64, 1)`. Its 2200 ms spin is linear and resumes from the paused angle. The tonearm rotates from -8° to 28° in 800 ms after a 350 ms delay and retracts without that delay. Reduced motion keeps the 350 ms delay, snaps the tonearm and record to their target positions, and freezes the spin. The clock advances in one-second steps in both modes.

During a skip the sleeve exits over 220 ms with CSS `ease-in`, translating 60 px and rotating 8° opposite the skip direction. Then the track, colors, and progress change. The incoming sleeve reverses that pose over 520 ms with `cubic-bezier(.34, 1.4, .64, 1)`. Title opacity follows a linear 600 ms timeline with its minimum at 180 ms. The heart uses a 450 ms spring pop with its 1.35× keyframe at 180 ms and a 300 ms color transition. The rail and knob expand over 250 and 300 ms. The transport buttons scale over 300 ms.

Previous rewinds when the position is above 3 seconds and selects the preceding track otherwise. Next wraps at the end of the list. Arrow keys seek in five-second steps. Home seeks to zero and End seeks to the last playable second. Pointer dragging covers the full track, including the end. Playback advances to the next track at the end of a recording. `TickerMode` pauses the clocks and frame deltas are capped at 64 ms after a stall.

## Caveats

The card follows the reference's 330 × 456 layout. The Gallery scales the whole card to fit narrow viewports. Flutter draws the sleeve, grooves, highlights, and icons procedurally. The text, shadows, focus outlines, and anti-aliasing can differ slightly from Chromium. Interrupted motion starts from the current pose and uses the full duration for the target. Repeated skips use the latest requested track and sleeve transition. Track gradients switch at the sleeve exchange, matching Chromium's discrete CSS gradient change.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #055.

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
