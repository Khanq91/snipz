---
id: stacking_toasts
title: Stacking toasts
kind: composite
tags: [toast, alerts, stack, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: stacking_toasts.dart
files:
  - stacking_toasts.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#070"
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

# Stacking toasts

New notifications move to the front while earlier notifications shrink behind them. Hover, keyboard focus and a tap on the stack reveal the list. A pending notification can turn into success without changing its position in the stack.

## Install

Copy `stacking_toasts.dart` into your project. Flutter is the only dependency.

~~~dart
final key = GlobalKey<StackingToastsState>();
// Mount StackingToasts(key: key), then enqueue a notification.
key.currentState?.show(const StackingToast(kind: StackingToastKind.success, title: 'Saved', detail: 'Changes saved'));
~~~

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| initialToasts | List<StackingToast> | [] | Pinned initial entries, newest first. |
| emptyLabel | String | 'Notifications stack up here' | Empty-stage label. |
| initiallyExpanded | bool | false | Shows the expanded list on mount. |
| animate | bool | true | False removes motion and keeps the notification lifetime. |
| frozenAt | double? | null | Samples the spinner at elapsed seconds and stops the stack clock. |
| show(toast, completion, completionDelay) | State method | No completion | Enqueues a notification. If supplied, completion replaces it in place after 1800 ms or 300 ms with reduced motion. |

## Caveats

Only the front toast spends its 4.5-second lifetime. The timer pauses while the stack is expanded. Swiping over 90 logical pixels dismisses a toast. Expanded lists scroll within the host so older items stay reachable. Flutter gesture recognition and Material focus treatments differ slightly from the browser. Long text is truncated. Pending completion and lifetime advance on the same Flutter ticker and pause together when the Gallery is frozen.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #070.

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
