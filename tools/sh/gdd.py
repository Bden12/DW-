#!/usr/bin/env python3
"""Print one GDD section instead of reading a whole page (pages run to 80 KB).

  python3 tools/sh/gdd.py                    list the pages with their sizes
  python3 tools/sh/gdd.py 09                 that page's headings, with line numbers and sizes
  python3 tools/sh/gdd.py 09 "field areas"   the section whose heading contains the text (any case),
                                             down to the next heading of the same or a higher level
  python3 tools/sh/gdd.py "field areas"      the same, searching every page
  --head                                     with a section: its first 40 lines only
A page is its number (9 or 09) or part of its file name (e.g. hazards). Several sections match?
They are listed; add more of the heading's words. Also works on any .md path (docs/art/README.md).
"""
import glob
import os
import re
import signal
import sys

if hasattr(signal, "SIGPIPE"):   # Windows has none
    signal.signal(signal.SIGPIPE, signal.SIG_DFL)   # piping into head is normal
for out in (sys.stdout, sys.stderr):   # a Windows console is cp1252: the pages have arrows and ticks
    out.reconfigure(encoding="utf-8", errors="replace")

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GDD = os.path.join(ROOT, "docs", "gdd")
HEADING = re.compile(r"^(#{1,6})\s+(.*)")


def pages():
    return sorted(glob.glob(os.path.join(GDD, "*.md")))


def find_page(key):
    if os.path.isfile(key):
        return key
    if os.path.isfile(os.path.join(ROOT, key)):
        return os.path.join(ROOT, key)
    if key.isdigit():
        key = "%02d-" % int(key)
    hits = [p for p in pages() if key.lower() in os.path.basename(p).lower()]
    return hits[0] if len(hits) == 1 else None


def headings(lines):
    """[(line_index, level, text)], skipping fenced code."""
    out, fence = [], False
    for i, line in enumerate(lines):
        if line.startswith("```"):
            fence = not fence
        m = None if fence else HEADING.match(line)
        if m:
            out.append((i, len(m.group(1)), m.group(2).strip()))
    return out


def section_end(heads, n, total):
    _, level, _ = heads[n]
    for i, lv, _ in heads[n + 1:]:
        if lv <= level:
            return i
    return total


def read(path):
    return open(path, encoding="utf-8").read().split("\n")


def rel(path):
    return os.path.relpath(path, ROOT)


def toc(path):
    lines = read(path)
    heads = headings(lines)
    print("%s  (%d lines, %d KB)" % (rel(path), len(lines), os.path.getsize(path) // 1024))
    for n, (i, level, text) in enumerate(heads):
        size = sum(len(l) + 1 for l in lines[i:section_end(heads, n, len(lines))])
        print("%5d %s%s  [%.1f KB]" % (i + 1, "  " * (level - 1), text, size / 1024))


def matches(path, words):
    lines = read(path)
    heads = headings(lines)
    out = []
    for n, (i, level, text) in enumerate(heads):
        low = text.lower()
        if all(w in low for w in words):
            out.append((path, lines, heads, n))
    return out


def main():
    args = [a for a in sys.argv[1:] if a != "--head"]
    head = "--head" in sys.argv
    if not args:
        for p in pages():
            print("%4d KB  %s" % (os.path.getsize(p) // 1024, os.path.basename(p)))
        return 0
    page = find_page(args[0])
    if page and len(args) == 1:
        toc(page)
        return 0
    query = " ".join(args[1:] if page else args).lower()
    words = query.split()
    found = []
    for p in ([page] if page else pages()):
        found += matches(p, words)
    # A heading equal to the query beats ones that merely contain it.
    exact = [f for f in found if f[2][f[3]][2].lower().strip("*` ") == query]
    if len(exact) == 1:
        found = exact
    if not found:
        print("No heading contains %r%s. List them: gdd.py <page>" % (query, " in " + rel(page) if page else ""))
        return 1
    if len(found) > 1:
        print("%d headings match; add words or a page:" % len(found))
        for p, _lines, heads, n in found[:30]:
            print("  %s:%d  %s %s" % (rel(p), heads[n][0] + 1, "#" * heads[n][1], heads[n][2]))
        return 1
    p, lines, heads, n = found[0]
    start, end = heads[n][0], section_end(heads, n, len(lines))
    if head:
        end = min(end, start + 40)
    print("%s:%d-%d" % (rel(p), start + 1, end))
    print("\n".join(lines[start:end]).rstrip())
    return 0


if __name__ == "__main__":
    sys.exit(main())
