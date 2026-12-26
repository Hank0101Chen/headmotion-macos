#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
ctest --test-dir build --output-on-failure
./script/test_mouse_look.sh

name=HeadMotion
xcodebuild -project "macos/$name.xcodeproj" -scheme "$name" -configuration Release \
  -derivedDataPath build/DerivedData ONLY_ACTIVE_ARCH=NO ARCHS="arm64 x86_64" \
  CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=YES build
app="build/DerivedData/Build/Products/Release/$name.app"
bash tests/bundle_test.sh "$app"
mkdir -p dist
archive=headmotion-macos.zip
/usr/bin/ditto -c -k --sequesterRsrc --keepParent "$app" "dist/$archive"
(cd dist && /usr/bin/shasum -a 256 "$archive" > SHA256SUMS.txt)
echo "dist/$archive"
