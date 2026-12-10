---
id: social_sign_in_buttons
title: Social sign-in buttons
kind: composite
tags: [sign-in, providers, feedback, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: social_sign_in_buttons.dart
files:
  - social_sign_in_buttons.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#066"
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

# Social sign-in buttons

Picking Kakao, Google, or Apple folds the other rows away and reveals a spinner. The selected row expands into a connected account with a drawn checkmark. “Use another method” restores the provider list and puts keyboard focus on Kakao.

## Install

Copy `social_sign_in_buttons.dart` into your project. Flutter is the only dependency.

~~~dart
SocialSignInButtons(
  onConnect: accountService.connect,
  onEmail: openEmailSignIn,
  lastUsedProvider: SocialSignInProvider.google,
)
~~~

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| onConnect | Future<SocialSignInAccount?> Function(SocialSignInProvider) | Required | Receives the selected provider. Return the name and email to display, or null to return to the list with feedback. |
| onEmail | VoidCallback | Required | Opens the app's email flow when the email method is selected. |
| lastUsedProvider | SocialSignInProvider? | null | Shows “Last used” below the given provider's name. |
| initialConnection | (SocialSignInProvider, SocialSignInAccount)? | null | Shows a connected account on mount. |
| title / subtitle | String | 'Ready to start?' / 'Use an account you already have' | Copy above the provider list. |
| animate | bool | true | Turns off visual motion when false. |
| frozenAt | double? | null | Samples the 700 ms connecting spinner at an elapsed time in seconds without running its ticker. |

## Caveats

The Gallery uses local sample accounts and displays the original email message. In an app, the callbacks own authentication and navigation. Connected feedback waits for the callback and a minimum of 1500 ms, or 300 ms with the platform's reduced-motion setting. A null result or thrown error restores the choices with a short message.

The HTML applies the 40 ms index delay during collapse and unfolds the rows together on reset. The Flutter port follows those timings. The spinner begins on selection and reveals through a clipped slot. An interrupted transition starts from the displayed values and runs for the destination's full duration. Flutter font metrics, shadows, and focus outlines vary from Chromium. The Gallery fits the card to small tiles, and narrow labels can truncate. The card follows the surrounding Flutter theme's brightness.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #066.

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
