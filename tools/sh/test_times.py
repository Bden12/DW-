#!/usr/bin/env python3
"""Where the unit tests' time goes, from the last full run's .logs/unit.log.

  python3 tools/sh/test_times.py           the slowest files and tests
  python3 tools/sh/test_times.py --write   also refresh the SLOW table in tests/run_tests.gd, which check.sh shares the
                                           files out by (stale numbers leave one share running long after the others)
"""
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
LOG = os.path.join(os.environ.get("SF_LOGS") or os.path.join(ROOT, ".logs"), "unit.log")
RUNNER = os.path.join(ROOT, "tests", "run_tests.gd")


def main(args):
    text = open(LOG, encoding="utf-8", errors="replace").read()
    files = sorted(((int(ms), f) for ms, f in re.findall(r"^TIME (\d+) ms (\w+)\.gd", text, re.M)), reverse=True)
    tests = sorted(((int(ms), t) for ms, t in re.findall(r"^SLOW (\d+) ms (\S+)", text, re.M)), reverse=True)
    total = sum(ms for ms, _ in files)
    print("%d files, %.0f s in all; the slowest 20 take %.0f%%" % (len(files), total / 1000, 100 * sum(ms for ms, _ in files[:20]) / max(total, 1)))
    for ms, name in files[:10]:
        print("  %6.1f s  %s" % (ms / 1000, name))
    print("slowest tests:")
    for ms, name in tests[:10]:
        print("  %6.1f s  %s" % (ms / 1000, name))
    if "--write" in args:
        want = len([f for f in os.listdir(os.path.join(ROOT, "tests", "unit")) if f.endswith(".gd")])
        if len(files) != want:
            print("not written: the log holds %d of %d files (run tools/sh/check.sh with RERUN=1 first)" % (len(files), want))
            return 1
        rows = "".join('\t"%s": %d,\n' % (f, round(ms / 100)) for ms, f in files if ms >= 1000)
        s = open(RUNNER, encoding="utf-8").read()
        s, n = re.subn(r"const SLOW := \{\n.*?\n\}", lambda _: "const SLOW := {\n" + rows + "}", s, count=1, flags=re.S)
        open(RUNNER, "w", encoding="utf-8").write(s)
        print("SLOW table: %d files" % rows.count("\n"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
