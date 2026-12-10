---
id: blur_up_photo_loading
title: Blur-up photo loading
kind: composite
tags: [photos, gallery, loading, blur, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: blur_up_photo_loading.dart
files:
  - blur_up_photo_loading.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#258"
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

# Blur-up photo loading

Four travel photos start blurred and slightly enlarged while a transfer counter and progress bar advance. Each photo sharpens and settles in order, then its caption rises into view. Slow network changes the timing of the next reload.

## Install

Copy `blur_up_photo_loading.dart` into your project. Flutter is the only dependency.

~~~dart
BlurUpPhotoLoading(
  title: 'Trip photos',
  photos: tripImages.map((photo) {
    return BlurUpPhoto(
      caption: photo.name,
      kilobytes: photo.kilobytes,
      image: Image(image: photo.provider, fit: BoxFit.cover),
    );
  }).toList(),
)
~~~

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| photos | List<BlurUpPhoto> | Required | Exactly four entries in reading order. Each entry supplies a caption, advertised kilobytes and a widget that fills its tile. |
| title | String | 'Trip photos' | Gallery heading. |
| initialSlowNetwork | bool | false | Enables slow mode for the initial load and sets the initial toggle. |
| animate | bool | true | Set false to show the completed frame without ticking. |
| frozenAt | double? | null | Samples the initial load at a time in seconds without running a ticker. |

## Motion

Normal loads start 60 ms apart and take 420, 660, 900 and 1140 ms. Slow loads start 150 ms apart and take 1800, 2700, 3600 and 4500 ms. Slow progress uses the original power curve. After each transfer, blur and saturation settle over 800 ms, image scale settles over 1000 ms and the caption starts 250 ms later. The progress bar holds for 300 ms before fading over 300 ms. Reduced motion keeps the slow transfer timings, shortens normal transfers to 1 ms, removes the moving shimmer and reveals the image and caption immediately on completion.

## Caveats

As in the source, the transfers are simulated. Reload restarts the animation using the supplied image widgets. Precache network images if their delivery needs to be independent of the simulated progress. The Gallery draws the four sample scenes procedurally on Canvas.

The initial load starts when the Flutter widget mounts. The HTML waits for its intersection observer. The 340 px card scales down to fit narrow hosts. Flutter font metrics, focus outlines, shadows and blur sampling can differ from Chromium. Repeated Reload presses restart the glyph turn and the tile animation from the current overlay values. CSS can shorten even an interrupted reversal, so rapid reloads can produce different intermediate frames.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #258.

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
