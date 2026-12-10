---
id: offline_message_queue
title: Offline message queue
kind: composite
tags: [chat, offline, queue, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: offline_message_queue.dart
files:
  - offline_message_queue.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#091"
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

# Offline message queue

The conversation queues outgoing messages in dashed bubbles while disconnected. When the connection returns, the banner turns green and the queue releases messages in order. A one-time simulated reply can appear after the flush.

## Install

Copy `offline_message_queue.dart` into your project and retain the MIT license notice when distributing it. Flutter is the only dependency.

```dart
OfflineMessageQueue(
  title: 'Design team',
  initialMessages: const [
    OfflineQueueMessage('Could you check the draft?'),
    OfflineQueueMessage('Sure, looking now', outgoing: true, queued: true),
  ],
  connected: connected,
  onConnectionChanged: updateConnection,
  onSend: enqueueForTransport,
)
```

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| `title` | `String` | Required | Conversation heading. |
| `initialMessages` | `List<OfflineQueueMessage>` | Empty | Seeds the conversation in chronological order when mounted. Each entry accepts `outgoing`, `queued` and a display `timeLabel`. Use a new widget key to load another conversation. |
| `connected` | `bool?` | `null` | Host connection state. `true` enters the reconnect sequence and `false` goes offline. With `null`, the switch simulates connectivity locally, starting offline. |
| `onConnectionChanged` | `ValueChanged<bool>?` | `null` | Receives switch requests. In controlled mode, the host updates `connected`. |
| `onSend` | `ValueChanged<String>?` | `null` | Receives trimmed text when an online message is entered or an offline message is released. |
| `reconnectReply` | `String?` | `null` | Optional simulated incoming reply, once per conversation after a nonempty flush. |
| `animate` | `bool` | `true` | Set to `false` to follow the reduced-motion sequence. |
| `frozenAt` | `double?` | `null` | Samples the initial conversation at a time in seconds. With `connected: true`, reconnecting starts at zero. Samples have no ticker, callbacks or interactive controls. |

## Motion and controls

The banner expands and collapses over 450 ms with `cubic-bezier(.2, .8, .2, 1)`. The same curve wipes the slash over 450 ms. Wi-Fi arcs scan every 1800 ms while offline and every 900 ms while reconnecting, with 0/200/400 ms delays and CSS `ease-in-out`. The switch knob moves over 450 ms with `cubic-bezier(.34, 1.45, .64, 1)`. Switch and subtitle colors settle in 300 ms and the banner colors in 400 ms with CSS `ease`.

Reconnecting takes 1300 ms. The first queued message releases 300 ms after the green banner appears, with another release every 380 ms. Bubble fill, text and outline transition over 350 ms with CSS `ease`. Entry and send-pop use a 450 ms spring, and the queued clock rotates linearly every 2000 ms. The banner collapses 1500 ms plus 380 ms per queued message after reconnection. Typing dots bounce every 1000 ms, with 0/150/300 ms delays, and become reply text after 1300 ms. An online message shows “Sending” for 450 ms.

Reduced motion uses 300 ms to reconnect, releases the queued batch together and closes the banner after 600 ms. Bubbles and icons switch poses immediately. The system preference is read through `MediaQuery`. Gallery timeline samples use the regular motion sequence. `TickerMode` pauses the pending sequence and visual clock, which advances by at most 64 ms per frame after a stall.

Tab traverses the Wi-Fi switch, Message field and Send button. Enter or Space activate the focused button. The Message field accepts Enter or the keyboard's Send action, preserves composing text, trims whitespace, and permits up to 60 characters. The switch exposes its checked state, with live banner and message statuses.

## Caveats

The Gallery scales the 340 × 470 reference card to fit smaller frames. Flutter font metrics, focus handling, dash spacing, shadows and edge smoothing can differ from Chromium. The switch stretch and Send scale respond to pointer presses. Flutter limits input by user-perceived characters and assigns a stable time label to each message, with minutes and hours rolling over. Interrupted color and position transitions restart from their current values using the destination duration.

The conversation shows at most nine rows and retains older queued messages for delivery. Disconnecting cancels the remaining flush and removes an interrupted typing indicator. Submitted online messages finish their local “Sending” status on schedule. These choices avoid losing outgoing messages or leaving stale pending UI during reconnects.

The host owns connectivity, persistence and transport acknowledgements. The component tracks local presentation state, and the Gallery uses simulated delivery and sample data.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #091.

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
