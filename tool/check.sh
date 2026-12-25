#!/usr/bin/env bash
# Every check that must pass before work is called finished. CI runs the same.
# Usage: tool/check.sh [engine|core|app|generated]   (no argument runs all)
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
  git diff --exit-code -- . ../../engine
)

if [ $# -eq 0 ]; then
  engine && core && app && generated
else
  "$1"
fi
