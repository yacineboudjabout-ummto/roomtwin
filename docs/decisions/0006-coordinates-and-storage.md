# 0006: Coordinates, corner order and storage

Status: accepted, 2026-12-25

1. **Corner order.** Corners run counter-clockwise in the (x, z) plane, meaning positive signed area. With Y up, this looks *clockwise* when seen from above with z pointing towards the viewer. Anything that builds walls or draws the plan must follow the signed area, not the picture.
2. **Uncertainty on a room.** A room stores one corner error in metres and one relative scale error. Wall and area margins are calculated from them in Rust, never stored.
3. **Schema version 1** has projects, rooms, corners, openings, layouts, items and preferences. Clearance zones and light emitters are left out: the catalog (Phase 3) and lamps (Phase 6) will define their shape, and a migration adds them.
4. **Schema guard.** `drift_schemas/` keeps the exact shape of every version. A test fails if a table changes without a new version.
5. **No cloud backup.** Android copies app data to Google Drive unless told not to. It is switched off, because scans stay on the device.
6. **Inches stop at quarters.** Cairo has no glyphs for eighths, and a quarter inch is close to tape measure error anyway.
