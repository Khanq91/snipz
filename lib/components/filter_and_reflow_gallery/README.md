---
id: filter_and_reflow_gallery
title: Filter-and-reflow gallery
kind: composite
tags: [filter, gallery, grid, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: filter_and_reflow_gallery.dart
files:
  - filter_and_reflow_gallery.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#292"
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

# Filter-and-reflow gallery

Filter a four-column gallery by circle, square, or triangle. Tiles that leave shrink in place, tiles that stay fill the available slots in order, and returning tiles grow at their destination.

## Install

Copy the entry file into your project. Flutter is the only dependency.

~~~dart
FilterAndReflowGallery(
  tiles: [
    ReflowGalleryTile(
      id: 'green-circle',
      shape: ReflowGalleryShape.circle,
      color: Color(0xff69db7c),
    ),
  ],
  onFilterChanged: onShapeFilterChanged,
)
~~~

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| tiles | List<ReflowGalleryTile> | Required | Items in display order. Use a unique, stable ID per tile. Each tile has a shape and background color, with an optional accessible label. |
| initialFilter | ReflowGalleryShape? | null | Initial shape filter. Null selects All. |
| onFilterChanged | ValueChanged<ReflowGalleryShape?>? | null | Receives the selected shape or null for All. Re-selecting the active filter leaves the gallery in place. |
| animate | bool | true | Set false for immediate changes even when the platform allows motion. |

## Caveats

The transform runs for 600 ms with the reference's spring-like cubic curve. Opacity changes over 350 ms, and the filter chips change color over 250 ms. Kept tiles use a 35 ms delay per destination slot. Returning tiles start at scale zero at their destination without a delay because the original clears their transition shorthand. Exiting tiles immediately begin fading and shrinking toward 20% size. The live count updates immediately, matching the original JavaScript.

Reduced motion snaps each kept tile to its destination at its scheduled delay. The other tile and chip changes snap immediately. Interrupted transitions that keep their target continue in place. A changed target restarts the applicable transition from the current frame, and newly restored tiles start at their destination as in the original.

The Gallery scales the full card at narrow widths. Longer data sets can scroll in the fixed grid viewport, which returns to the top on a filter change. Wrapped chips, text rendering, shadows, and focus outlines follow Flutter and can vary slightly from Chromium.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #292.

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
