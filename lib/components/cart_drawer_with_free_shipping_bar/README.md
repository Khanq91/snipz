---
id: cart_drawer_with_free_shipping_bar
title: Cart drawer with free-shipping bar
kind: composite
tags: [commerce, cart, progress, animated]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: single_file
entry: cart_drawer_with_free_shipping_bar.dart
files:
  - cart_drawer_with_free_shipping_bar.dart: "entry, public API"
deps: []

origin: adapted
source: "https://lucianlabs.dev/uxui-prompt/#240"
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

# Cart drawer with free-shipping bar

Add a product to open the cart and highlight its row. Quantity changes roll the subtotal and update the free-shipping bar. Remove a line to slide it out and fold the remaining rows into place.

## Install

Copy the entry file into your project. Flutter is the only dependency. Pass the product and its artwork from your catalog. Use the callbacks to persist changes or start checkout.

~~~dart
CartDrawerWithFreeShippingBar(
  product: featuredProduct,
  productArtwork: featuredProductImage,
  initialLines: savedCartLines,
  onCartChanged: saveCart,
  onCheckout: startCheckout,
)
~~~

## API

| Parameter | Type | Default | Behavior |
| --- | --- | --- | --- |
| product | CartDrawerProduct | Required | Product shown on the page and added by the button. An existing line is matched by product ID. |
| productArtwork | Widget | Required | Content of the artwork area above the product name. |
| initialLines | List<CartDrawerLine> | Empty | Initial lines in display order. Provide one line per product ID, with quantities from 1 to 9. |
| freeShippingThresholdCents | int | 10000 | Positive subtotal at which the bar fills and the message switches. |
| formatAmount | String Function(int)? | null | Formats amounts given in minor units. The default shows US dollars. ASCII digits roll independently. |
| onCartChanged | ValueChanged<List<CartDrawerLine>>? | null | Receives an immutable snapshot after additions, quantity changes, and removals. A removal is reflected when it starts. |
| onCheckout | ValueChanged<List<CartDrawerLine>>? | null | Receives the current immutable snapshot when Checkout is activated. |
| initiallyOpen | bool | false | Starts with the drawer open. |
| animate | bool | true | Set false for immediate changes. The widget also honors the platform's reduced-motion setting. |

Product prices and the free-shipping threshold use integer minor currency units. The widget owns the cart after mounting. Use a different key to initialize a new cart from different input lines.

## Caveats

The panel slides over 450 ms, the backdrop fades over 350 ms, and keyboard focus moves to Close after 300 ms unless focus is already in the drawer. The new line flashes for 1200 ms. The bar changes width over 600 ms and color over 300 ms. The subtotal rolls over 450 ms. Removal fades over 250 ms, slides over 300 ms and folds over 400 ms after a 150 ms delay. The row leaves the tree at 600 ms.

Flutter encloses tab traversal within the open drawer and returns focus to Add to cart upon dismissal. Removing a focused row moves focus to Close. Adding the featured product again after removal creates its own row, correcting the reference's behavior of incrementing the first remaining item. Checkout delegates to the host callback. The Gallery uses sample data and the reference's decorative artwork.

The Gallery scales the 300 × 480 panel to smaller tiles. Flutter's fonts, shadows, and focus outlines differ slightly from Chromium. A transition interrupted by a new target runs from the current value for the destination's full duration.

## Changelog

- **1.0.0** (2026-12-10) — Flutter port of Lucian UX/UI Prompt #240.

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
