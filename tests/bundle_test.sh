#!/bin/bash
# Smoke-test exactly the resources shipped in the .app without touching Steam.
set -euo pipefail
app="${1:?app bundle required}"
root="$app/Contents/Resources/ETS2"
/usr/bin/codesign --verify --deep --strict "$app"
/usr/bin/lipo "$app/Contents/MacOS/SonyHeadTrackerETS2" -verify_arch arm64 x86_64
/usr/bin/lipo "$root/bin/sony_head_tracker_ets2.dylib" -verify_arch x86_64
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
game="$tmp/Euro Truck Simulator 2.app"
profile="$tmp/Test profile/controls_osx.sii"
plugins="$game/Contents/MacOS/plugins"
mkdir -p "$game/Contents/MacOS" "$(dirname "$profile")"
touch "$game/Contents/MacOS/eurotrucks2"
chmod +x "$game/Contents/MacOS/eurotrucks2"
run_setup() {
  /bin/bash "$root/script/install_ets2_plugin.sh" --skip-build --build-dir "$root/bin" \
    --game-app "$game" --controls "$profile" "$@"
}
echo malformed > "$profile"
if run_setup; then exit 1; fi
[[ ! -e "$plugins" ]]
cat > "$profile" <<'SII'
 config_lines[0]: "mix trackiron `trackir.device.active?0`"
 config_lines[1]: "mix trackiryaw `trackir.device.position.yaw?0`"
 config_lines[2]: "mix trackirpitch `trackir.device.position.pitch?0`"
 config_lines[3]: "mix trackirroll `trackir.device.position.roll?0`"
 config_lines[4]: "unrelated setting must survive"
SII
cp "$profile" "$tmp/original"
run_setup
run_setup
cmp "$profile.sony-head-tracker.backup" "$tmp/original"
[[ "$(grep -c 'sdk.sony_head_tracker' "$profile")" == 4 ]]
/usr/bin/codesign --verify "$plugins/sony_head_tracker_ets2.dylib"
cmp "$plugins/sony_head_tracker_ets2-SCS-SDK-LICENSE.txt" "$root/third_party/scs-sdk-1.14/LICENSE.txt"
run_setup --uninstall
[[ ! -e "$plugins/sony_head_tracker_ets2.dylib" ]]
cmp "$tmp/original" "$profile"
