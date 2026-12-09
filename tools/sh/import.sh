#!/usr/bin/env bash
# Let Godot import new or changed assets (.glb etc.). Godot 4.3 has no --import flag.
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
timeout 300 "$GODOT" --headless --editor --quit-after 1500 --path . > /tmp/godot_import.log 2>&1
grep -ai "error" /tmp/godot_import.log | grep -iv alsa | head -5
exit 0
