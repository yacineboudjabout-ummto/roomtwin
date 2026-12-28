# Three scans that went wrong

POCO X4 GT, 2026-12-28. First impression: "a disaster", "it loses the track", "zoomed a lot".

![Above: as the phone saw it, first red, last blue, jumps in pink. Below: joined, with the found outline in red](joined-scans.png)

| Recording | Tracking good | Jumps over 8 cm | Before | After |
|---|---|---|---|---|
| 11:04, 26 s | 88% | 2 | no room, held too low | no room, held too low |
| 11:05, 125 s | 98% | 5, up to 45 cm | 7 walls | 4 walls: 354, 389, 274 and 397 cm |
| 11:07, 256 s, automatic part | 94% overall | 8, up to 39 cm | 11 walls | 617 by 336 cm, one long side with a slight bend |
| 11:07, marked corners | | | four corners marked, ceiling refused 5 times | 624 by 342 cm, ceiling 285 cm |
| 26 December, 11:49 | | none | 156 by 489 cm | the same |

The automatic and the marked result of the long room agree within 2%. That shows they fit together, not that they are right: nothing was compared with a tape.

The ceiling of the long room is 270 cm from depth and 285 cm from the surface ARCore found. Earlier scans gave 283 and 288 cm.

## The same evening, with the new version

Three automatic scans, all given up.

| Recording | Jumps over 6 cm | Result |
|---|---|---|
| 12:48, 93 s | 3, up to 41 cm | too little seen |
| 12:49, 66 s | 5, up to 70 cm | walls do not close |
| 12:50, 49 s | 1, 16 cm | 382 by 313 cm, half of it guessed |

So marking corners became the way a scan begins (decision 0017).

## Not shown

- Marking corners from the middle of a room, on the phone.
- Whether the wider camera picture helps.
