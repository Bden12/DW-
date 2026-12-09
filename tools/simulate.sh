#!/usr/bin/env bash
# Print spawn/drop distributions for each mode. Usage: GODOT=/path/to/godot tools/simulate.sh
set -euo pipefail
cd "$(dirname "$0")/.."
. tools/sh/env.sh
tools/sh/import.sh >/dev/null
exec "$GODOT" --headless --path . --script res://tools/simulate.gd
