#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cmake -S "$ROOT_DIR" -B "$ROOT_DIR/build" -DCMAKE_BUILD_TYPE=Release
cmake --build "$ROOT_DIR/build" --parallel
ctest --test-dir "$ROOT_DIR/build" --output-on-failure
PACKAGE="$ROOT_DIR/dist/sony-head-tracker-ets2-macos"
mkdir -p "$PACKAGE/bin" "$PACKAGE/script" "$PACKAGE/third_party/scs-sdk-1.14"
/usr/bin/ditto "$ROOT_DIR/build/ETS2Companion.app" "$PACKAGE/ETS2Companion.app"
cp "$ROOT_DIR/build/sony_head_tracker_ets2.dylib" "$PACKAGE/bin/"
cp "$ROOT_DIR/script/"{install_ets2_plugin,uninstall_ets2_plugin,configure_ets2_profile}.sh "$PACKAGE/script/"
cp "$ROOT_DIR/third_party/scs-sdk-1.14/LICENSE.txt" "$PACKAGE/third_party/scs-sdk-1.14/"
cp "$ROOT_DIR/"{README.md,README.zh-TW.md,LICENSE,install.command,uninstall.command} "$PACKAGE/"
/usr/bin/codesign --force --sign - --timestamp=none "$PACKAGE/ETS2Companion.app"
/usr/bin/codesign --force --sign - --timestamp=none "$PACKAGE/bin/sony_head_tracker_ets2.dylib"
/usr/bin/ditto -c -k --sequesterRsrc --keepParent "$PACKAGE" "$PACKAGE.zip"
(cd "$ROOT_DIR/dist" && /usr/bin/shasum -a 256 sony-head-tracker-ets2-macos.zip > SHA256SUMS.txt)
echo "$PACKAGE.zip"
