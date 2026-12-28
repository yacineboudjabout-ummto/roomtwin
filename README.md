# RoomTwin

[![CI](https://github.com/yacineboudjabout-ummto/roomtwin/actions/workflows/ci.yml/badge.svg)](https://github.com/yacineboudjabout-ummto/roomtwin/actions/workflows/ci.yml)

**Will this fit?** Scan a room with your phone, place furniture at true size, and get an honest answer before you buy it.

RoomTwin is an Android app built with Flutter, a layout and geometry engine in Rust, and ARCore. It works offline, and scans stay on the phone.

![Rooms, plan, 3D view and suggested layouts](docs/images/screens.png)

## What it does

- **Measures a room.** Mark the corners through the camera, or type the sizes. An automatic scan with depth images is there to try.
- **Says how sure it is.** Every scanned length carries its possible error, like `420 cm ±13 cm`. Measuring one wall with a tape corrects the whole room.
- **Places furniture at true size.** A catalog of 36 pieces, or your own sizes, in a plan and in 3D.
- **Answers "will this fit?"** with *Fits*, *Tight* or *Doesn't fit*, and says which wall to measure when it is tight. It also notices blocked doors and covered windows.
- **Shows real sunlight** for a place, date and time, with lamps at night and a warning about glare on screens.
- **Suggests three layouts** and explains each one with numbers from the room.
- **Exports** a PDF plan to scale, a picture, and a 3D model (GLB).
- **Speaks English, French and Arabic**, right to left where needed, in cm or inches, light or dark.

### The same room through a day

![Morning, noon, evening and night in 3D](docs/images/day.png)

### In French and Arabic

![Plan and layouts in French, rooms and list in Arabic](docs/images/languages.png)

## Examples

### An honest answer

A shelf of 305 cm along a wall of 310 cm. After a scan nobody can know yet. After measuring that wall, everybody can:

```console
$ cd engine && cargo run -q -p furniture --example fit
scanned : Tight, 5 cm to spare, give or take 9.7 cm
measured: Fits, 5 cm to spare, give or take 0.5 cm
```

This is all it takes in Rust:

```rust
let fit = check_fit(&room, &doors, &items, index, accuracy);
match fit.verdict {
    Verdict::Fits => println!("Fits, {:.0} cm to spare", fit.margin * 100.0),
    Verdict::Tight => println!("Measure wall {:?} first", fit.settled_by),
    Verdict::TooBig => println!("{:.0} cm too big", -fit.margin * 100.0),
}
```

The whole example is in [`fit.rs`](engine/furniture/examples/fit.rs).

### Reasons, not just a score

What the app says about one suggestion for a bedroom:

> **Better than now**
> - Solves 5 problems of the room as it is now
> - Desk next to a window: the desk gets more daylight
> - The space for the chair grows from 30 cm to 92 cm
> - More light reaches the screen from the side

The search never breaks a rule: nothing overlaps, doors open fully, and a way leads from the door to everything people use. The same seed always gives the same layouts.

```bash
cd engine
cargo run --release -p layout --example time -- 3       # three searches with 10 items
cargo run --release -p layout --example survey -- 100   # 100 rooms: what was found?
```

### A room as a 3D file

```bash
cd engine
cargo run -p export --example sample -- room.glb        # for any program that reads GLB
```

### A plan on paper

<img src="docs/images/pdf.png" alt="A plan to scale with sizes, scale bar and north arrow" width="420">

## Build it

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50.4, [Rust](https://rustup.rs) (the right version installs itself), and the Android SDK with its NDK.

```bash
git clone https://github.com/yacineboudjabout-ummto/roomtwin.git
cd roomtwin/app
flutter run --profile      # with a phone connected
```

- The first build downloads the 3D library, about 54 MB.
- Scanning needs a [phone with ARCore](https://developers.google.com/ar/devices). Everything else also works on an emulator.
- No phone at hand? Choose **Open the sample room** on the first screen.

### Check it

```bash
tool/check.sh              # format, lint and all tests
tool/check.sh engine       # or one part: engine, server, core, scanner, app, generated
```

There are 296 tests for the engine and 420 for the app.

## How it is built

```mermaid
flowchart LR
  A["app<br>Android, 3D, camera"] --> C["roomtwin_core<br>screens, state, database"]
  A --> S["room_scanner<br>Kotlin, ARCore"]
  C -- flutter_rust_bridge --> E["engine<br>Rust"]
  C -. "only if turned on" .-> V["server<br>optional assistant"]
```

| Folder | What is inside |
|---|---|
| [`app/`](app) | Android app, 3D renderer ([Thermion](https://pub.dev/packages/thermion_flutter), based on Filament), tests on a device |
| [`packages/roomtwin_core/`](packages/roomtwin_core) | Screens, state (Riverpod), storage (Drift), translations |
| [`packages/room_scanner/`](packages/room_scanner) | Kotlin plugin around ARCore. Knows nothing about rooms |
| [`engine/`](engine) | Rust: geometry, fit, layouts, sun, scan reconstruction, 3D export |
| [`server/`](server) | Optional: turns a wish like "cozy, with more floor space" into settings for the layout engine. Off unless you turn it on, and it needs your own API key |
| [`docs/`](docs) | [Decisions](docs/decisions) and [measurements](docs/evidence) |

## Measured on a phone

POCO X4 GT, Android 14, one run. [All results](docs/evidence/phase-9/quality.md)

| | Result |
|---|---|
| 3D view with 15 items | 144 frames a second |
| Dragging furniture on the plan | 94 frames a second |
| Three layouts for 10 items | under half a second |
| Opening a saved room | 0.03 to 0.15 s |

## Not there yet

- **No scan has been compared with a tape measure.** The errors shown are assumptions. Two scans of the same room agreed within them.
- Automatic scanning is unreliable on the phone tested: 3 of 8 scans were usable, against 5 of 5 with marked corners.
- Sunlight and compass were checked against published sun positions, but not in a real room.
- The time slider sometimes reacts late: 2 of 30 moves had no answer within a second.
- Real answers of the optional assistant have not been tested.
- Android only. An iPhone version needs a Mac.

RoomTwin helps to arrange furniture. Measure again before you build or cut anything.

## Licence

[MIT](LICENSE). The Cairo font in the app has its own licence, the [SIL Open Font License](packages/roomtwin_core/assets/fonts/Cairo-OFL.txt).
