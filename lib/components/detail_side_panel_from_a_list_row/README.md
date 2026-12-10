---
id: detail_side_panel_from_a_list_row
title: Detail side panel from a list row
kind: composite
tags: [drawer, customers, keyboard, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: detail_side_panel_from_a_list_row.dart
files:
  - detail_side_panel_from_a_list_row.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#273"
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

# Detail side panel from a list row

Select a customer to slide in an inline detail panel while keeping the row highlighted. Move through the list using the toolbar or J and K. Dismiss with the close button, Escape, or a tap on the dimmed area.

## Install

Copy `detail_side_panel_from_a_list_row.dart` into your project and retain the MIT license notice below when distributing it. Flutter is the only dependency.

```dart
DetailSidePanelFromAListRow(
  customers: const [
    SidePanelCustomer(
      id: 'studio-moment',
      name: 'Seoyeon Kim',
      organization: 'Studio Moment',
      plan: 'Pro',
      lifetimeValue: '\$1,284',
      seats: 3,
      activity: ['Upgraded their plan'],
    ),
  ],
  onCustomerSelected: (customer) => debugPrint(customer.id),
)
```

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| `customers` | `List<SidePanelCustomer>` | Required | Records in display order. Use stable, unique IDs and supply the formatted lifetime value. Each record accepts optional `activity` and `avatarColor`. |
| `title` | `String` | `'Customers'` | Heading above the list. |
| `initialCustomerId` | `String?` | `null` | Opens the matching record immediately on mount. An unknown ID starts with the list. |
| `onCustomerSelected` | `ValueChanged<SidePanelCustomer>?` | `null` | Receives a record when the user opens it or steps to it. |
| `onDismissed` | `VoidCallback?` | `null` | Runs when the user dismisses the panel. |
| `animate` | `bool` | `true` | Set to `false` for instant updates. The widget also respects `MediaQuery.disableAnimations`. |

## Motion

The 208 px panel travels 224 px over 450 ms with `cubic-bezier(.3, 1.1, .4, 1)`. The dimmed background fades over 300 ms and the row highlight changes over 200 ms with CSS `ease`. A page step moves the incoming and outgoing pages 40 px in opposite directions. The slide uses the panel curve for 400 ms, the fade uses CSS `ease` for 300 ms, and the outgoing page leaves the tree after 420 ms. Reduced motion applies the final states in one frame.

## Caveats

The reference card is 340 × 340. The Gallery scales the entire card to fit a narrow viewport. Longer lists and detail bodies can scroll within the card. The highlight stays on the current customer after the panel closes.

Flutter draws text, shadows, the selection stripe, and focus outlines using its own renderer. Opening moves keyboard focus to Close and skips the covered rows in keyboard and screen reader navigation. Reaching either end while stepping moves focus to Close. Dismissing returns focus to the highlighted row. Rapid steps transition from the newest visible page and discard any older outgoing page. Reversing the panel mid-slide restarts the transition from its current position with the reference duration.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #273.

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
