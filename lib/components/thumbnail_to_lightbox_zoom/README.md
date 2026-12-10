---
id: thumbnail_to_lightbox_zoom
title: Thumbnail-to-lightbox zoom
kind: composite
tags: [photos, gallery, gesture, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: thumbnail_to_lightbox_zoom.dart
files:
  - thumbnail_to_lightbox_zoom.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#061"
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

# Thumbnail-to-lightbox zoom

Open a thumbnail to expand it into an in-frame photo viewer. Double-tap to toggle zoom, pan the enlarged image, use the mouse wheel for incremental zoom, or swipe sideways when unzoomed. Drag the unzoomed viewer downward to dismiss it.

## Install

Copy the entry file into your project. Flutter is the only dependency. Each photo takes a builder for its artwork, which is called separately in the thumbnail and viewer.

~~~dart
ThumbnailToLightboxZoom(
  title: albumTitle,
  photos: photoEntries.map((photo) => LightboxZoomPhoto(
    title: photo.title,
    subtitle: photo.subtitle,
    artwork: (_) => Image(image: photo.imageProvider, fit: BoxFit.cover),
  )).toList(),
)
~~~

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| title | String | Required | Album title above the thumbnails. |
| photos | List<LightboxZoomPhoto> | Required | Items with a title, subtitle, and artwork builder. |
| initialIndex | int? | null | Opens at a given zero-based index on mount. An absent or out-of-range index shows thumbnails. |
| initialZoom | double | 1 | Centered zoom between 1× and 3× for an initially open photo. |
| onPhotoChanged | ValueChanged<int?>? | null | Reports the new index when opening or changing photos and null when dismissal starts. |
| animate | bool | true | Set false for immediate state changes. The widget also honors the platform's reduced-motion setting. |

## Caveats

The viewer morphs from and back to the corresponding thumbnail in 520 ms. The backdrop fades over 450 ms, and the controls fade over 300 ms once the opening morph finishes. Photo changes slide and fade over 420 ms. Double-tap and the return from a short sideways drag use 450 ms. A short downward drag springs back over 400 ms. Like the reference, the zoom badge reads “2× zoom” at every magnification above 1×, including intermediate mouse-wheel levels.

The first five tiles use the reference's grid. Additional photos use paired rows within the same frame, reducing row height as needed. The Gallery scales the full frame at narrow widths and draws the original procedural artwork without image files. The keyboard stays within the viewer even after a pointer interaction, and focus returns to the currently viewed thumbnail on close. Photo gestures and the Close button become active when the opening morph finishes. Pointer cancellation settles the gesture. Closing during the opening morph reverses the current progress and runs for the destination duration. Text, shadows, anti-aliasing, and focus outlines vary slightly from Chromium.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #061.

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
