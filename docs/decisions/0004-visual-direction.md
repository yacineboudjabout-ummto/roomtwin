# 0004: Visual direction

Status: proposed, 2026-12-25. Open `docs/design/direction.html` in a browser to see it.

**Idea.** The table where someone plans before cutting. Light theme is cool drafting film with graphite lines. Dark theme is the deep green of a cutting mat.

**Signature: the tolerance line.** Each dimension that decides a fit draws its ± range as a tape-yellow band, at the same scale as the gap. The edge is clear of the band, inside it, or past it. An icon and words say the same thing.

| Token | Light | Dark | Use |
|---|---|---|---|
| Background | `#E6ECEB` | `#12312B` | behind the room |
| Sheet | `#F7FAF9` | `#1B4039` | dock, dialogs |
| Ink | `#1D2B2A` | `#EDF4F1` | text, walls |
| Pencil | `#53625F` | `#A9C0B9` | secondary text, outlines |
| Mat green | `#17594C` | `#8FD6BF` | actions, selection |
| Tape yellow | `#F3C433` | `#F3C433` | uncertainty only, never text |
| Redline | `#B3261E` | `#FFA79B` | collisions, destructive actions |

Every text colour has at least 5.4:1 contrast on both surfaces (computed). Tape yellow is 1.4:1 on the light background, so it is only ever a fill behind ink.

**Type.** Cairo (SIL OFL) for all three languages. Its digits share one width, checked in the font file, so live numbers do not jitter. Weights 400, 600, 700. Sizes 14, 16, 18, 22, 28, 44.

**Space.** 4, 8, 12, 16, 24, 40, 56. Touch targets are at least 48 dp.

**Right to left.** Controls mirror. The floor plan does not, because it shows a real place.

**Motion.** Under 200 ms, only in answer to a touch. Reduced motion switches to instant changes.
