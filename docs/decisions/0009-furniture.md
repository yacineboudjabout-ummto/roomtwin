# 0009: Furniture shapes and handling

Status: accepted, 2026-12-26

1. **One source of shape.** Rust builds each item from parts. The 3D view, the plan symbol, the catalog picture and the collision check all use the same parts, so what you see is what is checked.
2. **Resizing** changes the space between parts. Legs, tops and frames keep their thickness.
3. **An overlap is allowed.** Dragging a desk into a niche that is too small shows by how much. Blocking the drag would hide the answer people came for.
4. **Clicking on.** Within 12 pixels, and at most 15 cm, an item clicks onto walls, furniture and the edges of nearby furniture. Otherwise it lands on whole centimetres.
5. **Things on a desk** move, turn and rise with it.
6. **In 3D only the selected item moves.** Anywhere else a drag walks around, so nobody shifts furniture by accident.
7. **Furniture wins over room corners** when both are under the finger. Moving a desk out of a corner must never reshape the room.
8. **No schema change.** Items were in schema 1. A room uses its first layout until Phase 7 adds more.
9. **Unknown catalog ids** from a newer version are shown as plain boxes of the right size.

## Not done yet

- Clearance around furniture, such as wardrobe doors and chair space, comes with the layout engine (Phase 7).
- Lamps and LED strips are shapes only. They give light in Phase 6.
- The list can add, size, turn and remove furniture, but not move it. That gap has to close in Phase 9 (accessibility).
