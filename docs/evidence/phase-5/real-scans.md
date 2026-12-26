# Automatic scans on a real phone

POCO X4 GT, Android 14, 2026-12-26. ARCore sent 160 x 90 pixels of depth, about 10 times a second. Before calibration, and without any tape measurement.

![Two scans from above](from-above.png)

Black and orange: surfaces the phone saw, above and below 1.2 m. Blue: where the user walked. Green: upright surfaces from ARCore. Red: the outline of the first version. Left: 11:49. Right: 11:46.

## 11:49, the long room: works

| | Automatic | Marked corners, earlier scans |
|---|---|---|
| Width | 156 cm | 156, 157, 153 cm |
| Length | 489 cm | 378 cm, or 491 cm with a side part |
| Ceiling | not clear, so the app asks | 283 to 302 cm |

That the two lengths belong together is inferred from the 11:36 scan, which has walls of 381 cm and 110 cm in line, 491 cm in all.

The side part was not walked into, so its opening is drawn as wall.

## 11:46: refused now

The phone was held low, and almost nothing above 1.2 m was seen. The first version still drew an outline with 8 walls. The corrected engine answers "look higher". This was tested on the recording, not yet on the phone.

## What this does not show

- Whether the sizes are true. No scan has been compared with a tape.
- How it does in other rooms, or with blank white walls.
