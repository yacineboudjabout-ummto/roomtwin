#!/usr/bin/env bash
# Every check that must pass before work is called finished. CI runs the same.
# Usage: tool/check.sh [engine|core|scanner|app|generated]   (no argument runs all)
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.cargo/bin:$PATH"

engine() (
  cd engine
  cargo fmt --all --check
  cargo clippy --workspace --all-targets --locked -- -D warnings
  cargo test --workspace --locked
)

core() (
  cd packages/roomtwin_core
  flutter pub get --enforce-lockfile
  dart format --output=none --set-exit-if-changed hook lib test
  flutter analyze
  flutter test
)

# The Kotlin test needs `flutter build apk` or `flutter run` to have run once.
scanner() (
  cd packages/room_scanner
  flutter pub get --enforce-lockfile
  dart format --output=none --set-exit-if-changed lib pigeons
  flutter analyze
  cd ../../app/android
  ./gradlew -q :room_scanner:testDebugUnitTest
)

app() (
  cd app
  flutter pub get --enforce-lockfile
  dart format --output=none --set-exit-if-changed lib integration_test
  flutter analyze
)

# Generated files are committed, so they must match their sources.
generated() (
  cd packages/roomtwin_core
  flutter pub get --enforce-lockfile
  flutter gen-l10n
  dart run build_runner build
  flutter_rust_bridge_codegen generate
  dart format lib/src/l10n/generated lib/src/engine/generated > /dev/null
  (cd ../room_scanner && flutter pub get --enforce-lockfile && dart run pigeon --input pigeons/messages.dart && dart format lib > /dev/null)
  git diff --exit-code -- . ../../engine ../room_scanner
)

if [ $# -eq 0 ]; then
  engine && core && scanner && app && generated
else
  "$1"
fi
