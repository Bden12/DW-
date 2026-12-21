#!/usr/bin/env bash
# Unit tests and (with a flag) the bot runs, all started together: they use separate save files and
# headless Godot needs little memory, so wall time is the longest one, not the sum. Prints failures and the totals.
# Usage: tools/sh/check.sh [--smoke | --spire | --late | --split | --full | --region <key> [--at <point>]]
# Which one a change needs: tools/sh/scope.py prints it from the changed files (skill test-scope).
#   --smoke  quick bot: camp, the whole field, stops once the Spire has loaded; then the title bot.
#            For gameplay or menu changes.
#   --spire  the Spire alone, from the gate, as the last full run walked in (no camp, field or
#            later phases; no title bot). For dungeon, room, hazard or boss changes once a full run
#            has passed in this container; finish with --full before merging a dungeon change.
#   --late   the phases after the Spire alone (disks, lightning tiles, floor hazards, KO, elite traits,
#            guard/parry, statuses, arsenal, shots, forge, evolution, save, Hard), from the Spire entry
#            fixture; no title bot. For forge, evolution, save, Hard, hazard or trait changes.
#   --split  --smoke, --spire and --late side by side (+ title bot): region 1 in about 5 minutes. The
#            default wide run, for changes across field / Spire / late phases. Logs smoke.log,
#            spire.log, late.log in $SF_LOGS. Misses only FULL_ONLY_CHECKS in tests/smoke_arena.gd.
#   --full   the whole playthrough (dungeon, boss, forge, evolution, save, Hard); then the title bot.
#            For dungeon, boss, hazard, forge, evolution, save or difficulty changes.
#   --region <key> [--at <point>]  a later region on its own: the bot loads that region's entry fixture
#            (tests/fixtures/<key>_entry.json) and starts at the point (default `field`), skipping camp and
#            region 1; only that region's checks. For region 2 work: `--region gloamfen` (`--at siege`, `--at dungeon`).
# Text- or docs-only changes need only the unit tests (no flag).
# Prints only failures, totals and the bot's counters: use it rather than running Godot directly
# (its raw output is thousands of noise lines). Full logs: unit.log, smoke.log (and the
# others) in $SF_LOGS = this worktree's .logs/ (tools/sh/env.sh; never /tmp, which worktrees share on
# Windows). Their paths are printed at the end.
# The bot runs take minutes; its "mesh_get_surface_count ... Parameter m is null"
# errors are known noise from the headless dummy renderer, not failures.
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
mode="${1:-}"
region=""; at=()
if [ "$mode" = "--region" ]; then
  region="${2:-}"; shift 2
  [ -z "$region" ] && { echo "usage: check.sh --region <key> [--at <point>]"; exit 2; }
  if [ "${1:-}" = "--at" ]; then at=(--at "${2:-}"); fi
fi
timeout 600 "$GODOT" --headless --path . --script res://tests/run_tests.gd > "$SF_LOGS/unit.log" 2>&1 &
unit_pid=$!
bot_pid=""; title_pid=""; split_pids=()
if [ "$mode" = "--split" ]; then
  # Separate processes, save files (per pid) and logs; wall time is the slowest (--spire), not the sum.
  for m in smoke spire late; do
    args=(); [ "$m" != smoke ] && args=(-- "--$m")
    timeout 1200 "$GODOT" --headless --path . --script res://tests/smoke_arena.gd "${args[@]}" > "$SF_LOGS/$m.log" 2>&1 &
    split_pids+=($!)
  done
  timeout 300 "$GODOT" --headless --path . --script res://tests/smoke_title.gd > "$SF_LOGS/smoke_title.log" 2>&1 &
  title_pid=$!
elif [ "$mode" = "--spire" ] || [ "$mode" = "--late" ]; then
  timeout 1200 "$GODOT" --headless --path . --script res://tests/smoke_arena.gd -- "$mode" > "$SF_LOGS/smoke.log" 2>&1 &
  bot_pid=$!
elif [ "$mode" = "--region" ]; then
  timeout "${REGION_TIMEOUT:-1500}" "$GODOT" --headless --path . --script res://tests/smoke_arena.gd -- --region "$region" "${at[@]}" > "$SF_LOGS/smoke.log" 2>&1 &
  bot_pid=$!
elif [ "$mode" = "--smoke" ] || [ "$mode" = "--full" ]; then
  extra=()
  [ "$mode" = "--full" ] && extra=(-- --full)
  timeout 1500 "$GODOT" --headless --path . --script res://tests/smoke_arena.gd "${extra[@]}" > "$SF_LOGS/smoke.log" 2>&1 &
  bot_pid=$!
  timeout 300 "$GODOT" --headless --path . --script res://tests/smoke_title.gd > "$SF_LOGS/smoke_title.log" 2>&1 &
  title_pid=$!
fi
wait "$unit_pid"
grep -aE "FAIL|tests,|SCRIPT ERROR" "$SF_LOGS/unit.log"
python3 tools/sh/scope.py --test | grep -E "FAIL|scope.py:"   # the run table and every bot check in a mode
if [ -n "$bot_pid" ]; then
  wait "$bot_pid"
  grep -aE "^FAIL|SCRIPT ERROR" -A2 "$SF_LOGS/smoke.log" | head -20
  if [ "$mode" = "--region" ]; then
    echo "region $region: $(grep -ac '^PASS' "$SF_LOGS/smoke.log") PASS, $(grep -ac '^FAIL' "$SF_LOGS/smoke.log") FAIL"
    grep -aE "^FAIL" "$SF_LOGS/smoke.log"
  elif [ "$mode" = "--late" ]; then
    echo "late: $(grep -ac '^PASS' "$SF_LOGS/smoke.log") PASS, $(grep -ac '^FAIL' "$SF_LOGS/smoke.log") FAIL"
  elif [ "$mode" = "--spire" ]; then
    echo "spire: $(grep -ac '^PASS' "$SF_LOGS/smoke.log") PASS, $(grep -ac '^FAIL' "$SF_LOGS/smoke.log") FAIL"
    grep -aE "^(damage taken per room|fight time|attack patterns|guards and swarms)" "$SF_LOGS/smoke.log"
  else
    echo "smoke: $(grep -ac '^PASS' "$SF_LOGS/smoke.log") PASS, $(grep -ac '^FAIL' "$SF_LOGS/smoke.log") FAIL"
    # What the enemies actually did (a pack that went down without acting shows up here).
    grep -aE "^(field: packs|attack patterns|guards and swarms|hunt:)" "$SF_LOGS/smoke.log"
  fi
fi
if [ ${#split_pids[@]} -gt 0 ]; then
  for i in 0 1 2; do
    m=(smoke spire late); m=${m[$i]}
    wait "${split_pids[$i]}"; code=$?
    grep -aE "^FAIL|SCRIPT ERROR" -A2 "$SF_LOGS/$m.log" | head -20
    [ $code -eq 124 ] && echo "$m: TIMED OUT (killed after 1200 s, region runs 1500 s; rerun it alone: check.sh --$m)"
    echo "$m: $(grep -ac '^PASS' "$SF_LOGS/$m.log") PASS, $(grep -ac '^FAIL' "$SF_LOGS/$m.log") FAIL"
    grep -aq '^PASS' "$SF_LOGS/$m.log" || echo "$m: FAIL - no results, the bot never ran (a new class_name? tools/sh/import.sh)"
  done
  grep -ahE "^(field: packs|damage taken per room|fight time|attack patterns|guards and swarms)" "$SF_LOGS/smoke.log" "$SF_LOGS/spire.log"
fi
if [ -n "$title_pid" ]; then
  wait "$title_pid"
  grep -aE "^FAIL|SCRIPT ERROR" -A2 "$SF_LOGS/smoke_title.log" | head -20
  echo "title: $(grep -ac '^PASS' "$SF_LOGS/smoke_title.log") PASS, $(grep -ac '^FAIL' "$SF_LOGS/smoke_title.log") FAIL"
fi
logs=("$SF_LOGS/unit.log")
[ -n "$bot_pid" ] && logs+=("$SF_LOGS/smoke.log")
[ ${#split_pids[@]} -gt 0 ] && logs+=("$SF_LOGS/smoke.log" "$SF_LOGS/spire.log" "$SF_LOGS/late.log")
[ -n "$title_pid" ] && logs+=("$SF_LOGS/smoke_title.log")
echo "logs: ${logs[*]}"
