#!/bin/bash
# Xcode invokes this before sealing the app. ETS2 loads an Intel Mach-O bundle
# even when the app itself runs natively on Apple Silicon.
set -euo pipefail
cd "$PROJECT_DIR/.."
dest="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH/ETS2"
mkdir -p "$dest/bin" "$dest/script" "$dest/third_party/scs-sdk-1.14"
plugin="$dest/bin/sony_head_tracker_ets2.dylib"
xcrun --sdk macosx clang++ -std=c++20 -O2 -arch x86_64 -mmacosx-version-min=10.13 \
    -bundle -Iinclude -Ithird_party/scs-sdk-1.14/include \
    src/ets2/ets2_input_plugin.cpp src/ets2_input_bridge.cpp src/math.cpp -o "$plugin"
/usr/bin/codesign --force --sign - --timestamp=none "$plugin"
install -m 755 script/{configure_ets2_profile,install_ets2_plugin}.sh "$dest/script/"
install -m 644 third_party/scs-sdk-1.14/LICENSE.txt "$dest/third_party/scs-sdk-1.14/"
