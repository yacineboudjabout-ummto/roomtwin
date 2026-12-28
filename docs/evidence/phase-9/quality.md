# Files, access and speed, checked

2026-12-28. The speed was measured on a POCO X4 GT (Android 14, 144 Hz). Lengths are not compared with a tape, and lost edits were only tested on the emulator.

![3D view, plan and lists on paper, sharing](screens.png)

The look was changed afterwards (decision 0016):

![First screen, plan at night, 3D, catalog, list in Arabic, scanning](look.png)

## Files

| What | Result | How |
|---|---|---|
| 3D model | no errors or warnings | Khronos glTF validator 2.0.0-dev.3.10, a room with all 30 kinds of furniture |
| Sizes in the 3D model | exact | read back with another library, in tests |
| Walls on paper | within 0.01 mm of the scale, in cm and inches | read from the PDF, in tests |
| Scale bar | true to 1 mm in the room | read from the PDF, in tests |
| PDF opens | in Poppler, MuPDF and Ghostscript | by hand |
| Picture of the 3D view | right way up, not mirrored, not see-through | on the emulator, with a red box in one corner |
| Save and share | four files saved through Android's own window, share sheet opened | on the emulator |

Three faults were put in on purpose: a bar 5% too long, a plan 1% too large, furniture turned the wrong way. All were noticed. Looking at the pages found four more that tests had missed: pale text, cut wall corners, a scale that wasted the page, and no word about a blocked door.

## Access

Every screen passes with double text size, in three languages, light and dark: 48 dp buttons, names for screen readers, contrast. Furniture and the 3D view work with single taps. On a phone held sideways the room was 14 pixels high; now it is over 120.

Nobody has used it with TalkBack yet.

## Speed

| Target | POCO X4 GT | Emulator here |
|---|---|---|
| 3D with 15 items at 60 fps, never under 30 | 144 by day and with lamps, slowest second 141 | 60 (its limit) |
| Dragging on the plan, the same target | 94, slowest second 73 | 60 (its limit) |
| Time slider under 50 ms | middle 20 ms, 9 of 10 under 45 ms. **Worst 390 ms, and 2 of 30 gave no answer within a second** | middle 25 ms, worst 348 ms |
| Open a saved room under 2 s | 0.03 to 0.15 s | 0.06 s |
| First 3D picture | 1.4 s | 1.4 s |
| Three layouts for 10 items under 3 s | 0.42 to 0.45 s | 0.4 to 0.5 s |
| Save an edit | middle 3 ms, worst 8 ms | middle 2 ms, worst 7 ms |
| Make a PDF, picture, 3D model | 2.0 s, 1.3 s, 5 ms | 0.7 s, 0.2 s, 2 ms |
| Wall length within 3%, or 1% when corrected | not compared with a tape | no camera |

One run, by `app/integration_test/speed_test.dart`. The slow slider answers are not explained. The first move after opening is always slow, probably because shaders are made then.

## Crash

The app killed itself 0 to 100 ms after an edit appeared, ten times. Before: 2 edits lost. With the faster way of writing (WAL): none lost. Saving takes 2 to 7 ms on the emulator. An edit in those few milliseconds can still be lost, and in a slow debug build it was. Finished saves are always on the disk; a test copies the files while the app runs.
