#!/usr/bin/env bash
# Run the unit tests headless. Usage: GODOT=/path/to/godot tools/run_tests.sh
set -euo pipefail
cd "$(dirname "$0")/.."
. tools/sh/env.sh
tools/sh/import.sh >/dev/null
exec "$GODOT" --headless --path . --script res://tests/run_tests.gd
