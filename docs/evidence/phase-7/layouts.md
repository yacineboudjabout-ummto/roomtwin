# Layouts, checked

2026-12-26. Not yet run on a real phone.

![Three layouts for each of three rooms](nine-layouts.png)

Drawn from the engine's answers. Blue is the window, orange the door, red the front of each item. The numbers are ergonomics, movement, light, airflow and appearance.

| What | Result | How |
|---|---|---|
| Rules broken | none in 250 random rooms | The fit engine checks every item, and a second, separate walk test sends a person 50 cm wide to everything |
| Three different layouts | in 87 of 100 rooms | 7 very full rooms gave one or two, 6 gave none |
| Rooms with none | still none with 1000 instead of 300 tries | so the search did not give up too early |
| Same seed | same layouts | test |
| 10 items with sun | 0.4 to 0.5 s on this computer, 1.4 s on one core | `cargo run --release -p layout --example time` |
| Whole app on the emulator | suggested in 0.9 to 1.2 s with 4 items, then used | two runs, both passed |

Each rule was switched off on purpose. A blocked door went unseen at first; a test in a tight room now notices it. The other six were noticed.

Pictures also showed faults no test had looked for, and each has a test now: a bed turned with its head into the room counted as a new idea, a desk stood 40 cm off the wall, and two "different" layouts had bed and desk in the same place.

311 app tests pass, in three languages and at double text size.

## Not shown

- Speed on a phone. The target is 3 seconds for 10 items.
- Whether people like the layouts. Many weights are design assumptions.
- Radiators and vents, which the app does not know.
