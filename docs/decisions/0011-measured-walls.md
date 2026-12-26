# 0011: Walls measured with a tape

Status: accepted, 2026-12-26

## One wall for the whole room

Typing the real length of one wall scales every wall, and the ceiling unless it was typed. Doors and windows keep their sizes, because they are always typed.

- The scale error becomes the error of that one measurement: two marks and a tape, divided by the length. It never gets worse.
- Corner errors stay. Scaling cannot repair a mark that was off.
- The app suggests the longest wall, and does not show its scanned length in the field, so nobody just confirms it.
- More than 10% away from the scan asks for confirmation. It usually means the wrong wall or a misread tape.

## A wall on its own

A typed wall is as exact as the tape, even in a scanned room. It stops being so as soon as an edit changes its length.

When an answer is "Tight" and one wall spans exactly the space in question, the app names it: "Measure wall 2 to be sure". This only works for a wall that joins both sides at right angles. Otherwise the advice stays general.

## Storage

Database version 2 adds `wall_typed` to each corner, for the wall that starts there. Existing rooms are kept.
