#!/usr/bin/env python3
"""Keep ShardFall's skills usable by every agent (skill `skill-authoring`).

.claude/skills/ is the source (Claude Code). This script:
  (no args)        copies it to .agents/skills/ (Codex reads that), removing skills that are gone,
                   and reports the description budget;
  --check          changes nothing; exits 1 if .agents/skills/ is out of date or a description is too long;
  --chatgpt DIR    writes one .zip per skill to DIR for uploading to ChatGPT (Plugins > Skills > Add >
                   Upload from your computer), plus `shardfall-project.zip`, a skill built from AGENTS.md
                   so ChatGPT knows the project's rules without the repo.
Plain Python 3.8+, no packages; runs the same on Windows, Linux and macOS.
"""
import argparse
import filecmp
import os
import re
import shutil
import sys
import zipfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, ".claude", "skills")
DST = os.path.join(ROOT, ".agents", "skills")
DESC_MAX = 400      # characters per description (Agent Skills allows 1024; ours load every session)
BUDGET = 10000      # all descriptions together (raised from 7000); Codex keeps only about 8000, so past that it may drop skills


def skills():
    return sorted(d for d in os.listdir(SRC) if os.path.isfile(os.path.join(SRC, d, "SKILL.md")))


def files_of(base):
    out = []
    for dirpath, _, names in os.walk(base):
        for n in names:
            if n.endswith((".pyc",)) or "__pycache__" in dirpath:
                continue
            out.append(os.path.relpath(os.path.join(dirpath, n), base).replace(os.sep, "/"))
    return sorted(out)


def description(skill):
    text = open(os.path.join(SRC, skill, "SKILL.md"), encoding="utf-8").read()
    m = re.search(r"^description:\s*(.+)$", text, re.M)
    return m.group(1).strip() if m else ""


def budget_report(quiet=False):
    problems = []
    total = 0
    for s in skills():
        d = description(s)
        total += len(d)
        if not d:
            problems.append(f"{s}: no description")
        elif len(d) > DESC_MAX:
            problems.append(f"{s}: description is {len(d)} characters (max {DESC_MAX})")
    if total > BUDGET:
        problems.append(f"all descriptions: {total} characters (budget {BUDGET})")
    if not quiet:
        print(f"descriptions: {len(skills())} skills, {total} characters (budget {BUDGET})")
    return problems


def diff():
    """Return the list of differences between SRC and DST."""
    out = []
    src_skills = set(skills())
    dst_skills = set(os.listdir(DST)) if os.path.isdir(DST) else set()
    for s in sorted(dst_skills - src_skills):
        out.append(f"extra in .agents: {s}")
    for s in sorted(src_skills):
        a, b = os.path.join(SRC, s), os.path.join(DST, s)
        fa = files_of(a)
        fb = files_of(b) if os.path.isdir(b) else []
        for f in sorted(set(fa) | set(fb)):
            if f not in fb:
                out.append(f"missing in .agents: {s}/{f}")
            elif f not in fa:
                out.append(f"extra in .agents: {s}/{f}")
            elif not filecmp.cmp(os.path.join(a, f), os.path.join(b, f), shallow=False):
                out.append(f"differs: {s}/{f}")
    return out


def mirror():
    changes = diff()
    if os.path.isdir(DST):
        shutil.rmtree(DST)
    os.makedirs(DST)
    for s in skills():
        shutil.copytree(os.path.join(SRC, s), os.path.join(DST, s),
                        ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))
    with open(os.path.join(DST, "README.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write("Generated copy of `.claude/skills/` for Codex. Do not edit here: edit `.claude/skills/`, "
                "then run `python tools/sh/sync_skills.py`.\n")
    return [c for c in changes if not c.endswith("/README.md") and c != "extra in .agents: README.md"]


def project_skill_md():
    agents = open(os.path.join(ROOT, "AGENTS.md"), encoding="utf-8").read()
    head = ("---\n"
            "name: shardfall-project\n"
            "description: The ShardFall game project's standing rules - design decisions (dungeons, bosses, "
            "regions, look, animation, enemies, player feel, hitboxes, sound, UI), how work is checked and "
            "merged, and which skill covers which job. Use for any ShardFall question, plan, review or code.\n"
            "---\n\n"
            "ShardFall is a Godot 4.4 game in the GitHub repository Bden12/DW-. In ChatGPT you can't run its "
            "tools (Godot, Blender, the `tools/sh` scripts); use these rules to plan, review, explain or write "
            "code for the user to apply, and say which check from 'Checks' they should run.\n\n")
    return head + agents


def chatgpt(outdir):
    os.makedirs(outdir, exist_ok=True)
    names = skills()
    for s in names:
        path = os.path.join(outdir, s + ".zip")
        with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
            for f in files_of(os.path.join(SRC, s)):
                z.write(os.path.join(SRC, s, f), f"{s}/{f}")
    with zipfile.ZipFile(os.path.join(outdir, "shardfall-project.zip"), "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("shardfall-project/SKILL.md", project_skill_md())
    print(f"wrote {len(names) + 1} skill zips to {outdir}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--chatgpt", metavar="DIR")
    a = ap.parse_args()
    if a.chatgpt:
        chatgpt(a.chatgpt)
        return 0
    if a.check:
        problems = diff() + budget_report(quiet=True)
        problems = [p for p in problems if "README.md" not in p]
        for p in problems:
            print("SKILLS: " + p)
        if problems:
            print("SKILLS: fix the description, then run: python tools/sh/sync_skills.py")
        return 1 if problems else 0
    changes = mirror()
    for c in changes:
        print(c)
    print(f".agents/skills/ now matches .claude/skills/ ({len(changes)} changes)")
    for p in budget_report():
        print("WARNING: " + p)
    return 0


if __name__ == "__main__":
    sys.exit(main())
