# 0012: Finding the room in depth images

Status: accepted, 2026-12-26. Tested on imaginary rooms. Real depth will change some numbers.

## How depth travels

Kotlin hands each raw depth image straight to Rust through a small JNI function (`DepthLink.kt` and `ffi/src/android.rs`). Dart only tells the camera which scan it belongs to. At most 12 images a second are used, and none while the phone stands still.

## Finding the walls

1. Points go into 4 cm cubes, at most 200,000. Near looks count more than far ones. A point that is later looked through was never there.
2. Points between 1.2 m and 2.3 m above the floor are seen from above. Wall lines are fitted with RANSAC, then by least squares. Upright surfaces that ARCore found are added.
3. Lines within 5 degrees of the main direction become square. Others stay slanted.
4. The lines cut the floor into areas. Each line of sight proves that the floor below it is inside the room, unless it passed through a wall or a door. The cheapest division into inside and outside is found exactly, as a minimum cut.
5. The border of the inside is the room. It is always closed, and works for L-shapes, steps and slanted walls.

## Guessed walls

Depth from motion sees little on blank walls. Where no wall was seen, the room ends where the view ended. Such a wall is marked as a guess:

- dashed in the scan, on the plan and in the list
- may be off by 15 cm (design assumption), which makes the walls that end at it uncertain, and every fit against it
- settled when the user measures a wall that ends at it, or says it is right

The app never presents a guessed wall as measured.

## What the first real scans changed (2026-12-26, POCO X4 GT)

- Depth images arrive later than the frame they belong to. Only a changed timestamp marks new data. Our first version threw them all away.
- A scan held too low gave an outline that left out part of the user's own path. An outline must now contain at least 80% of the way, and too little seen above 1.2 m asks the user to look higher.
- The ceiling was a blur, not a layer: 276 cm, where marked corners gave 283 to 302 cm. A ceiling without a clear layer is now asked for instead.

Joining pieces after a jump, and simpler outlines: see 0017.

## When there is no room

"Mark corners instead" continues in the same scan with the same floor. The specification also asks to keep good walls when moving to corner marking. That is not done yet: it would need marks that snap to found walls.

## Design assumptions, without a source

- Points with a raw confidence under 100 of 255, or further than 5 m away, are dropped.
- A corner between two seen walls is good to 3 cm, a ceiling to 3 cm.
- A wall seen along less than 35% of its length is a guess.
- Openings up to 1.4 m wide are doors. Wider ones join two rooms.

## Limits

- An opening to another room that was not looked through is drawn as wall. The user can mark it as a passage.
- A cupboard up to the ceiling looks like a wall, because it is one to the camera.
- Tested noise is 0.2% to 2% of the distance squared, in metres. Real depth may be worse.
