# 0010: Scanning by marking corners

Status: accepted, 2026-12-26. The numbers marked as assumptions wait for a real room.

## Who does what

- `packages/room_scanner` runs ARCore and draws the camera picture on its own thread. It reports the camera position, level surfaces and anchors, once per image. It knows nothing about rooms.
- `engine/capture` turns those reports and the user's marks into a room.
- `roomtwin_core` has the screens and knows only the `RoomScanner` interface. `app/` connects the two, as with the 3D renderer.

No image leaves the plugin. About 30 small messages a second reach Dart. Depth images in Phase 5 must go straight from Kotlin to Rust.

## Measuring

- A corner is where the middle of the view meets the floor. Walls are never recognised, so blank ones are no problem.
- The floor is the largest level surface within 20 cm above the lowest one. Surfaces under 0.3 m², or under a tenth of the largest, do not count. When the floor changes, marked corners are worked out again.
- The ceiling is measured on the vertical line above a marked corner, or typed.
- Each corner has an ARCore anchor, so it follows when the phone corrects itself.
- A mark uses the steadiest 0.3 s of the last 0.7 s, because pressing the button shakes the phone.
- Corners become square only if no corner has to move further than twice its error. A room that is really out of square stays that way.

## What the first real scans changed (2026-12-26, POCO X4 GT, two rooms)

- "The lowest surface is the floor" was wrong. ARCore reported small false surfaces 9 to 27 cm below the real floor. In one room this made a wall 7 cm too long and the ceiling 15 cm too high.
- After the app was paused, ARCore reported good tracking for 25 s while it had lost every anchor. The scan now counts as lost until a known corner is back.
- Opposite walls agreed within 1 to 3 cm. That says marks are repeatable, not that the sizes are right: nothing has been compared with a tape yet.

## How exact

| Source | Value | Basis |
|---|---|---|
| Aiming by hand | 0.4° | Assumption |
| Height of the floor | 1 cm | Assumption |
| ARCore's idea of a metre | 3% | The specification's target, not measured |
| Tape measure | 0.5 cm | Assumption, decision 0003 |

A mark less certain than 5 cm is refused with "Step closer". The yellow disc on the floor has the size of the error.

## ARCore

- It is optional in the manifest, so phones without it can install the app and draw rooms.
- Google's terms ask for a notice with a link to its privacy policy. It is on the screen before the camera opens.
- Plane finding is on. Depth, light estimation and cloud features are off.

## Recordings

Builds other than release save each scan as text in the app's own external folder: positions, surfaces and marks, never images. `replay` runs one again on a computer and gives the same room, to the last digit.
