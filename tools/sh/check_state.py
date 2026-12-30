#!/usr/bin/env python3
"""What check.sh already knows, so it never repeats a run that can't tell anything new (skill test-scope).

  key                  hash of every file the game or its tests can load, uncommitted and untracked ones
                       included; docs, *.md and skills are left out (no test reads them)
  same-as-main         exit 0 when that hash is the one of the main commit this branch started from
  passed <run>         exit 0 when <run> ("unit", "smoke", "region skyreach at sun") passed on this key
  stamp <key> <run>..  record passes; does nothing if the files changed since <key> was taken
  need-import          exit 0 when Godot must import first: a class_name its cache lacks, or new/changed assets
  shapes               before an import: have Godot bake the shadow shapes again when their baker changed (import.sh calls it)
  imported             record the import (import.sh calls it)

Kept in this worktree's .logs/. Any failure exits non-zero, which check.sh reads as "run it".
"""
import glob
import hashlib
import os
import re
import subprocess
import sys
import tempfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
LOGS = os.environ.get("SF_LOGS") or os.path.join(ROOT, ".logs")
PASSED = os.path.join(LOGS, "passed.txt")
IMPORTED = os.path.join(LOGS, "imported.txt")
IGNORED = ("docs/", ".claude/", ".agents/")
ASSETS = (".glb", ".gltf", ".png", ".jpg", ".svg", ".webp", ".wav", ".ogg", ".mp3", ".ttf", ".otf", ".hdr", ".exr")


def git(*args, env=None):
    return subprocess.run(("git", "-c", "core.quotepath=off") + args, cwd=ROOT, env=env, check=True,
                          capture_output=True, text=True, encoding="utf-8").stdout


def work_tree():
    """The tree id of the files as they are on disk; the real index is not touched."""
    with tempfile.TemporaryDirectory() as tmp:
        index = os.path.join(tmp, "index")
        real = os.path.join(ROOT, git("rev-parse", "--git-path", "index").strip())
        if os.path.exists(real):   # start from the real one so unchanged files aren't hashed again
            with open(real, "rb") as src, open(index, "wb") as dst:
                dst.write(src.read())
        env = dict(os.environ, GIT_INDEX_FILE=index)
        git("add", "-A", env=env)
        return git("write-tree", env=env).strip()


def entries(tree):
    """[(path, "mode type id")] of a tree."""
    out = []
    for line in git("ls-tree", "-r", tree).splitlines():
        meta, path = line.split("\t", 1)
        out.append((path, meta))
    return out


def digest(rows):
    return hashlib.sha1("\n".join("%s %s" % r for r in rows).encode()).hexdigest()


def key(tree):
    return digest([(p, m) for p, m in entries(tree) if not p.startswith(IGNORED) and not p.endswith(".md")])


def asset_key():
    return digest([(p, m) for p, m in entries(work_tree()) if p.lower().endswith(ASSETS)])


def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read().splitlines()
    except OSError:
        return []


def classes_missing():
    """True when a class_name in the project is not in Godot's class cache under the same path."""
    cache = "\n".join(read(os.path.join(ROOT, ".godot", "global_script_class_cache.cfg")))
    known = set(re.findall(r'"class": &"(\w+)".*?"path": "res://([^"]+)"', cache, re.S))
    for path in git("ls-files", "-co", "--exclude-standard", "--", "*.gd").splitlines():
        try:
            with open(os.path.join(ROOT, path), encoding="utf-8") as f:
                m = re.search(r"^class_name\s+(\w+)", f.read(), re.M)
        except OSError:
            continue
        if m and (m.group(1), path) not in known:
            return True
    return False


BAKER = "tools/import/shadow_shapes.gd"
BAKED = os.path.join(ROOT, ".godot", "shadow_shapes.txt")


def baker():
    with open(os.path.join(ROOT, BAKER), "rb") as f:
        return hashlib.sha1(f.read().replace(b"\r\n", b"\n")).hexdigest()


def rebake():
    """.import files aren't in git: name the baker in those from before step 622, and make Godot import every model again."""
    for path in glob.glob(os.path.join(ROOT, "art", "**", "*.glb.import"), recursive=True):
        with open(path, encoding="utf-8") as f:
            text = f.read()
        new = text.replace('import_script/path=""', 'import_script/path="res://%s"' % BAKER)
        if new != text:
            with open(path, "w", encoding="utf-8", newline="\n") as f:
                f.write(new)
        os.utime(path)   # Godot only looks at a file again when its date has changed
    for path in glob.glob(os.path.join(ROOT, ".godot", "imported", "*.glb-*.md5")):
        os.remove(path)


def main(args):
    cmd = args[0] if args else ""
    if cmd == "key":
        print(key(work_tree()))
        return 0
    if cmd == "same-as-main":
        base = git("merge-base", "HEAD", "origin/main").strip()
        return 0 if key(work_tree()) == key(base) else 1
    if cmd == "passed":
        return 0 if "%s %s" % (key(work_tree()), " ".join(args[1:])) in read(PASSED) else 1
    if cmd == "stamp":
        if len(args) < 3 or key(work_tree()) != args[1]:
            return 1
        lines = read(PASSED)[-200:] + ["%s %s" % (args[1], run) for run in args[2:]]
        with open(PASSED, "w", encoding="utf-8") as f:
            f.write("\n".join(lines) + "\n")
        return 0
    if cmd == "need-import":
        return 0 if classes_missing() or read(IMPORTED) != [asset_key()] or read(BAKED) != [baker()] else 1
    if cmd == "shapes":
        if read(BAKED) != [baker()]:
            rebake()
        return 0
    if cmd == "imported":
        with open(IMPORTED, "w", encoding="utf-8") as f:
            f.write(asset_key() + "\n")
        with open(BAKED, "w", encoding="utf-8") as f:
            f.write(baker() + "\n")
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
