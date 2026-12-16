#!/usr/bin/env python3
"""PreToolUse hook for Bash: keep the cheap defaults (CLAUDE.md, skills lean-session and test-scope).

- BLOCK (exit 2, the message goes back to the model) when a test is clearly not needed:
  * Godot's unit tests or the bot run directly instead of through tools/sh/check.sh (raw output is
    thousands of noise lines);
  * a bot run (check.sh --smoke/--spire/--full, balance_run.gd) when every changed file is docs,
    text, skills, tools or unit tests, where the unit tests alone are enough.
- ASK (the user decides) when a bot run could be needed:
  * the changed files include the bot or check scripts themselves;
  * nothing has changed at all (the last commit already passed);
  * the run is wider or narrower than the changed files call for (see needed_level()).
- Otherwise allow. FORCE_CHECK=1 in the command skips this hook. Any failure in the hook allows the command.
"""
import json
import re
import subprocess
import sys

CHEAP = ("docs/", "tests/unit/", "tools/", ".claude/", ".agents/", "README", "CLAUDE.md", "AGENTS.md", ".gitignore")
# Cheap-looking paths that are themselves part of a bot run: changing them may need one.
INFRA = ("tests/smoke_", "tests/run_tests", "tests/test_case", "tools/balance_", "tools/sh/check.sh",
         "tools/hits_table", "tools/boss_hits", "tools/simulate")
# Files whose change only a dungeon run (or a full playthrough) can answer.
DUNGEONISH = re.compile(r"spire|dungeon|boss|leviathan|hazard|forge|evolution|evolve|save|difficult|hard|"
                        r"tuning|enemies/|ambush|trial|secret|crown|floor_|encounter|tile_layout|drops|loot", re.I)
LEVEL = {"smoke": 1, "spire": 2, "full": 3}


def changed_files():
    out = set()
    for cmd in (["git", "diff", "--name-only", "origin/main...HEAD"], ["git", "diff", "--name-only", "HEAD"],
                ["git", "ls-files", "--others", "--exclude-standard"]):
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=20)
        if r.returncode == 0:
            out.update(l for l in r.stdout.splitlines() if l.strip())
    return out


def needed_level(files):
    """The narrowest bot run these files call for: smoke (camp, field, menus) or full (dungeon and beyond)."""
    return "full" if any(DUNGEONISH.search(f) for f in files if f.startswith(("scripts/", "scenes/", "assets/"))) else "smoke"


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
                     "it prints only failures and totals (full logs in /tmp/unit.log, /tmp/smoke.log). "
                     "Add FORCE_CHECK=1 to the command if you really need the raw run.")
    # Only where a command starts (line start, after ; && | or a subshell paren), so a script or commit
    # message that merely mentions "check.sh --full" doesn't trigger it.
    start = r"(?:^|[;&|]|\n)\s*(?:\w+=\S+\s+)*(?:bash\s+)?"
    m = re.search(start + r"\S*check\.sh\s+--(smoke|spire|full)", cmd)
    if not m and not re.search(start + r"\S*godot\S*\s.*res://tools/balance_run\.gd", cmd, re.I) \
            and not re.search(start + r"\$GODOT\s.*res://tools/balance_run\.gd", cmd):
        return 0
    flag = m.group(1) if m else ("full" if "--full" in cmd else "spire")
    try:
        files = changed_files()
    except Exception:
        return 0
    if not files:
        return ask("Nothing has changed since origin/main, and the last commit already passed its checks (skill "
                   "test-scope). Run a bot anyway?")
    infra = sorted(f for f in files if f.startswith(INFRA))
    if all(f.startswith(CHEAP) or f.endswith(".md") for f in files):
        if infra:
            return ask("Only docs, tools and tests changed, but this includes the check or bot scripts (%s): a bot "
                       "run could be needed to confirm they still work. Run it?" % ", ".join(infra[:4]))
        return block("Every changed file is docs, text, tests, tools or skills, so the unit tests alone are enough "
                     "(skill test-scope). Run tools/sh/check.sh with no flag. If a bot run is really needed, add "
                     "FORCE_CHECK=1 to the command.")
    need = needed_level(files)
    if LEVEL[flag] < LEVEL[need]:
        return ask("The changed files touch the dungeon, bosses, hazards, forge, evolution, saves or difficulty, which "
                   "--%s can't sign off (test-scope). Run --%s anyway?" % (flag, flag))
    if LEVEL[flag] > LEVEL[need] and flag != "spire":
        return ask("Nothing changed touches the dungeon or later phases, so --smoke (about 2 min) may be enough. "
                   "Run the full playthrough (10-15 min) anyway?")
    return 0


if __name__ == "__main__":
    sys.exit(main())
