#!/usr/bin/env bash
# Unit tests and (with a flag) the bot runs, all started together: they use separate save files and
# headless Godot needs little memory, so wall time is the longest one, not the sum. Prints failures and the totals.
# Exits 1 if anything failed. Usage: tools/sh/check.sh [--only <text>[,<text>] | --smoke | --spire | --late | --split | --full | --region <key> [--at <point>]] [--only <text>]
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
#   --only <text>  just the unit-test files whose name contains the text (seconds, while iterating). Beside a
#            bot flag (`--smoke --only test_step9`) it narrows the unit tests and the bot runs in full: the
#            short re-test after merging a moved main (skill verify-and-ship section 4).
# The unit tests run as side-by-side shares, one per core the bots leave free (UNIT_SHARDS=<n> overrides).
# It imports by itself when a class_name or asset is new, and skips a run that already passed on exactly
# these game files (docs and skills don't count) or, for the unit tests, when they are the same as main's.
# RERUN=1 runs it anyway (hunting a flaky check).
# Prints only failures, totals and the bot's counters: use it rather than running Godot directly
# (it needs flags, shares and folders that this sets up). Full logs: unit.log, smoke.log (and the
# others) in $SF_LOGS = this worktree's .logs/ (tools/sh/env.sh; never /tmp, which worktrees share on
# Windows). Their paths are printed at the end.
# The bot runs take minutes.
# A clean run logs no engine errors at all, so any ERROR line fails it, as does an ORPHAN line (a test that left
# nodes outside the tree). None is "known noise": find what the game or the test did (step 389 fixed the last ones).
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
only=""; args=()   # --only may stand alone or beside a bot flag
while [ $# -gt 0 ]; do
  if [ "$1" = "--only" ]; then
    only="${2:-}"
    [ -z "$only" ] && { echo "usage: check.sh [a bot flag] --only <part of a test file's name>[,<another>]"; exit 2; }
    shift 2
  else args+=("$1"); shift; fi
done
set -- ${args[@]+"${args[@]}"}
mode="${1:-}"
case "$mode" in ""|--smoke|--spire|--late|--split|--full|--region) ;; *) echo "unknown option $mode (see the top of $0)"; exit 2 ;; esac
region=""; at=()
if [ "$mode" = "--region" ]; then
  region="${2:-}"; shift 2
  [ -z "$region" ] && { echo "usage: check.sh --region <key> [--at <point>]"; exit 2; }
  if [ "${1:-}" = "--at" ]; then at=(--at "${2:-}"); fi
fi
state() { "$PYTHON" tools/sh/check_state.py "$@" 2>/dev/null; }
ERRORS='^ERROR:|SCRIPT ERROR|^ORPHAN'   # engine errors, script errors, nodes a test never freed
errors() { grep -aE "$ERRORS" "$@" | sort | uniq -c | sort -rn | head -20; }   # each once, with its count
bad=0        # any failure: exit 1, and nothing is stamped as passed

# Which runs this is, by the names check_state.py records.
run="${mode#--}"; [ -n "$region" ] && run="region $region${at[1]:+ at ${at[1]}}"
key=$(state key) || key=""
# Only a plain run counts as a pass: no test filter, order or bot switches (faster game, start phase...).
plain=1; env | grep -qE '^(SMOKE_|TEST_)[A-Z_]*=.' && plain=0
[ -n "$only" ] && plain=0
unit=1
if [ $plain = 1 ] && [ -z "${RERUN:-}" ] && [ -n "$key" ]; then
  if state passed unit; then unit=0; echo "unit: skipped, already passed on these exact files (RERUN=1 to repeat)"
  elif state same-as-main; then unit=0; echo "unit: skipped, the game files are the same as main's (RERUN=1 to run them)"; fi
  if [ -n "$run" ] && state passed "$run"; then echo "$run: skipped, already passed on these exact files (RERUN=1 to repeat)"; mode=""; run=""; fi
fi
if [ $unit = 0 ] && [ -z "$run" ]; then
  "$PYTHON" tools/sh/scope.py --test | grep -E "FAIL|scope.py:"
  exit "${PIPESTATUS[0]}"
fi
if state need-import; then echo "importing first (new class_name or assets)"; tools/sh/import.sh; fi

# The bots are timing-sensitive: leave them a core each and share out the rest.
cores=$(nproc 2>/dev/null || echo "${NUMBER_OF_PROCESSORS:-4}")
case "$mode" in "") bots=0 ;; --split) bots=4 ;; --smoke|--full) bots=2 ;; *) bots=1 ;; esac
shards="${UNIT_SHARDS:-$((cores - bots))}"
[ "$shards" -gt 4 ] && [ -z "${UNIT_SHARDS:-}" ] && shards=4
if [ -n "$only" ]; then   # no more shares than files it names
  named=$(ls tests/unit | grep '\.gd$' | grep -cF "$(tr ',' '\n' <<< "$only")")
  [ "$named" -lt "$shards" ] && shards=$named
fi
{ [ "$shards" -lt 1 ] || [ -n "${TEST_ORDER:-}" ]; } && shards=1
[ -n "$only" ] && export TEST_ONLY="$only"
unit_pids=()
if [ $unit = 1 ]; then
  for ((i = 0; i < shards; i++)); do
    # Each share gets its own user:// folder, so two never write the same save or settings file.
    data="$SF_LOGS/unit_user/$i"; mkdir -p "$data"
    appdata="$data"; command -v cygpath >/dev/null 2>&1 && appdata=$(cygpath -w "$data")
    XDG_DATA_HOME="$data" APPDATA="$appdata" TEST_SHARD="$i/$shards" timeout 900 "$GODOT" --headless --fixed-fps 60 --path . \
      --script res://tests/run_tests.gd > "$SF_LOGS/unit_$i.log" 2>&1 &
    unit_pids+=($!)
  done
fi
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
if [ $unit = 1 ]; then
  : > "$SF_LOGS/unit.log"
  tests=0; failures=0; leaked=0; files=0; unit_bad=0; engine=0
  for ((i = 0; i < shards; i++)); do
    wait "${unit_pids[$i]}"; code=$?
    log="$SF_LOGS/unit_$i.log"
    cat "$log" >> "$SF_LOGS/unit.log"
    grep -a "FAIL" "$log"
    errors "$log"
    line=$(grep -aE "^[0-9]+ tests, [0-9]+ failures" "$log")
    if [ -z "$line" ]; then
      echo "FAIL unit share $i/$shards never finished (exit $code; 124 = timed out): $log"; unit_bad=1; continue
    fi
    [ $code -ne 0 ] && unit_bad=1
    n=$(grep -acE "$ERRORS" "$log"); engine=$((engine + n)); [ "$n" -gt 0 ] && unit_bad=1
    read -r t _ f _ <<< "$line"; l=$(sed -n 's/.*, \([0-9]*\) tests leaked.*/\1/p' <<< "$line")
    tests=$((tests + t)); failures=$((failures + f)); leaked=$((leaked + ${l:-0}))
    files=$((files + $(sed -n 's/^FILES \([0-9]*\).*/\1/p' "$log")))
  done
  want=$(ls tests/unit/*.gd | wc -l)
  if [ $plain = 1 ] && [ "$files" -ne "$want" ]; then echo "FAIL unit: $files of $want test files ran"; unit_bad=1; fi
  [ "$tests" -eq 0 ] && { echo "FAIL unit: no tests ran${only:+ (no file matches '$only')}"; unit_bad=1; }
  # The last word is the verdict: a script error cuts a test short without failing it, so "0 failures" alone proves nothing.
  verdict="unit: PASSED"; [ $unit_bad = 1 ] && verdict="unit: FAILED"
  echo "$verdict: $tests tests, $failures failures, $engine engine errors, $leaked tests leaked nodes (freed)"
  if [ $unit_bad = 1 ]; then bad=1
  elif [ $plain = 1 ] && [ -n "$key" ]; then state stamp "$key" unit; fi
fi
"$PYTHON" tools/sh/scope.py --test | grep -E "FAIL|scope.py:"   # the run table and every bot check in a mode
[ "${PIPESTATUS[0]}" -ne 0 ] && bad=1
# A bot passed if it exited 0 and its log has passes, no failure and no engine or script error.
bot_ok() { [ "$1" -eq 0 ] && grep -aq '^PASS' "$2" && ! grep -aqE "^FAIL|$ERRORS" "$2"; }
runs_ok=1
if [ -n "$bot_pid" ]; then
  wait "$bot_pid"; code=$?
  bot_ok $code "$SF_LOGS/smoke.log" || { runs_ok=0; echo "the bot run did not pass (exit $code; 124 = timed out)"; }
  grep -aE "^FAIL" -A2 "$SF_LOGS/smoke.log" | head -20
  errors "$SF_LOGS/smoke.log"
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
    bot_ok $code "$SF_LOGS/$m.log" || runs_ok=0
    grep -aE "^FAIL" -A2 "$SF_LOGS/$m.log" | head -20
    errors "$SF_LOGS/$m.log"
    [ $code -eq 124 ] && echo "$m: TIMED OUT (killed after 1200 s, region runs 1500 s; rerun it alone: check.sh --$m)"
    echo "$m: $(grep -ac '^PASS' "$SF_LOGS/$m.log") PASS, $(grep -ac '^FAIL' "$SF_LOGS/$m.log") FAIL"
    grep -aq '^PASS' "$SF_LOGS/$m.log" || echo "$m: FAIL - no results, the bot never ran (a new class_name? tools/sh/import.sh)"
  done
  grep -ahE "^(field: packs|damage taken per room|fight time|attack patterns|guards and swarms)" "$SF_LOGS/smoke.log" "$SF_LOGS/spire.log"
fi
if [ -n "$title_pid" ]; then
  wait "$title_pid"; code=$?
  bot_ok $code "$SF_LOGS/smoke_title.log" || runs_ok=0
  grep -aE "^FAIL" -A2 "$SF_LOGS/smoke_title.log" | head -20
  errors "$SF_LOGS/smoke_title.log"
  echo "title: $(grep -ac '^PASS' "$SF_LOGS/smoke_title.log") PASS, $(grep -ac '^FAIL' "$SF_LOGS/smoke_title.log") FAIL"
fi
if [ -n "$run" ]; then
  if [ $runs_ok = 0 ]; then bad=1
  elif [ $plain = 1 ] && [ -n "$key" ]; then
    if [ "$run" = split ]; then state stamp "$key" split smoke spire late; else state stamp "$key" "$run"; fi
  fi
fi
logs=(); [ $unit = 1 ] && logs+=("$SF_LOGS/unit.log")
[ -n "$bot_pid" ] && logs+=("$SF_LOGS/smoke.log")
[ ${#split_pids[@]} -gt 0 ] && logs+=("$SF_LOGS/smoke.log" "$SF_LOGS/spire.log" "$SF_LOGS/late.log")
[ -n "$title_pid" ] && logs+=("$SF_LOGS/smoke_title.log")
echo "logs: ${logs[*]}"
exit $bad
