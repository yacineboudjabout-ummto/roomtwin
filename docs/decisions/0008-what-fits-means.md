# 0008: What "fits" means

Status: accepted, 2026-12-26

## The number

**Space to spare** is the total free space along one side of an item, on both ends together, minus the item. A desk pushed against a wall and the same desk in the middle of the gap give the same answer.

It is worked out for width, depth and height. The one with the least left after subtracting its uncertainty decides.

- Height is measured up to the ceiling, or to a shelf above the item. Things standing on the item do not count.
- Items are made of parts, so a chair goes under a desk, but not through its legs.
- Height only counts when less than 50 cm is left above the item. Design assumption.
- Rugs do not get in the way of anything.
- Next to a slanted wall the straight distance counts, never the longer one.

## The uncertainty

Added as the root of the sum of squares: each wall that bounds the space, the scale error over the whole span, and 0.5 cm for each item size. A stated furniture size is trusted no more than a tape measurement.

## The words

- **Fits / Tight / Doesn't fit** as in decision 0003.
- When rounding would make the sentence contradict its own numbers, such as "Fits with 1 cm, ±2 cm", it becomes **Tight**. Rounding can only make an answer less certain.
- **Being in the wrong place is not the same as not fitting.** An item that overlaps something, but has enough space, is told how far to move.
- **Which space is meant?** An overlap up to 30 cm deep is read as an attempt to use that gap, so the answer is about the gap: "10 cm too wide". Anything deeper was dropped on top of something, so the answer is to move it.
- **Under something.** When the middle of an item is under a desk or shelf and it reaches at most 15 cm into it, the answer is "too tall by", not "move it".
- Blocking a door, covering a window and sticking out past a desk are warnings beside the answer, not part of it.

## Delivery

The item is treated as a box, carried along any of its sides and leaned at any angle through the opening. It is an estimate: corridors, stairs, corners on the way and taking off the legs are ignored, and the screen says so.

## Design assumptions, without a source

- 60 cm in front of a door or passage must stay free.
- Furniture within 30 cm of a window's wall stands in front of it.
- Catalog sizes are common ones to start from, not any real product.
- The free height under a monitor is 12 cm.

## A mistake worth remembering

The first version decided part by part. A bookcase dropped on a bed was called "95 cm too wide", because its sides and shelves each chose their own way out. Tests with plain boxes could not see it. Overlaps are now decided for the item as a whole, and the tests use real furniture.
