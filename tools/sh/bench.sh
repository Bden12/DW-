#!/usr/bin/env bash
# Run the performance benchmark (tools/benchmark.gd) with the real Vulkan renderer under xvfb.
# Usage: tools/sh/bench.sh [scenarios|all] [frames=N] [warmup=N] [out=path.json] [off=ssao,msaa,...] [scale=0.5] [ink]
#   tools/sh/bench.sh                                   # every scenario, report in /tmp/bench.json
#   tools/sh/bench.sh crowd,dungeon frames=300 out=/tmp/a.json
# In this container the GPU is the software driver (lavapipe): trust the counts (draw calls,
# objects, triangles), not the timings. On a real machine run Godot directly, without xvfb:
#   godot --path . --script res://tools/benchmark.gd -- all out=/abs/path/bench.json
# Compare two reports with tools/sh/bench_compare.py old.json new.json.
set -uo pipefail
cd "$(dirname "$0")/../.."
. tools/sh/env.sh
args=("$@")
# The software renderer draws ~2-3 frames a second, so sample fewer frames than the tool's
# default (600) unless told: about a minute per scenario.
has() { for a in "${args[@]}"; do [[ $a == $1=* ]] && return 0; done; return 1; }
has out || args+=("out=/tmp/bench.json")
has frames || args+=("frames=120")
has warmup || args+=("warmup=30")
LOG="${LOG:-$SF_LOGS/bench.log}"
timeout "${TIMEOUT:-3600}" xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path . \
  --rendering-driver vulkan --display-driver x11 --resolution 1600x900 \
  --script res://tools/benchmark.gd -- "${args[@]}" > "$LOG" 2>&1
rc=$?
grep -aE "SCRIPT ERROR|Parse Error" -A3 "$LOG" | head -12
grep -aE "^benchmark:|^\|" "$LOG"
exit $rc
