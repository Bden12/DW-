#!/usr/bin/env bash
# What else is being worked on: run at the start of every session and again before merging.
# Clones here are often single-branch, so it fetches every branch explicitly.
# Usage: tools/sh/branches.sh            overview: main's last 24 h, every unmerged branch (claim,
#                                        age, files it touches), the next free step number
#        tools/sh/branches.sh --overlap  also: files this branch changed that main or another
#                                        branch changed too (likely conflicts)
set -uo pipefail
cd "$(dirname "$0")/../.."
git fetch -q --prune origin '+refs/heads/*:refs/remotes/origin/*' || echo "!! fetch failed: results may be stale"
MAIN=origin/main
here=$(git rev-parse --abbrev-ref HEAD)

echo "== main: last 24 h"
git log --since=24.hours --format='  %h %cr  %s' $MAIN | cut -c1-140 | head -15

echo "== branches not merged into main (newest first)"
mine=""; [ "${1:-}" = "--overlap" ] && mine=$(git diff --name-only $MAIN...HEAD; git diff --name-only HEAD)
for b in $(git for-each-ref --sort=-committerdate --format='%(refname:short)' refs/remotes/origin \
           | grep -v -e '/HEAD$' -e "^$MAIN\$"); do
  ahead=$(git rev-list --count $MAIN..$b); [ "$ahead" = 0 ] && continue
  behind=$(git rev-list --count $b..$MAIN)
  [ "$b" = "origin/$here" ] && tag=" (this session)" || tag=""
  echo "-- ${b#origin/}$tag: $ahead ahead, $behind behind main; last $(git log -1 --format='%cr: %s' $b | cut -c1-90)"
  claim=$(git log --format=%B $MAIN..$b | grep -m1 '^Claim:'); [ -n "$claim" ] && echo "   $claim"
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

last=$( (git log --format=%s $MAIN -400; git for-each-ref --format='%(refname:short)' refs/remotes/origin \
        | while read -r b; do git log --format=%B $MAIN..$b 2>/dev/null; done) \
        | grep -oE '(Step|step) [0-9]+' | grep -oE '[0-9]+' | sort -n | tail -1)
echo "== next free step number: $((last + 1))  (highest on main or any branch: $last)"
