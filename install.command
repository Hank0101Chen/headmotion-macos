#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
"$ROOT_DIR/script/install_ets2_plugin.sh" --skip-build --build-dir "$ROOT_DIR/bin" "$@"
