#!/usr/bin/env python3
"""PreToolUse hook for Bash: keep the cheap defaults (CLAUDE.md, skills lean-session and test-scope).

- BLOCK (exit 2, the message goes back to the model) when a test is clearly not needed:
  * Godot's unit tests or the bot run directly instead of through tools/sh/check.sh (which sets
    the flags and folders they need);
  * a bot run (check.sh --smoke/--spire/--late/--split/--full/--region, balance_run.gd) when every changed file
    is docs, text, skills, tools or unit tests, where the unit tests alone are enough.
  * a bot run wider than the changed files need, or a run of the wrong region (tools/sh/scope.py,
    the same table agents read: e.g. --full for a region-2 file, or --full where --late is enough).
- ASK (the user decides) when a bot run could be needed:
  * the changed files include the bot or check scripts themselves;
  * nothing has changed at all (the last commit already passed);
  * the run is narrower than the changed files call for (fine while iterating, not for sign-off).
- Otherwise allow. FORCE_CHECK=1 in the command skips this hook. Any failure in the hook allows the command.
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "tools", "sh"))
from scope import CHEAP, changed_files, infra_files, needed_runs  # noqa: E402  (one table for hook and agents)

# What each region-1 bot run covers (--split and --full each cover all three; --full is the slow one).
COVERS = {"smoke": {"smoke"}, "spire": {"spire"}, "late": {"late"}, "split": {"smoke", "spire", "late"},
          "full": {"smoke", "spire", "late", "full"}}


def ask(reason):
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "ask",
                                             "permissionDecisionReason": reason}}))
    return 0


def block(reason):
    print(reason, file=sys.stderr)
    return 2


def main():
    try:
        cmd = json.load(sys.stdin).get("tool_input", {}).get("command", "")
    except Exception:
        return 0
    if "FORCE_CHECK=1" in cmd:
        return 0
    if re.search(r"(?:^|[;&|]|\n)\s*(?:\w+=\S+\s+)*\S*(godot|\$GODOT)\S*\s.*--script\s+res://tests/(run_tests|smoke_arena)\.gd", cmd) and "check.sh" not in cmd:
        return block("Use tools/sh/check.sh [--smoke|--spire|--full] instead of running Godot's tests directly: "
                     "it prints only failures and totals (full logs in this worktree's .logs/unit.log, .logs/smoke.log). "
                     "Add FORCE_CHECK=1 to the command if you really need the raw run.")
    # Only where a command starts (line start, after ; && | or a subshell paren), so a script or commit
    # message that merely mentions "check.sh --full" doesn't trigger it.
    start = r"(?:^|[;&|]|\n)\s*(?:\w+=\S+\s+)*(?:bash\s+)?"
    m = re.search(start + r"\S*check\.sh(?:\s+--only\s+\S+)?\s+--(smoke|spire|late|split|full|region)(?:\s+(\w+))?", cmd)
    balance = re.search(start + r"(?:\S*godot\S*|\$GODOT)\s.*res://tools/balance_run\.gd", cmd, re.I)
    if not m and not balance:
        return 0
    flag = m.group(1) if m else ("full" if "--full" in cmd else "spire")
    try:
        files = changed_files()
    except Exception:
        return 0
    if not files:
        return ask("Nothing has changed since origin/main, and the last commit already passed its checks (skill "
                   "test-scope). Run a bot anyway?")
    infra = infra_files(files)
    if all(f.startswith(CHEAP) or f.endswith(".md") for f in files):
        if infra:
            return ask("Only docs, tools and tests changed, but this includes the check or bot scripts (%s): a bot "
                       "run could be needed to confirm they still work. Run it?" % ", ".join(infra[:4]))
        return block("Every changed file is docs, text, tests, tools or skills, so the unit tests alone are enough "
                     "(skill test-scope). Run tools/sh/check.sh with no flag. If a bot run is really needed, add "
                     "FORCE_CHECK=1 to the command.")
    if infra or balance:
        return 0   # the bot itself changed, or a balance run: the agent knows which mode it is checking
    runs = [r[2:] for r in needed_runs(files)]   # e.g. ["split", "region gloamfen"]
    regions = [r.split()[1] for r in runs if r.startswith("region")]
    r1 = set().union(*(COVERS[r] for r in runs if r in COVERS)) - {"full"}
    want = "tools/sh/scope.py says: " + ", ".join("--" + r for r in runs)
    if flag == "full" and r1:
        return block("Run what %s (--split covers all of region 1 in about 5 minutes). --full (~14 min) is "
                     "only for the FULL_ONLY_CHECKS in tests/smoke_arena.gd: add FORCE_CHECK=1 if you need "
                     "those." % want[len("tools/sh/"):].replace("says: ", "names: "))
    if flag == "region":
        if m.group(2) in regions:
            # The start points scope.py names for this region ("" = its own route, the field and siege).
            points = {(r.split() + ["", ""])[3] for r in runs if r.startswith("region") and r.split()[1] == m.group(2)}
            at = re.search(r"--at\s+(\w+)", cmd)
            point = at.group(1) if at else ""
            if point in points:
                return 0
            if not point:
                return block("Only region %s's %s changed (%s), which its own route never plays. Run that instead, or add "
                             "FORCE_CHECK=1 if the field really needs a run." % (m.group(2), ", ".join(sorted(points)), want))
            return ask("--at %s doesn't play every changed file (%s); fine while iterating. Run it?" % (point, want))
        return block("No changed file belongs to region '%s' (%s). Run that instead, or add FORCE_CHECK=1 if this "
                     "region really needs it." % (m.group(2), want))
    have = COVERS[flag] - {"full"}
    if not r1:
        return block("Only later-region files changed, which a region-1 run (--%s) never plays (%s). Run that "
                     "instead, or add FORCE_CHECK=1 if region 1 really needs a run." % (flag, want))
    if not r1 <= have:
        return ask("--%s can't sign off these files (%s); fine while iterating. Run it?" % (flag, want))
    if have - r1:
        return block("--%s is wider than these files need (%s): run that, it is minutes shorter (skill test-scope). "
                     "Add FORCE_CHECK=1 only if you know a wider run is needed (say why to the user)." % (flag, want))
    return 0


if __name__ == "__main__":
    sys.exit(main())
