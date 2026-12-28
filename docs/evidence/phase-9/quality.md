# Files, access and speed, checked

2026-12-28. The targets of section 11 are for a phone. **They are not measured on a phone yet.**

![3D view, plan and lists on paper, sharing](screens.png)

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

| Target | Emulator on this computer | Phone |
|---|---|---|
| Room with 15 items at 60 fps, never under 30 | 60 by day and with lamps | not measured |
| Time slider under 50 ms | 25 ms, first move 348 ms | not measured |
| Open a saved room under 2 s | 0.06 s, first 3D picture 1.4 s | not measured |
| Three layouts for 10 items under 3 s | 0.4 to 0.5 s | not measured |
| Nothing lost after a crash | see below | not measured |
| Wall length within 3%, or 1% when corrected | no camera | not compared with a tape |

The emulator uses the graphics card of this computer. Its numbers only show that the test works.

## Crash

The app killed itself 0 to 100 ms after an edit appeared, ten times. Before: 2 edits lost. With the faster way of writing (WAL): none lost. Saving takes 2 to 7 ms on the emulator. An edit in those few milliseconds can still be lost, and in a slow debug build it was. Finished saves are always on the disk; a test copies the files while the app runs.
