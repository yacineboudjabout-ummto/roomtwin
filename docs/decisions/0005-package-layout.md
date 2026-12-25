# 0005: Screens and logic live apart from the renderer

Status: accepted, 2026-12-25

## Decision

- `packages/roomtwin_core/` holds screens, state, storage, translations and engine access. It knows only the `SceneRenderer` interface.
- `app/` holds the Android project, `main.dart`, the Thermion implementation, and tests that need a device.

This changes the specification's layout, which put features inside `app/lib/`.

## Why

`flutter test` compiles the native code of every package it can reach. With Thermion in reach, the first test needs a C++ compiler and a separate Filament download for the PC. On this computer no test could run at all.

With the split, the core suite runs against real Rust and real SQLite in a few seconds.

It also enforces the renderer boundary: core cannot import Thermion, because it does not depend on it.

## Cost

Code that touches Thermion is only tested on a device or emulator. CI builds it but does not run it.
