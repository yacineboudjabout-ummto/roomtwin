# 0002: Stack and pinned versions

Status: accepted, 2026-12-25. Updated in Phase 1.

Versions were read from pub.dev, crates.io and Google Maven on 2026-12-25. The Dart set was resolved together with `flutter pub get` on Flutter 3.50.4. Resolving is not proof that everything builds; Phase 1 proves that.

| Area | Choice | Version |
|---|---|---|
| Flutter / Dart | stable | 3.50.4 / 3.14.4 |
| Rust | stable | 1.101.0 |
| Rust bridge | `flutter_rust_bridge` | 2.13.0 (2.14 is beta) |
| State | `flutter_riverpod` | 3.5.0 |
| Routing | `go_router` | 18.2.1 |
| Database | `drift`, `drift_flutter` | 2.36.0, 0.3.1 |
| SQLite | `sqlite3` | 3.5.2, held back by Thermion |
| Platform channel | `pigeon` | 31.1.0 |
| Android AR | `com.google.ar:core` | 1.58.0 |
| Engine math | `glam` with `f64` types | 0.34.4 |
| Property tests | `proptest` | 1.12.0 |
| Seeded random | `rand_chacha` | 0.10.1 |
| Sun position | `solar-positioning` | 0.8.1 |

## Notes

- **`hooks` conflict.** Thermion 0.8.0 needs `hooks ^1.0.0` and holds `sqlite3` at 3.5.2 (latest is 3.9.4). Thermion's repository moved to `hooks 2` on 2026-12-24, so its next release should lift this.
- **`material_ui`.** Material widgets now live in their own package. We use it for accessible behaviour (sliders, dialogs, text fields) under our own theme.
- **Sun position.** The crate implements NREL's SPA algorithm. We wrap it rather than write our own, and still test against published reference values.
- **`flutter_compass` rejected.** Last release was November 2024. Heading will come from our own `room_scanner` plugin.
- **Rust packaging.** Dart build hooks work, so Cargokit is not needed. `flutter_rust_bridge_hooks` 2.13.0 needs `hooks 2`, which Thermion blocks, so our hook uses the builder beneath it: `native_toolchain_rust` 1.0.4.
- **No `alchemist`.** Flutter's own golden tests are enough for one drawing.
- **No `riverpod_generator`.** A handful of providers do not justify another code generator.
