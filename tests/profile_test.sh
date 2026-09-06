#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FIXTURE_DIR="$(mktemp -d)"
trap 'rm -rf "$FIXTURE_DIR"' EXIT
CONTROLS="$FIXTURE_DIR/controls_osx.sii"
cat > "$CONTROLS" <<'SII'
SiiNunit
{
 controls: sample {
 config_lines[0]: "mix trackiron `trackir.device.active?0`"
 config_lines[1]: "mix trackiryaw `trackir.device.position.yaw?0`"
 config_lines[2]: "mix trackirpitch `trackir.device.position.pitch?0`"
 config_lines[3]: "mix trackirroll `trackir.device.position.roll?0`"
 config_lines[4]: "unrelated setting must survive"
 }
}
SII
cp "$CONTROLS" "$FIXTURE_DIR/original"
"$ROOT_DIR/script/configure_ets2_profile.sh" install "$CONTROLS"
cmp "$FIXTURE_DIR/original" "$CONTROLS.sony-head-tracker.backup"
/usr/bin/grep -q 'sdk.sony_head_tracker.active' "$CONTROLS"
"$ROOT_DIR/script/configure_ets2_profile.sh" install "$CONTROLS"
cmp "$FIXTURE_DIR/original" "$CONTROLS.sony-head-tracker.backup"
"$ROOT_DIR/script/configure_ets2_profile.sh" uninstall "$CONTROLS"
cmp "$FIXTURE_DIR/original" "$CONTROLS"
