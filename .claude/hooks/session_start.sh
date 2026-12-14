#!/usr/bin/env bash
# SessionStart hook: three cheap lines of context (what branch, how far behind main, the default skills).
cd "$(dirname "$0")/../.." || exit 0
git fetch origin '+refs/heads/*:refs/remotes/origin/*' --prune >/dev/null 2>&1 || echo "SYNC WARNING: fetch failed, origin/main may be stale."
b=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
behind=$(git rev-list --count HEAD..origin/main 2>/dev/null)
echo "ShardFall: branch ${b:-?}, ${behind:-?} commits behind origin/main."
echo "Start with the lean-session and session-sync skills; run only the check test-scope says; hand off with the handoff skill."
ls docs/handoff/*.md 2>/dev/null | sed 's/^/Handoff note waiting: /'
exit 0
