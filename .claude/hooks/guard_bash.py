#!/usr/bin/env python3
"""PreToolUse hook for Bash: keep the cheap defaults (see CLAUDE.md, skills lean-session, test-scope).

Blocks (exit 2, message goes back to the model) only two wasteful patterns:
1. Running the unit tests or the bot directly through Godot instead of tools/sh/check.sh
   (raw output is thousands of noise lines).
2. Starting a bot run (check.sh --smoke/--spire/--full) when every changed file is docs, text, tests,
   tools or skills, where the unit tests alone are enough.
Put FORCE_CHECK=1 in the command to override either (for example when a tool change needs a bot run).
Any failure inside the hook lets the command through.
"""
import json
import re
import subprocess
import sys

CHEAP_PREFIXES = ("docs/", "tests/", "tools/", ".claude/", "README", "CLAUDE.md", ".gitignore")


def changed_files():
    out = set()
    for cmd in (["git", "diff", "--name-only", "origin/main...HEAD"], ["git", "diff", "--name-only", "HEAD"],
                ["git", "ls-files", "--others", "--exclude-standard"]):
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=20)
        if r.returncode == 0:
            out.update(l for l in r.stdout.splitlines() if l.strip())
    return out


def main():
    try:
        cmd = json.load(sys.stdin).get("tool_input", {}).get("command", "")
    except Exception:
        return 0
    if "FORCE_CHECK=1" in cmd:
        return 0
    if re.search(r"(godot|\$GODOT)\S*\s.*--script\s+res://tests/(run_tests|smoke_arena)\.gd", cmd) and "check.sh" not in cmd:
        print("Use tools/sh/check.sh [--smoke|--spire|--full] instead of running Godot's tests directly: "
              "it prints only failures and totals (full logs in /tmp/unit.log, /tmp/smoke.log). "
              "Add FORCE_CHECK=1 to the command if you really need the raw run.", file=sys.stderr)
        return 2
    if re.search(r"check\.sh\s+--(smoke|spire|full)", cmd):
        try:
            files = changed_files()
        except Exception:
            return 0
        if files and all(f.startswith(CHEAP_PREFIXES) for f in files) and not any(
                f.startswith(("tools/blender", "tests/smoke", "tools/balance", "tools/sh/check")) for f in files):
            print("Every changed file is docs, text, tests, tools or skills, so the unit tests alone are enough "
                  "(skill test-scope). Run tools/sh/check.sh with no flag. If a tool or bot change really needs a "
                  "bot run, add FORCE_CHECK=1 to the command.", file=sys.stderr)
            return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
