#!/usr/bin/env bash
# SessionStart hook: a few cheap lines of context (what branch, how far behind main, the default skills).
# One hook for every machine: on Windows (Git Bash) it hands over to tools/sh/sync.ps1, which also
# fast-forwards a clean main; elsewhere (cloud containers, Linux, macOS) it fetches and reports here.
cd "$(dirname "$0")/../.." || exit 0
case "$(uname -s 2>/dev/null)" in
  MINGW*|MSYS*|CYGWIN*)
    ps=$(command -v powershell.exe || command -v powershell)
    if [ -n "$ps" ]; then
      "$ps" -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w tools/sh/sync.ps1 2>/dev/null || echo tools/sh/sync.ps1)"
    else
      echo "SYNC WARNING: PowerShell not found; run tools/sh/sync.ps1 by hand."
    fi
    ls docs/handoff/*.md 2>/dev/null | sed 's/^/Handoff note waiting: /'
    exit 0 ;;
esac
if command -v timeout >/dev/null 2>&1; then T="timeout 15"; else T=""; fi
$T git fetch origin '+refs/heads/*:refs/remotes/origin/*' --prune >/dev/null 2>&1 || echo "SYNC WARNING: fetch failed, origin/main may be stale."
b=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
behind=$(git rev-list --count HEAD..origin/main 2>/dev/null)
echo "ShardFall: branch ${b:-?}, ${behind:-?} commits behind origin/main."
if [ "${behind:-0}" -gt 0 ] 2>/dev/null; then
  echo "SYNC WARNING: $behind commits behind origin/main. Before any work: git switch -c claude/<topic> origin/main."
fi
BRANCHES_NO_FETCH=1 ${T:-} bash tools/sh/branches.sh --brief 2>/dev/null | head -14 || echo "SYNC WARNING: branches.sh failed; run it by hand."
echo "Start with the lean-session and session-sync skills; run only the check test-scope says; hand off with the handoff skill."
echo "New to this repo, or run by someone other than the owner? Read CONTRIBUTING-AGENTS.md first."
ls docs/handoff/*.md 2>/dev/null | sed 's/^/Handoff note waiting: /'
exit 0
