#!/usr/bin/env bash
# Builds the web demo into app/build/web. Used by people and by GitHub.
set -euo pipefail
cd "$(dirname "$0")/../../app"
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run \
  --base-href /danasense/ -t lib/main_demo.dart
