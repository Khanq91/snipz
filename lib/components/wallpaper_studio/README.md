---
id: wallpaper_studio
title: Wallpaper Studio
kind: composite
tags: [wallpaper, gradient, patterns, theme, chat, preview]
paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false
portability: single_file
entry: wallpaper_studio.dart
files:
  - wallpaper_studio.dart: "entry, public API"
vendored_from: null
assets_required: []
shaders_required: []
deps: []
origin: reimplemented
source: https://telegram.org/blog/chat-themes-interactive-emoji-read-receipts#chat-themes
author: Khang
license: MIT
created: 2026-12-07
created_flutter: 3.44.5
created_dart: 3.12.2
created_deps: []
platforms_initial: [android]
version: 1.0.0
latest_known_good: null
last_verified: null
status: null
---

# Wallpaper Studio

Eight original Flutter gradients and motifs with a wallpaper, sample chat, and
sample Material components preview. The presets have light and dark palettes.

## Install

Flutter SDK only. Copy **wallpaper_studio.dart** into your app and import it.
No pubspec changes are needed. The demo file belongs to the Snipz viewer.

## API

| Widget | Parameter | Default | Use |
|---|---|---|---|
| WallpaperStudio | preset | violet | Choose one of the eight palettes and motifs |
| WallpaperStudio | mode | wallpaper | wallpaper, chat, or components |
| WallpaperStudio | brightness | Theme.of(context).brightness | Choose the light or dark palette |
| WallpaperStudio | image | null | Supply an ImageProvider from your app to override the backdrop |
| WallpaperStudioBackdrop | preset | required | Reuse only the generated wallpaper |
| WallpaperStudioBackdrop | brightness | Theme.of(context).brightness | Choose the light or dark palette |
| WallpaperStudioBackdrop | child | null | Render content over the generated wallpaper |

Use a bounded frame. For example:

    SizedBox(
      width: 320,
      height: 360,
      child: WallpaperStudio(
        preset: WallpaperStudioPreset.jade,
        mode: WallpaperStudioMode.components,
      ),
    )

## Caveats

The chat and controls use mock data. The presets are original Dart artwork.
In Snipz the Android system picker stores one private wallpaper copy,
downscaled to 2048 pixels on the longest side. Inputs over 32 MiB are rejected.
Replacing the wallpaper changes only the backdrop. The colors still follow
the active preset. This image is outside the component export. In another app,
provide your own picker and pass its image using the portable API.

## Changelog

- **1.0.0** (2026-12-07) — eight palettes, three preview modes and an optional image override.

