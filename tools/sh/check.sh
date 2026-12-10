#!/usr/bin/env bash
# Unit tests, then (with --smoke) the bot runs. Prints failures and the totals.
# Usage: tools/sh/check.sh [--smoke | --full]
#   --smoke  quick bot: camp, the whole field, stops once the Spire has loaded; then the title bot.
#            For gameplay or menu changes.
#   --full   the whole playthrough (dungeon, boss, forge, evolution, save, Hard); then the title bot.
#            For dungeon, boss, hazard, forge, evolution, save or difficulty changes.
# Text- or docs-only changes need only the unit tests (no flag).
# Prints only failures, totals and the bot's counters: use it rather than running Godot directly
# (its raw output is thousands of noise lines). Full logs: /tmp/unit.log, /tmp/smoke.log.
# The bot runs take minutes; its "mesh_get_surface_count ... Parameter m is null"
# errors are known noise from the headless dummy renderer, not failures.
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
timeout 600 "$GODOT" --headless --path . --script res://tests/run_tests.gd > /tmp/unit.log 2>&1
grep -aE "FAIL|tests,|SCRIPT ERROR" /tmp/unit.log
if [ "${1:-}" = "--smoke" ] || [ "${1:-}" = "--full" ]; then
  extra=()
  [ "${1:-}" = "--full" ] && extra=(-- --full)
  timeout 1500 "$GODOT" --headless --path . --script res://tests/smoke_arena.gd "${extra[@]}" > /tmp/smoke.log 2>&1
  grep -aE "^FAIL|SCRIPT ERROR" -A2 /tmp/smoke.log | head -20
  echo "smoke: $(grep -ac '^PASS' /tmp/smoke.log) PASS, $(grep -ac '^FAIL' /tmp/smoke.log) FAIL"
  # What the enemies actually did (a pack that went down without acting shows up here).
  grep -aE "^(field: packs|attack patterns|guards and swarms|hunt:)" /tmp/smoke.log
  timeout 300 "$GODOT" --headless --path . --script res://tests/smoke_title.gd > /tmp/smoke_title.log 2>&1
  grep -aE "^FAIL|SCRIPT ERROR" -A2 /tmp/smoke_title.log | head -20
  echo "title: $(grep -ac '^PASS' /tmp/smoke_title.log) PASS, $(grep -ac '^FAIL' /tmp/smoke_title.log) FAIL"
fi
