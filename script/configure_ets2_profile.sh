#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-}"
CONTROLS="${2:-}"

if [[ "$MODE" != "install" && "$MODE" != "uninstall" && "$MODE" != "check" ]]; then
  echo "usage: $0 check|install|uninstall /path/to/controls_osx.sii" >&2
  exit 2
fi
if [[ ! -f "$CONTROLS" || -L "$CONTROLS" ]]; then
  echo "ETS2 controls file was not found: $CONTROLS" >&2
  exit 2
fi

for mix in trackiron trackiryaw trackirpitch trackirroll; do
  count="$(/usr/bin/grep -Ec "mix ${mix} \`[^\`]*\`\"" "$CONTROLS" || true)"
  if [[ "$count" != "1" ]]; then
    echo "Expected exactly one '${mix}' mix in: $CONTROLS" >&2
    exit 3
  fi
done

if [[ "$MODE" == "check" ]]; then exit 0; fi

BACKUP="${CONTROLS}.sony-head-tracker.backup"
if [[ "$MODE" == "install" && ! -e "$BACKUP" ]]; then
  /bin/cp -p "$CONTROLS" "$BACKUP"
  echo "Created profile backup: $BACKUP"
fi

TEMP="$(/usr/bin/mktemp "${CONTROLS}.sony-head-tracker.XXXXXX")"
trap '/bin/rm -f "$TEMP"' EXIT
/bin/cp -p "$CONTROLS" "$TEMP"

if [[ "$MODE" == "install" ]]; then
  /usr/bin/sed -E -i '' \
    's#(mix trackiron `)[^`]*(`")#\1sdk.sony_head_tracker.active?0\2#' "$TEMP"
  /usr/bin/sed -E -i '' \
    's#(mix trackiryaw `)[^`]*(`")#\1sdk.sony_head_tracker.yaw?0 * -3.141592654\2#' "$TEMP"
  /usr/bin/sed -E -i '' \
    's#(mix trackirpitch `)[^`]*(`")#\1sdk.sony_head_tracker.pitch?0 * -3.141592654\2#' "$TEMP"
  /usr/bin/sed -E -i '' \
    's#(mix trackirroll `)[^`]*(`")#\1sdk.sony_head_tracker.roll?0 * 3.141592654\2#' "$TEMP"
else
  /usr/bin/sed -E -i '' \
    's#(mix trackiron `)[^`]*(`")#\1trackir.device.active?0\2#' "$TEMP"
  /usr/bin/sed -E -i '' \
    's#(mix trackiryaw `)[^`]*(`")#\1trackir.device.position.yaw?0\2#' "$TEMP"
  /usr/bin/sed -E -i '' \
    's#(mix trackirpitch `)[^`]*(`")#\1trackir.device.position.pitch?0\2#' "$TEMP"
  /usr/bin/sed -E -i '' \
    's#(mix trackirroll `)[^`]*(`")#\1trackir.device.position.roll?0\2#' "$TEMP"
fi

/bin/mv -f "$TEMP" "$CONTROLS"
trap - EXIT
echo "ETS2 profile ${MODE} configuration completed: $CONTROLS"
