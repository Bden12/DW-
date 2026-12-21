#!/usr/bin/env bash
# Run the unit tests headless. Usage: GODOT=/path/to/godot tools/run_tests.sh
set -euo pipefail
cd "$(dirname "$0")/.."
exec tools/sh/check.sh
