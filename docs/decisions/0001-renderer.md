# 0001: Renderer

Status: accepted, 2026-12-25

## Decision

Use Filament through `thermion_flutter` 0.8.0, behind our own `SceneRenderer` interface. Keep `flutter_scene` as the replacement. Confirm with frame times from a real phone during Phase 2. That check was moved there.

## What changed since the specification

`flutter_scene` no longer needs the Flutter master channel. Version 0.25.1 supports stable Flutter 3.47.6 and later. It is now a real alternative.

## Comparison

| | Thermion 0.8.0 | flutter_scene 0.25.1 |
|---|---|---|
| Engine | Filament 1.77.2, in C++ | Dart, on Flutter GPU |
| Stable Flutter | yes | yes, with Flutter GPU switched on |
| Light units | lux, lumens, kelvin | not checked |
| Shadow casters | sun, spot, point | sun, spot, point |
| Use | 6,181 downloads in 30 days, 19 likes | 86,194 downloads, 397 likes |
| Last commit | 2026-12-24 | 2026-12-25 |
| Licence | Apache 2.0 | MIT |
| Main concern | small community, one main maintainer | speed on mid-range Android |

**Why Thermion.** The deciding factor is mid-range phones. In [flutter_scene issue 484](https://github.com/bdero/flutter_scene/issues/484) a user measured one furnished room on version 0.24.3: 59 fps on a Pixel 6a and 57 on a Galaxy S22 Ultra, but 12 on a Galaxy A52s and 9 on a Galaxy A16. Our floor is 30. That scene was heavier than ours (about 525 meshes) and a newer version exists, so this is a warning, not proof.

We have no equivalent phone measurements for Thermion. That is the gap the phone test closes.

## Spike results

Android emulator, Android 36, x86_64, on this computer's AMD GPU, OpenGL ES backend, debug build.

| Question | Result |
|---|---|
| Does a lit cube with a shadow render? | Yes |
| Can a hidden wall still block the sun? | Yes, with a fully transparent twin that casts shadow |
| Does moving the sun work? | Yes. The call took 0.1 ms median, 14.7 ms at worst, over 179 moves |
| 16 boxes, floor, sun and 5 lamps | 16.7 ms per frame, GPU about 8.5 ms |
| Does it survive going to the background? | Yes |
| Does it build for real phones (arm64, profile)? | Yes, 28.4 MB. Not run on a phone yet |

These frame times come from a laptop GPU. **They say nothing about a phone.** The slider figure is the time of the update call, not the delay until the screen changes.

![Lit cube](evidence/0001-lit-cube.png)
![Hidden wall, moved sun, loaded scene, after resume](evidence/0001-checks.png)

## Problems found

1. Thermion sets `compileSdk 33`, which current AndroidX rejects. Our Gradle file overrides it to 36. No package patch is needed.
2. Its first build downloads 54 MB from one host, which slowed to about 12 KB/s here. CI must cache it.
3. It holds `sqlite3` at 3.5.2. See decision 0002.
4. Fully shaded faces are black without sky light. Phase 6 needs an ambient light built from sun elevation.

## Added in Phase 2

- Ambient light without an image file is not in Thermion's public API. We import two of its internal files, in one place, with the version pinned.
- Colour output is linear, so walls keep the colours we choose. Sunlight will be brighter than the screen can show, so Phase 6 has to choose a tone mapper again.

## When to switch

Switch to `flutter_scene` if the loaded spike scene runs below 30 fps on a real phone and a `flutter_scene` version of it does better, or if Thermion stops keeping up with stable Flutter.
