# 0007: Drawing and editing a room

Status: accepted, 2026-12-25

1. **Rust owns the rules.** Every edit goes through `RoomShape`, which returns a valid room or a reason. The screens never repair a room themselves.
2. **Typing a wall length** slides the next wall along, so right angles stay right angles.
3. **Doors and windows stay where they are** when a wall moves. If their place disappears they slide to the nearest one, and the edit is refused only when the wall is too short.
4. **Limits that catch typing mistakes.** Walls from 10 cm to 50 m, ceilings from 1.5 m to 10 m. Design assumption. Typing metres where centimetres are expected is caught, not guessed.
5. **Dragging counts as typing.** The user sees the number they drag to, rounded to 1 cm or lined up with a neighbour. In a drawn room it gets the same ±0.5 cm as a typed length. In a scanned room (Phases 4 and 5) dragging must not make the room look more certain.
6. **Undo lives in memory**, up to 100 steps, and each step is saved like any edit. Closing the room forgets the steps, not the room.
7. **Hiding near walls.** Wall faces point into the room and the renderer skips back faces, so walls between the camera and the room vanish without any work per frame. Separate invisible blockers, facing both ways, keep the sun out. Ray tests check that light enters only through openings.
8. **The list does everything the plan does**, except adding and removing corners and openings. That gap has to close in Phase 9 (accessibility) at the latest.
9. **The 3D view shows shape, not light.** It uses soft light only. Sun and lamps arrive in Phase 6, so nothing here should be read as daylight.
