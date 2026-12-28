# 0017: Scans that jump, and a wider picture

Status: accepted, 2026-12-28. Tried on the phone the same day: automatic scans were still bad.

## Pieces

ARCore corrects itself. Between two images the phone can seem to jump 45 cm and turn 17 degrees. After a long loss it may even start a new world and still call its tracking good.

- A jump is a movement no hand can make: more than 6 cm or 5 degrees away from where the last movement leads, one image later.
- Each jump starts a new piece. Pieces are laid on top of each other where walls and furniture agree, seen from above. After a jump the search goes 1.2 m and 26 degrees far, after a loss 1.5 m and 34 degrees.
- A piece moves only if clearly more of it fits then. One that fits nowhere is left out.

ARCore's own anchors could do this too. Our recordings hold none, so that could not have been checked.

## Simpler outlines

Noise and furniture cut notches into the outline. Now every corner has to be worth 45 cm of unseen wall, and a slanted wall 50 cm more. The numbers are design assumptions, tuned on five real scans.

## Marking corners comes first

With the joined pieces and simpler outlines, three more automatic scans on the phone gave no room twice, and once a room of which half was guessed. Over all recordings from the POCO X4 GT, run with this engine:

| Way | Scans | Outline finished |
|---|---|---|
| Marked corners | 5 | 5 |
| Automatic | 8 | 3 |

A ninth automatic recording does not count: an early fault of the app threw its depth away.

Depth on this phone is guessed from movement. It is weak on plain walls, and when the user turns without walking. So a scan now begins with marking corners. "Try automatic scan" is offered until the first mark.

Corners may be marked from about 5 m away, not 3 m: up to 12 cm of error, which is shown. Most rooms can then be marked from the middle.

## Marked corners

- Once the outline is closed, losing the way no longer matters: the room is kept, and the ceiling is measured in the new world.
- A ceiling of at least 1.5 m² that the phone finds by itself is taken. Undo removes it.
- The ceiling can be marked above any wall, not only above a corner. When the phone finds its marks again, aiming works again. Until then only typing the height is offered.
- When every mark is lost for more than 6 seconds, the screen offers a new start.

## The picture

ARCore gives a sharp picture for the screen, cut to 16:9, and a small one for computers. Filling a tall screen cut the sharp one again. On the POCO X4 GT that left 35 of about 54 degrees across.

The screen now shows all of whichever picture is wider: the sharp one in the middle, the small, softer one at the sides. Words and buttons stand below it. Depth still comes from the 16:9 part.

The ultra-wide lens is not used. ARCore chooses the lens, and its documentation does not mention ultra-wide ones. Test builds write down which lenses ARCore offers: on the POCO X4 GT only the main one, with a 1920 x 1080 picture for the screen and 640 x 480 as the only full one for computers.
