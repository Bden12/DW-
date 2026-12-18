#!/usr/bin/env python3
"""Tick plan rows from main's git log, so sessions never edit docs/PLAN-*.md status cells by hand.

A row counts as done when a commit on origin/main has a subject like
    Step 227: Lockdown Siege ... (plan row R3-10)
    Step 240: ... (plan rows T1-T5)          ranges and comma lists work
Partial work says so and is skipped:  (plan row R3-13, part 1)
Claims ("Claim: Step ...") never count.

  python3 tools/sh/plan_tick.py            dry run: rows done on main whose Status cell isn't ticked
  python3 tools/sh/plan_tick.py --write    tick them ("✅ step N"; an existing note is kept after it)
  python3 tools/sh/plan_tick.py --ref HEAD read another ref's log (default origin/main)
Run --write in docs-sync (one commit for many rows), not in every step: that is what keeps
step branches from colliding on the plan files.
"""
import glob
import os
import re
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SUBJECT = re.compile(r"^Step (\d+):.*\(plan rows? ([^)]*)\)", re.I)
DONE = re.compile(r"✅|☑|\bdone\b|\bbuilt\b|⏭|skipped|dropped", re.I)
EMPTY = {"", "☐", "⬜", "🔲", "-", "–", "todo", "open", "next"}


def expand(spec):
    """'R3-10' -> [R3-10]; 'T1-T5' -> T1..T5; '130-132' -> 130..132; 'R3-01, R3-02' -> both."""
    rows = []
    for part in re.split(r"\s*(?:,|\band\b)\s*", spec.strip()):
        if not part:
            continue
        m = re.fullmatch(r"([A-Za-z]*)(\d+)\s*[-–]\s*([A-Za-z]*)(\d+)", part)
        if m and m.group(1) == m.group(3) and int(m.group(4)) > int(m.group(2)):
            width = len(m.group(2)) if m.group(2).startswith("0") else 0
            rows += ["%s%0*d" % (m.group(1), width, n) for n in range(int(m.group(2)), int(m.group(4)) + 1)]
        else:
            rows.append(part)
    return rows


def done_rows(ref):
    log = subprocess.run(["git", "-C", ROOT, "log", ref, "--format=%s"], capture_output=True, text=True,
                         check=True).stdout
    found = {}
    for line in log.splitlines():
        m = SUBJECT.match(line)
        if not m or re.search(r"\bpart\b|\bwip\b", m.group(2), re.I):
            continue
        for row in expand(m.group(2)):
            found.setdefault(row.upper(), set()).add(int(m.group(1)))
    return found


def cells(line):
    return [c.strip() for c in line.strip().strip("|").split("|")]


def scan(path):
    """Yield (line_index, row_id, status_cell_index) for every table row that has a Status column."""
    lines = open(path, encoding="utf-8").read().split("\n")
    status = None
    for i, line in enumerate(lines):
        if not line.lstrip().startswith("|"):
            status = None
            continue
        c = cells(line)
        if status is None:
            status = next((k for k, h in enumerate(c) if h.lower() == "status"), -1)
            continue
        if status < 0 or set(line.strip()) <= set("|-: "):
            continue
        if len(c) > status:
            yield i, c[0].strip("*` "), status
    return lines


def main():
    args = sys.argv[1:]
    ref = args[args.index("--ref") + 1] if "--ref" in args else "origin/main"
    write = "--write" in args
    done = done_rows(ref)
    where = {}
    for path in sorted(glob.glob(os.path.join(ROOT, "docs", "PLAN-*.md"))):
        for i, row, k in scan(path):
            where.setdefault(row.upper(), []).append((path, i, k))
    changes = {}
    for row, steps in sorted(done.items()):
        spots = where.get(row, [])
        if len(spots) != 1:
            if len(spots) > 1:
                print("skip %s: in %d plans (%s)" % (row, len(spots),
                      ", ".join(os.path.basename(p) for p, _, _ in spots)))
            continue
        path, i, k = spots[0]
        changes.setdefault(path, []).append((i, k, row, sorted(steps)))
    total = 0
    for path, items in changes.items():
        lines = open(path, encoding="utf-8").read().split("\n")
        edited = False
        for i, k, row, steps in items:
            parts = lines[i].split("|")
            # parts[0] is what precedes the first '|'; cell k is parts[k + 1]
            old = parts[k + 1].strip()
            if DONE.search(old):
                continue
            tick = "✅ step " + ", ".join(map(str, steps))
            new = tick if old.lower() in EMPTY else "%s; %s" % (tick, old)
            print("%s %s: %r -> %r" % (os.path.relpath(path, ROOT), row, old, new))
            parts[k + 1] = " %s " % new
            lines[i] = "|".join(parts)
            edited = True
            total += 1
        if write and edited:
            open(path, "w", encoding="utf-8").write("\n".join(lines))
    if not total:
        print("Every plan row done on %s is ticked." % ref)
    elif not write:
        print("%d row(s) to tick: run with --write (in docs-sync)." % total)
    return 0


if __name__ == "__main__":
    sys.exit(main())
