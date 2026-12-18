#!/usr/bin/env bash
# What else is being worked on: run at the start of every session and again before merging.
# Clones here are often single-branch, so it fetches every branch explicitly.
# Usage: tools/sh/branches.sh            overview: main's last 24 h, every unmerged branch (claim,
#                                        age, files it touches), the next free step number
#        tools/sh/branches.sh --overlap  also: files this branch changed that main or another
#                                        branch changed too (likely conflicts)
#        tools/sh/branches.sh --brief    for the start hook: about 15 lines, recent branches only
#        tools/sh/branches.sh --check N  exit 1 if step N is already used on main or claimed on a branch
set -uo pipefail
cd "$(dirname "$0")/../.."
MODE="${1:-}"
if command -v timeout >/dev/null 2>&1; then T="timeout 20"; TL="timeout 180"; else T=""; TL=""; fi
# A shallow clone hides old history: merged branches then show "no merge base" and steps on main
# are missed, so fetch the whole history once first.
if [ -z "${BRANCHES_NO_FETCH:-}" ] && [ "$(git rev-parse --is-shallow-repository)" = true ]; then
  $TL git fetch -q --unshallow origin 2>/dev/null || echo "!! shallow clone and unshallow failed: 'no merge base' and step numbers may be wrong"
fi
[ -n "${BRANCHES_NO_FETCH:-}" ] || $T git fetch -q --prune origin '+refs/heads/*:refs/remotes/origin/*' 2>/dev/null || echo "!! fetch failed: results may be stale"
SHALLOW=""; [ "$(git rev-parse --is-shallow-repository)" = true ] && SHALLOW=1
MAIN=origin/main
here=$(git rev-parse --abbrev-ref HEAD)
REMOTES=$(git for-each-ref --format='%(refname:short)' refs/remotes/origin | grep -v -e '/HEAD$' -e "^$MAIN\$")

# every "Step N" on main's whole history and in every other branch's commits
step_text() {
  git log --format=%B $MAIN 2>/dev/null
  for b in $REMOTES; do git log --format=%B $MAIN..$b 2>/dev/null; done
}

if [ "$MODE" = "--check" ]; then
  n="${2:-}"; case "$n" in ''|*[!0-9]*) echo "usage: branches.sh --check <step number>"; exit 2;; esac
  if [ -n "$(git log --format=%s $MAIN 2>/dev/null | grep -E "^(Step|step) $n\\b" | head -1)" ]; then
    echo "Step $n is already used on main."; exit 1; fi
  for b in $REMOTES; do
    if [ -n "$(git log --format=%B $MAIN..$b 2>/dev/null | grep -E "^(Claim: )?(Step|step) $n\\b" | head -1)" ]; then
      echo "Step $n is already used or claimed on ${b#origin/}."; exit 1; fi
  done
  echo "Step $n is free."; exit 0
fi

last=$(step_text | grep -oE '(Step|step) [0-9]+' | grep -oE '[0-9]+' | sort -n | tail -1)

if [ "$MODE" = "--brief" ]; then
  stale=0; cutoff=$(( $(date +%s) - 3*86400 ))
  echo "== open work (unmerged branches from the last 3 days)"
  for b in $(git for-each-ref --sort=-committerdate --format='%(refname:short)' refs/remotes/origin | grep -v -e '/HEAD$' -e "^$MAIN\$"); do
    git merge-base $MAIN $b >/dev/null 2>&1 || { stale=$((stale+1)); continue; }
    ahead=$(git rev-list --count $MAIN..$b); [ "$ahead" = 0 ] && continue
    [ "$(git log -1 --format=%ct $b)" -lt "$cutoff" ] && { stale=$((stale+1)); continue; }
    claim=$(git log --format=%B $MAIN..$b | grep -m1 '^Claim:' | cut -c1-110)
    echo "  ${b#origin/}: $ahead ahead, $(git rev-list --count $b..$MAIN) behind, $(git log -1 --format=%cr $b)${claim:+ | $claim}" | cut -c1-200
  done | head -9
  [ "$stale" -gt 0 ] && echo "  $stale stale branches hidden (old or unrelated history; tools/sh/branches.sh for all)"
  echo "== next free step number: $((last + 1))  (check: tools/sh/branches.sh --check <n>)"
  echo "Plan rows are not step numbers: claim the next free number and write \"plan row N\" in the claim. Also list_sessions (mine: true) for unpushed work."
  exit 0
fi

echo "== main: last 24 h"
git log --since=24.hours --format='  %h %cr  %s' $MAIN | cut -c1-140 | head -15

echo "== branches not merged into main (newest first)"
mine=""; [ "${1:-}" = "--overlap" ] && mine=$(git diff --name-only $MAIN...HEAD; git diff --name-only HEAD)
for b in $(git for-each-ref --sort=-committerdate --format='%(refname:short)' refs/remotes/origin \
           | grep -v -e '/HEAD$' -e "^$MAIN\$"); do
  ahead=$(git rev-list --count $MAIN..$b); [ "$ahead" = 0 ] && continue
  behind=$(git rev-list --count $b..$MAIN)
  nobase=""; git merge-base $MAIN $b >/dev/null 2>&1 || { [ -n "$SHALLOW" ] && nobase=" (no merge base: shallow clone, run git fetch --unshallow)" || nobase=" (no merge base: unrelated history, probably stale)"; }
  [ "$b" = "origin/$here" ] && tag=" (this session)" || tag=""
  echo "-- ${b#origin/}$tag: $ahead ahead, $behind behind main$nobase; last $(git log -1 --format='%cr: %s' $b | cut -c1-90)"
  claim=$(git log --format=%B $MAIN..$b | grep -m1 '^Claim:'); [ -n "$claim" ] && echo "   $claim"
  [ -n "$nobase" ] && continue
  git diff --name-only $MAIN...$b | awk -F/ 'NF>1{print $1"/"$2} NF==1{print $1}' | sort | uniq -c \
    | sort -rn | head -6 | sed 's/^/   /'
  if [ -n "$mine" ] && [ -z "$tag" ]; then
    both=$(comm -12 <(echo "$mine" | sort -u) <(git diff --name-only $MAIN...$b | sort -u))
    [ -n "$both" ] && echo "$both" | sed 's/^/   !! also changed here: /'
  fi
done

if [ -n "$mine" ]; then
  echo "== files this branch changed that main changed since we branched"
  base=$(git merge-base HEAD $MAIN)
  comm -12 <(echo "$mine" | sort -u) <(git diff --name-only $base $MAIN | sort -u) | sed 's/^/   !! /'
fi

echo "== next free step number: $((last + 1))  (highest on main or any branch: $last; plan rows are not step numbers)"
