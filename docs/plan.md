# RoomTwin plan

Each phase ends with a runnable app and evidence.

## Order of work

| Phase | First thing to prove | Main risk |
|---|---|---|
| 1 Foundation (done) | Dart calls a tested Rust function on Android | Rust bridge on Flutter 3.50 is unproven here |
| 2 Draw a room (done) | Typed sizes become a closed, valid outline in 2D and 3D | Hidden walls must still block the sun |
| 3 Furnish (done) | Fit results match hand-calculated cases | Users trusting a wrong answer |
| 4 Tap corners | One real wall, compared with a tape measure | Tapping precision; needs a real phone |
| 5 Depth scan | Synthetic rooms with noise and clutter | Weak depth on plain white walls |
| 6 Light | Sun angles match published values | Frame rate with shadows and lamps |
| 7 Layouts (built) | Property tests: no hard rule is ever broken | Three results that are truly different |
| 8 iOS | Blocked without a Mac | Skipped without one |
| 9 Finish (built, phone not measured) | Every quality target measured on a phone | Performance found too late |
| 10 Assistant (built, no real AI answer yet) | App works fully with it off | Optional |

Performance is measured on a real phone from Phase 2 onward, not only in Phase 9.

## Phase 1 in detail

1. Rust workspace: `geometry`, `reconstruct`, `layout`, `sun`, `ffi`. The first tested function is signed polygon area with winding order, which every later phase uses.
2. Flutter app in `app/`, with routing, theme tokens from decision 0004, English, French and Arabic files, and cm and inch formatting.
3. Bridge: Dart calls the Rust function. One integration test runs it on the emulator.
4. Data model and Drift schema version 1, with a migration test harness from the first commit.
5. `SceneRenderer` interface with the Thermion implementation behind it.
6. CI on GitHub Actions: format, lint, Rust tests, Flutter tests, Android debug build.

Done when the app runs, Dart calls the tested Rust function, and all checks pass.

## Where the specification needs an adjustment

1. **Scan accuracy against the core promise.** See decision 0003. A 3% scan cannot answer a 4 cm question. The app will say so and ask for the one measurement that settles it.
2. **15-second scan.** Google states depth is most accurate from about 0.5 to 5 m, and improves with movement. We treat 15 seconds as a goal for a small, textured room and let coverage decide when to stop.
3. **Hiding walls.** A wall hidden from the camera must still cast shadow. See decision 0001.
4. **LED strips.** The specification's approach (emissive strip, bloom, a few small lights) is right. The number of lights has to be set from phone measurements.
5. **Depth scanning on the test phone.** The Redmi Note 8 Pro supports ARCore, but Google's device list does not show Depth API support for it. Tier C (Phase 4) can be tested on it. Tier B (Phase 5) needs another phone for its recorded scan; synthetic tests still work.
6. **iOS.** This computer runs Linux, so Phase 8 cannot be built or tested here.

## Ergonomics sources found so far

- Screen distance 50 to 100 cm: OSHA eTool, Computer Workstations, Monitors.
- Screen at right angles to windows: OSHA eTool, Workstation Environment.
- Walkway width 91.5 cm: 2010 ADA Standards, 403.5.1.
- Chair space behind a desk, 91 cm: only planning guides of furniture shops, no standard. See decision 0014.
