---
id: collapsing_large_title
title: Collapsing large title
kind: composite
tags: [scrolling, inbox, search, navigation]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: collapsing_large_title.dart
files:
  - collapsing_large_title.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#332"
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

# Collapsing large title

The inbox title shrinks and fades as the user scrolls. The search field collapses, and a compact title settles into a translucent navigation bar over the messages.

## Install

Copy `collapsing_large_title.dart` and retain the license below. Flutter is the only dependency.

```dart
CollapsingLargeTitle(
  messages: const [
    CollapsingTitleMail(
      sender: 'Design team',
      subject: 'Sharing the Friday review deck',
      time: '9:12 AM',
      unread: true,
    ),
  ],
  onSearchChanged: updateSearch,
  onEdit: openEditing,
)
```

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| `messages` | `List<CollapsingTitleMail>` | Required | Ordered inbox entries with sender, subject, time and optional unread dot. |
| `title` | `String` | `'Inbox'` | Large and compact header text, with a single accessible heading. |
| `searchPlaceholder` | `String` | `'Search mail'` | Search hint and accessible field label. |
| `onSearchChanged` | `ValueChanged<String>?` | `null` | Receives edited query and an empty string on clear. The host can update `messages`. |
| `onEdit` | `VoidCallback?` | `null` | Invoked by Edit. The Gallery uses the reference's inert Edit button. |
| `initialScrollOffset` | `double` | `0` | Starting scroll offset in logical pixels. |
| `animate` | `bool` | `true` | Set to false to make the navigation bar's tint and keyboard scrolling immediate. |
| `frozenAt` | `double?` | `null` | Samples a 64 px/s scroll from the initial offset at a time in seconds. Samples have no interactive input. |

## Motion and controls

The 54 px top bar adds a 14 px blur above 20 px of scroll. Its 78% surface tint and bottom edge transition over 250 ms with CSS `ease`. The large title fades from 2 to 24 px and shrinks down to 92%. The compact title fades in from 26 to 44 px and moves up 8 px as its opacity increases. At negative offsets, the large title grows by up to 12%.

Search starts with a 46 px wrapper. Its height reaches zero at 46 px of scroll, its opacity reaches zero near 29 px, and the field scales vertically from 100% to 50%. These poses follow the scroll offset directly. Reduced motion makes the bar's tint transition immediate and retains the scroll-driven poses.

Tab reaches Edit, the inbox list, and the visible search field. The list accepts arrows, Page Up/Down, Home and End. Edit and search callbacks leave data handling with the host.

## Caveats

The Gallery scales the 300 × 500 card for narrow frames. Flutter font metrics, blur, shadows and focus treatment can differ from Chromium. Touch scrolling uses Flutter bounce physics so the pull-down scale is reachable. Keyboard scrolling runs over 180 ms with CSS `ease`, or immediately with reduced motion. Search uses Flutter text input and a clear action. A fully hidden field leaves the focus order and retains its query. The Gallery keeps the reference's sample rows while typing.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #332.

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
