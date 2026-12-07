#!/usr/bin/env bash
# Print spawn/drop distributions for each mode. Usage: GODOT=/path/to/godot tools/simulate.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
exec "$GODOT" --headless --path . --script res://tools/simulate.gd
