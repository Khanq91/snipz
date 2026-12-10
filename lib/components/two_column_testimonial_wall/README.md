---
id: two_column_testimonial_wall
title: Two-column testimonial wall
kind: composite
tags: [testimonials, marquee, cards, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: two_column_testimonial_wall.dart
files:
  - two_column_testimonial_wall.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#207"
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

# Two-column testimonial wall

Review cards loop upward for 24 seconds on the left and downward for 30 seconds on the right. Hover pauses only the column under the pointer and lifts its active card.

## Install

Copy `two_column_testimonial_wall.dart` into your project. Flutter is the only dependency.

~~~dart
TwoColumnTestimonialWall(reviews: reviews, rating: '4.9', reviewCount: '2,341 reviews')
~~~

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| reviews | List<WallTestimonial> | Required | Alternates reviews between the two columns. |
| rating / reviewCount | String | Required | Summary below the heading. |
| heading | String | 'Loved by teams' | Wall heading. |
| animate | bool | true | False displays one scrollable copy of each column. |
| frozenAt | double? | null | Samples both columns at the supplied elapsed seconds. |

## Caveats

The card highlight is painted from Flutter text selection bounds. Font wrapping, glyph weights and shadow blur vary with the platform renderer. The 300 × 480 card scales down for smaller stages. Very short lists repeat extra times to fill the aperture. Reduced motion replaces the repeated tracks with a scrollable wall.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #207.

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
