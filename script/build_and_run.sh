#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
/usr/bin/pkill -x ETS2Companion || true
cmake -S "$ROOT_DIR" -B "$ROOT_DIR/build" -DCMAKE_BUILD_TYPE=Release
cmake --build "$ROOT_DIR/build" --target ETS2Companion --parallel
/usr/bin/codesign --force --sign - --timestamp=none "$ROOT_DIR/build/ETS2Companion.app"
/usr/bin/open "$ROOT_DIR/build/ETS2Companion.app"
if [[ "${1:-}" == "--verify" ]]; then
  sleep 1
  /usr/bin/pgrep -x ETS2Companion
fi
