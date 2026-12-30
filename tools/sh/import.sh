#!/usr/bin/env bash
# Let Godot import new or changed assets (.glb etc.). Uses --import (Godot 4.4+).
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
"$PYTHON" tools/sh/check_state.py shapes
timeout 600 "$GODOT" --headless --import --path . > "$SF_LOGS/godot_import.log" 2>&1
"$PYTHON" tools/sh/check_state.py imported 2>/dev/null   # check.sh imports by itself when this is out of date
grep -ai "error" "$SF_LOGS/godot_import.log" | grep -iv alsa | head -5
exit 0
