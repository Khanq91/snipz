---
id: sign_in_card_feedback
title: Sign-in card feedback
kind: composite
tags: [sign-in, form, password, feedback, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: sign_in_card_feedback.dart
files:
  - sign_in_card_feedback.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#062"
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

# Sign-in card feedback

The submit button shrinks into a spinner, a wrong password shakes the card and reveals feedback, and a valid sign-in turns into a check before the welcome panel enters.

## Install

Copy `sign_in_card_feedback.dart` into your project. Flutter is the only dependency.

~~~dart
SignInCardFeedback(onSignIn: accountService.signIn, onForgotPassword: openPasswordRecovery, welcomeTitle: 'Welcome back')
~~~

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| onSignIn | Future<bool> Function(String, String) | Required | Checks the submitted email and password. |
| onForgotPassword | VoidCallback? | null | Opens password recovery when supplied. |
| initialEmail | String | '' | Initial email to show on mount. |
| title / subtitle | String | 'Welcome back' / 'Sign in with your account' | Copy above the form. |
| welcomeTitle / welcomeSubtitle | String | 'Welcome in' / '' | Copy on the signed-in panel. |
| animate | bool | true | False removes visual motion and keeps the feedback delays. |
| frozenAt | double? | null | Samples the busy spinner at an elapsed time without a repeating ticker. |
| initiallySignedIn | bool | false | Shows the settled welcome panel on mount. |

## Caveats

The Gallery checks the demo password lumen2026 locally. The portable widget delegates credential checks to the supplied callback. Its attempt counter is presentation feedback. The account service controls real retry limits. Flutter uses native text fields, focus and autofill, so selection, keyboard appearance and Caps Lock behavior depend on the platform. At larger text sizes, the form can scroll above the anchored submit button. A physically reported Caps Lock state is required for the indicator. The card waits at least 1100 ms before showing a result and holds the accepted check for 650 ms before the welcome panel.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #062.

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
