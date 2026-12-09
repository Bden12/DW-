#!/usr/bin/env bash
# Unit tests, then (with --smoke) the full bot run. Prints failures and the totals.
# Usage: tools/sh/check.sh [--smoke]
# The bot run takes several minutes; its "mesh_get_surface_count ... Parameter m is null"
# errors are known noise from the headless dummy renderer, not failures.
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
timeout 600 "$GODOT" --headless --path . --script res://tests/run_tests.gd > /tmp/unit.log 2>&1
grep -aE "FAIL|tests,|SCRIPT ERROR" /tmp/unit.log
if [ "${1:-}" = "--smoke" ]; then
  timeout 1500 "$GODOT" --headless --path . --script res://tests/smoke_arena.gd > /tmp/smoke.log 2>&1
  grep -aE "^FAIL|SCRIPT ERROR" -A2 /tmp/smoke.log | head -20
  echo "smoke: $(grep -ac '^PASS' /tmp/smoke.log) PASS, $(grep -ac '^FAIL' /tmp/smoke.log) FAIL"
  timeout 300 "$GODOT" --headless --path . --script res://tests/smoke_title.gd > /tmp/smoke_title.log 2>&1
  grep -aE "^FAIL|SCRIPT ERROR" -A2 /tmp/smoke_title.log | head -20
  echo "title: $(grep -ac '^PASS' /tmp/smoke_title.log) PASS, $(grep -ac '^FAIL' /tmp/smoke_title.log) FAIL"
fi
