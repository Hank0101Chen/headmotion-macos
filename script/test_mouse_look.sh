#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
xcrun swiftc -swift-version 6 -module-cache-path build/swift-test-cache \
  macos/App/MouseLook.swift tests/mouse_look_tests.swift -o build/mouse-look-tests
build/mouse-look-tests
