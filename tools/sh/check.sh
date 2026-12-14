#!/usr/bin/env bash
# Unit tests and (with a flag) the bot runs, all started together: they use separate save files and
# headless Godot needs little memory, so wall time is the longest one, not the sum. Prints failures and the totals.
# Usage: tools/sh/check.sh [--smoke | --spire | --full]
#   --smoke  quick bot: camp, the whole field, stops once the Spire has loaded; then the title bot.
#            For gameplay or menu changes.
#   --spire  the Spire alone, from the gate, as the last full run walked in (no camp, field or
#            later phases; no title bot). For dungeon, room, hazard or boss changes once a full run
#            has passed in this container; finish with --full before merging a dungeon change.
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
mode="${1:-}"
timeout 600 "$GODOT" --headless --path . --script res://tests/run_tests.gd > /tmp/unit.log 2>&1 &
unit_pid=$!
bot_pid=""; title_pid=""
if [ "$mode" = "--spire" ]; then
  timeout 1200 "$GODOT" --headless --path . --script res://tests/smoke_arena.gd -- --spire > /tmp/smoke.log 2>&1 &
  bot_pid=$!
elif [ "$mode" = "--smoke" ] || [ "$mode" = "--full" ]; then
  extra=()
  [ "$mode" = "--full" ] && extra=(-- --full)
  timeout 1500 "$GODOT" --headless --path . --script res://tests/smoke_arena.gd "${extra[@]}" > /tmp/smoke.log 2>&1 &
  bot_pid=$!
  timeout 300 "$GODOT" --headless --path . --script res://tests/smoke_title.gd > /tmp/smoke_title.log 2>&1 &
  title_pid=$!
fi
wait "$unit_pid"
grep -aE "FAIL|tests,|SCRIPT ERROR" /tmp/unit.log
if [ -n "$bot_pid" ]; then
  wait "$bot_pid"
  grep -aE "^FAIL|SCRIPT ERROR" -A2 /tmp/smoke.log | head -20
  if [ "$mode" = "--spire" ]; then
    echo "spire: $(grep -ac '^PASS' /tmp/smoke.log) PASS, $(grep -ac '^FAIL' /tmp/smoke.log) FAIL"
    grep -aE "^(damage taken per room|fight time|attack patterns|guards and swarms)" /tmp/smoke.log
  else
    echo "smoke: $(grep -ac '^PASS' /tmp/smoke.log) PASS, $(grep -ac '^FAIL' /tmp/smoke.log) FAIL"
    # What the enemies actually did (a pack that went down without acting shows up here).
    grep -aE "^(field: packs|attack patterns|guards and swarms|hunt:)" /tmp/smoke.log
  fi
fi
if [ -n "$title_pid" ]; then
  wait "$title_pid"
  grep -aE "^FAIL|SCRIPT ERROR" -A2 /tmp/smoke_title.log | head -20
  echo "title: $(grep -ac '^PASS' /tmp/smoke_title.log) PASS, $(grep -ac '^FAIL' /tmp/smoke_title.log) FAIL"
fi
