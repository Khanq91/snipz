---
id: full_screen_menu_from_the_button
title: Full-screen menu from the button
kind: composite
tags: [menu, navigation, reveal, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: full_screen_menu_from_the_button.dart
files:
  - full_screen_menu_from_the_button.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#045"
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

# Full-screen menu from the button

A circular sheet expands from the hamburger over the current page. The page recedes and blurs while links rise in a stagger. The sheet uses the source's midnight palette in both themes.

## Install

Copy `full_screen_menu_from_the_button.dart` into your project. Flutter is the only dependency.

~~~dart
FullScreenMenuFromButton(brand: 'Atelier', child: article, links: routes, footerLink: 'Instagram', footerAction: 'Sign in', onSelected: openRoute)
~~~

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| child | Widget | Required | Page content behind the sheet. |
| brand | String | Required | Name in the top bar. |
| links | List<String> | Required | Main route labels, in display order. |
| footerLink / footerAction | String | Required | Left and right footer labels. |
| onSelected | ValueChanged<int>? | null | Receives the chosen main link index. |
| onFooterLink / onFooterAction | VoidCallback? | null | Actions for the footer links. |
| initiallyOpen | bool | false | Starts in the open state. |
| animate | bool | true | False activates reduced-motion behavior. |

## Caveats

Opening leaves keyboard focus on the hamburger. Tab and Shift+Tab cycle through the open menu. Escape and link activation return focus to the hamburger. The sheet fills the host surface. Gallery uses the original 340 × 520 proportions and scales down to fit. Gradients, focus borders and text use Flutter rendering. The route list can scroll if it exceeds the available height. Reduced motion shows the completed layout immediately.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #045.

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
