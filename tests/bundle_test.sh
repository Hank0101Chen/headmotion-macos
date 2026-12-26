#!/bin/bash
set -euo pipefail
app="${1:?app bundle required}"
/usr/bin/codesign --verify --deep --strict "$app"
/usr/bin/lipo "$app/Contents/MacOS/HeadMotion" -verify_arch arm64 x86_64
[[ ! -e "$app/Contents/Resources/ETS2" ]]
[[ -f "$app/Contents/Resources/sony-head-tracker-LICENSE.txt" ]]
