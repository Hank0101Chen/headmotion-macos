#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build/ets2-plugin"
GAME_APP="${ETS2_APP:-}"
CONTROLS="${ETS2_CONTROLS:-}"
MODE="install"
SKIP_BUILD=0

usage() {
  cat <<'USAGE'
usage: ./script/install_ets2_plugin.sh [options]

Options:
  --game-app PATH   Path to Euro Truck Simulator 2.app
  --controls PATH   Path to the active profile's controls_osx.sii
  --build-dir PATH  CMake build directory
  --skip-build      Install an already-built plugin
  --uninstall       Remove the plugin and restore the four TrackIR mixes
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --game-app)
      GAME_APP="${2:?missing path after --game-app}"
      shift 2
      ;;
    --controls)
      CONTROLS="${2:?missing path after --controls}"
      shift 2
      ;;
    --build-dir)
      BUILD_DIR="${2:?missing path after --build-dir}"
      shift 2
      ;;
    --skip-build)
      SKIP_BUILD=1
      shift
      ;;
    --uninstall)
      MODE="uninstall"
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if /usr/bin/pgrep -x eurotrucks2 >/dev/null 2>&1; then
  echo "Quit Euro Truck Simulator 2 before installing or uninstalling the input plugin." >&2
  exit 3
fi

if [[ -z "$GAME_APP" ]]; then
  game_candidates=(
    "$HOME/Library/Application Support/Steam/steamapps/common/Euro Truck Simulator 2/Euro Truck Simulator 2.app"
  )
  for candidate in "${game_candidates[@]}"; do
    if [[ -d "$candidate" ]]; then
      GAME_APP="$candidate"
      break
    fi
  done
fi
if [[ ! -x "$GAME_APP/Contents/MacOS/eurotrucks2" ]]; then
  echo "Euro Truck Simulator 2.app was not found. Pass --game-app PATH." >&2
  exit 4
fi

if [[ -z "$CONTROLS" ]]; then
  ETS2_HOME="$HOME/Library/Application Support/Euro Truck Simulator 2"
  controls_candidates=()
  for profile_root in "$ETS2_HOME/steam_profiles" "$ETS2_HOME/profiles"; do
    if [[ -d "$profile_root" ]]; then
      while IFS= read -r -d '' candidate; do
        controls_candidates+=("$candidate")
      done < <(/usr/bin/find "$profile_root" -mindepth 2 -maxdepth 2 -name controls_osx.sii -print0)
    fi
  done

  if [[ ${#controls_candidates[@]} -eq 1 ]]; then
    CONTROLS="${controls_candidates[0]}"
  elif [[ ${#controls_candidates[@]} -eq 0 ]]; then
    echo "No ETS2 controls_osx.sii was found. Start ETS2 once or pass --controls PATH." >&2
    exit 5
  else
    echo "More than one ETS2 profile was found. Pass --controls with the profile to change:" >&2
    printf '  %s\n' "${controls_candidates[@]}" >&2
    exit 5
  fi
fi

"$ROOT_DIR/script/configure_ets2_profile.sh" check "$CONTROLS"

PLUGIN_DIR="$GAME_APP/Contents/MacOS/plugins"
INSTALLED_PLUGIN="$PLUGIN_DIR/sony_head_tracker_ets2.dylib"
INSTALLED_SDK_LICENSE="$PLUGIN_DIR/sony_head_tracker_ets2-SCS-SDK-LICENSE.txt"

if [[ "$MODE" == "uninstall" ]]; then
  "$ROOT_DIR/script/configure_ets2_profile.sh" uninstall "$CONTROLS"
  /bin/rm -f "$INSTALLED_PLUGIN" "$INSTALLED_SDK_LICENSE"
  echo "Removed ETS2 input plugin: $INSTALLED_PLUGIN"
  exit 0
fi

if ! /bin/mkdir -p "$PLUGIN_DIR"; then
  echo "macOS denied changes inside Euro Truck Simulator 2.app." >&2
  echo "Allow Sony Head Tracker ETS2 or your terminal app under Privacy & Security > App Management." >&2
  if [[ "$GAME_APP" == /Volumes/* ]]; then
    echo "Also allow removable-volume access under Privacy & Security > Files & Folders." >&2
  fi
  exit 8
fi

if [[ "$SKIP_BUILD" == "0" ]]; then
  if ! command -v cmake >/dev/null 2>&1; then
    echo "CMake 3.25 or later is required." >&2
    exit 6
  fi
  cmake -S "$ROOT_DIR" -B "$BUILD_DIR" -DCMAKE_BUILD_TYPE=Release
  cmake --build "$BUILD_DIR" --target sony_head_tracker_ets2 --parallel
fi

BUILT_PLUGIN="$BUILD_DIR/sony_head_tracker_ets2.dylib"
if [[ ! -f "$BUILT_PLUGIN" ]]; then
  echo "Built plugin was not found: $BUILT_PLUGIN" >&2
  exit 7
fi
if [[ "$(/usr/bin/file -b "$BUILT_PLUGIN")" != *"x86_64"* ]]; then
  echo "Refusing to install a plugin that is not x86_64: $BUILT_PLUGIN" >&2
  exit 7
fi

# Stage and sign both files before replacing a working installation.
STAGE="$(/usr/bin/mktemp -d "$PLUGIN_DIR/.sony-install.XXXXXX")"
trap '/bin/rm -rf "$STAGE"' EXIT
/usr/bin/install -m 755 "$BUILT_PLUGIN" "$STAGE/plugin"
/usr/bin/install -m 644 "$ROOT_DIR/third_party/scs-sdk-1.14/LICENSE.txt" "$STAGE/license"
/usr/bin/codesign --force --sign - --timestamp=none "$STAGE/plugin"
if [[ -f "$INSTALLED_PLUGIN" ]]; then cp -p "$INSTALLED_PLUGIN" "$STAGE/old-plugin"; fi
if [[ -f "$INSTALLED_SDK_LICENSE" ]]; then cp -p "$INSTALLED_SDK_LICENSE" "$STAGE/old-license"; fi
if ! mv -f "$STAGE/plugin" "$INSTALLED_PLUGIN" ||
   ! mv -f "$STAGE/license" "$INSTALLED_SDK_LICENSE" ||
   ! "$ROOT_DIR/script/configure_ets2_profile.sh" install "$CONTROLS"; then
  if [[ -f "$STAGE/old-plugin" ]]; then
    mv -f "$STAGE/old-plugin" "$INSTALLED_PLUGIN"
  else
    rm -f "$INSTALLED_PLUGIN"
  fi
  if [[ -f "$STAGE/old-license" ]]; then
    mv -f "$STAGE/old-license" "$INSTALLED_SDK_LICENSE"
  else
    rm -f "$INSTALLED_SDK_LICENSE"
  fi
  exit 9
fi
echo "Installed ETS2 absolute head-tracking plugin: $INSTALLED_PLUGIN"
