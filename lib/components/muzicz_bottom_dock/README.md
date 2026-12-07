---
id: muzicz_bottom_dock
title: Muzicz Bottom Dock
kind: composite
tags: [navigation, dock, tabs, music, mini-player, swipe, glass]

paint_source: none
carriers_verified: []
carriers_failed: []
scale_aware: false

portability: folder
entry: muzicz_bottom_dock.dart
files:
  - muzicz_bottom_dock.dart: "entry, both surfaces"
  - _dock.dart: "Flutter-only entry, navigation and expanding dock"
  - _liquid_glass.dart: "premium Liquid Glass surface"
  - _dock_motion.dart: "press, release, and swipe response"
  - _player_launcher.dart: "tap and interactive player expansion"
  - _tab_view.dart: "state-preserving instant and directional tab views"
  - _track_swipe.dart: "mini-player track gesture"
vendored_from: null
assets_required: []
shaders_required: []

deps:
  - liquid_glass_widgets: "0.22.1"

origin: adapted
source: "Muzicz main (e405bf7) and commit 2137976"
author: Khang
license: "Muzicz source, used with permission for the Snipz port"

created: 2026-12-07
created_flutter: 3.44.5
created_dart: 3.12.2
created_deps:
  - liquid_glass_widgets: "0.22.1"
platforms_initial: [android]

version: 1.0.0
latest_known_good: null
last_verified: null
status: null
preview: null
---

# Muzicz Bottom Dock

Floating navigation with a mini player that opens above the tab row. The
first demo dropdown switches between the directional page transition from
`2137976` and the instant content switch in Muzicz main. The second dropdown
selects the Normal or Liquid Glass surface. The Stage sun/moon button switches
the preview between Light and Dark.

Select a sample track to open the dock. Swipe across the mini player to move
between tracks. Tap the track area or drag it up to open Now Playing. Tap the
close button to collapse the dock. The preview simulates playback progress
using sample data.

## Install and reuse

Copy the component folder and import `muzicz_bottom_dock.dart` for both
surfaces. Add the same version of Liquid Glass used by Muzicz.

```yaml
dependencies:
  liquid_glass_widgets: 0.22.1
```

For an SDK-only installation, omit `muzicz_bottom_dock.dart` and
`_liquid_glass.dart` and import `_dock.dart` directly. The remaining files
provide the Normal surface, both tab transitions, track swipe, and player
launcher. The Gallery demo is a usage example.

```dart
Scaffold(
  extendBody: true,
  body: MuziczDockTabView(
    index: selectedTab,
    transition: MuziczTabTransition.directional,
    depthTabIndex: 2,
    children: pages,
  ),
  bottomNavigationBar: MuziczBottomDock(
    tabs: tabs,
    currentIndex: selectedTab,
    onTabSelected: selectTab,
    miniPlayer: currentTrack == null ? null : miniPlayer,
    surfaceBuilder: buildMuziczLiquidGlassDock,
  ),
)
```

| API | Purpose |
| --- | --- |
| `MuziczBottomDock` | Controlled tab selection, dock animation, and optional 56 dp player slot |
| `MuziczBottomDock.overlayExtent` | Bottom inset for scrollable content under the floating dock |
| `MuziczDockPalette` | Light and Dark presets, with an optional palette supplied by the host |
| `MuziczDockTabView` | Retains tab state while switching content instantly or directionally |
| `MuziczDockTrackSwipe` | Attaches horizontal swipe, track callbacks, and dock feedback to the mini player |
| `MuziczDockPlayerLauncher` | Tap or drag from the mini player into a host-provided player page |

## Caveats

- Wrap the contents of the mini-player slot in `MuziczDockTrackSwipe` to
  connect horizontal track motion to the surrounding dock.
- `MuziczDockPlayerLauncher` opens in its nearest Navigator. A nested
  Navigator keeps the expanded player inside a bounded preview.
- The package chooses the Liquid Glass rendering path for the device and
  engine. For hosts that need shader pre-warming, call
  `LiquidGlassWidgets.initialize()` in their application startup.

## Changelog

- **1.0.0** (2026-12-07) — Port the floating dock, both tab modes, and mini-player interactions from Muzicz.

## Test History

| Date | Flutter | Dart | Deps resolved | Platform | Result | Note |
| --- | --- | --- | --- | --- | --- | --- |
