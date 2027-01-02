#!/usr/bin/env python3
"""The wide run (skill test-scope): every region, dungeon, boss, second floor and endgame mode, several side by side.

  python3 tools/sh/wide.py                 everything, before a build or a playtest (never for one step)
  python3 tools/sh/wide.py bosses          one group: unit region1 fields dungeons bosses below deep fault modes
  python3 tools/sh/wide.py nine fault-run  single jobs by name
  python3 tools/sh/wide.py --list          every job and its group
  JOBS=<n>   how many at once (default: one less than the cores, at most 4)

`bosses` is the cheap look at regions 1-4 after a change to shared enemy, combat or player code: every boss alone.
A job that already passed on exactly these game files is skipped (RERUN=1 repeats it), so a run that was stopped or
failed goes on where it was. Each job has its own save folder and log: .logs/wide/<job>.log. Exits 1 if any failed.
"""
import os
import re
import subprocess
import sys
import time

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
LOGS = os.path.join(os.environ.get("SF_LOGS") or os.path.join(ROOT, ".logs"), "wide")
ERRORS = re.compile(r"^ERROR:|SCRIPT ERROR|^ORPHAN|^FAIL", re.M)
BOT, FIXED = "res://tests/smoke_arena.gd", ["--fixed-fps", "60"]


def bot(*args):
    return ["--script", BOT, "--", *args] if args else ["--script", BOT]


def at(region, point):
    return bot("--region", region, "--at", point)


def tool(name, *args, fixed=True):
    return (FIXED if fixed else []) + ["--script", "res://tools/%s.gd" % name] + (["--", *args] if args else [])


REGIONS = ("saltmere", "gloamfen", "aetherworks", "skyreach")
# job: (group, Godot's arguments, time limit in s). The long ones first, so they don't end up alone at the end.
JOBS = {
    "crucible": ("dungeons", at("aetherworks", "dungeon"), 2400),
    "hollow": ("dungeons", at("gloamfen", "dungeon"), 1500),
    "citadel": ("dungeons", at("skyreach", "citadel"), 1500),
    "gloamfen": ("fields", bot("--region", "gloamfen"), 1500),
    "aetherworks": ("fields", bot("--region", "aetherworks"), 1800),
    "skyreach": ("fields", bot("--region", "skyreach"), 1500),
    "smoke": ("region1", bot(), 1200),
    "spire": ("region1", bot("--spire"), 1200),
    "late": ("region1", bot("--late"), 1200),
    "title": ("region1", ["--script", "res://tests/smoke_title.gd"], 300),
    "dawn": ("dungeons", at("skyreach", "sun"), 1500),
    "moonwell": ("dungeons", at("skyreach", "moon"), 1500),
    "starfall": ("dungeons", at("skyreach", "star"), 1500),
    **{"below-" + r: ("below", at(r, "below"), 1500) for r in REGIONS},
    **{"below-modes-" + r: ("modes", tool("under_modes", "region=" + r), 900) for r in REGIONS},
    "zero": ("bosses", at("aetherworks", "boss"), 600),
    "sovereign": ("bosses", at("skyreach", "orrery"), 900),
    "matriarch": ("bosses", at("gloamfen", "matriarch"), 600),
    "thornwarden": ("bosses", at("gloamfen", "thornwarden"), 600),
    "nine": ("bosses", at("aetherworks", "nine"), 600),
    "custodian": ("bosses", at("aetherworks", "custodian"), 600),
    "solarch": ("bosses", at("skyreach", "solarch"), 600),
    "lunarch": ("bosses", at("skyreach", "lunarch"), 600),
    "astrarch": ("bosses", at("skyreach", "astrarch"), 600),
    "leviathan": ("bosses", at("saltmere", "leviathan"), 600),
    "sluiceguard": ("bosses", at("saltmere", "sluiceguard"), 600),
    **{"deep-" + p: ("deep", tool("deep_check", p), 900) for p in ("run", "fall", "gen", "endless", "bad", "gate", "colossus", "chart")},
    "deep-gate-hard": ("deep", tool("deep_check", "gate", "hard"), 900),
    **{"fault-" + p: ("fault", tool("fault_check", p), 900) for p in ("run", "weekly", "late")},
    "wager": ("modes", tool("wager_check", fixed=False), 900),
    "overload": ("modes", tool("overload_check", fixed=False), 900),
    "distortion": ("modes", tool("distort_check", fixed=False), 900),
    "gate-chest": ("modes", tool("gate_chest_check"), 300),
    "challenge": ("modes", tool("challenge_check", fixed=False), 900),
}


def state(*args):
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "sh", "check_state.py"), *args], capture_output=True, text=True)
    return r.returncode, r.stdout.strip()


def godot():
    g = os.environ.get("GODOT")
    return g or subprocess.run(["bash", "-c", ". tools/sh/env.sh; printf %s \"$GODOT\""], cwd=ROOT, capture_output=True, text=True).stdout


def start(name, exe):
    home = os.path.join(LOGS, "user", name)
    os.makedirs(home, exist_ok=True)
    env = dict(os.environ, XDG_DATA_HOME=home, APPDATA=home)
    log = open(os.path.join(LOGS, name + ".log"), "w")
    return subprocess.Popen([exe, "--headless", "--path", ".", *JOBS[name][1]], cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT)


def verdict(name, code):
    """(ok, what to print)."""
    with open(os.path.join(LOGS, name + ".log"), encoding="utf-8", errors="replace") as f:
        text = f.read()
    bad = [l for l in text.splitlines() if ERRORS.search(l)]
    if code == 0 and not bad:
        return True, "%d PASS" % len(re.findall(r"^PASS", text, re.M))
    seen = list(dict.fromkeys(l[:200] for l in bad))
    return False, "exit %s, %d bad lines%s" % (code, len(bad), "".join("\n      " + l for l in seen[:6]))


def unit():
    """The unit tests with every seed (TEST_SWEEP): they fill all the cores, so they run before the rest."""
    env = dict(os.environ, TEST_SWEEP="1")
    return subprocess.run(["bash", "tools/sh/check.sh"], cwd=ROOT, env=env).returncode == 0


def main(args):
    groups = ["unit"] + sorted({g for g, _, _ in JOBS.values()})
    if args == ["--list"]:
        for n, (g, a, _) in JOBS.items():
            print("%-9s %-24s %s" % (g, n, " ".join(a[a.index("--script") + 1:])))
        return 0
    unknown = [a for a in args if a not in groups and a not in JOBS]
    if unknown:
        print("unknown: %s (groups: %s; jobs: wide.py --list)" % (" ".join(unknown), " ".join(groups)))
        return 2
    names = [n for n, j in JOBS.items() if not args or n in args or j[0] in args]
    os.makedirs(LOGS, exist_ok=True)
    began, failed = time.time(), []
    if state("need-import")[0] == 0:
        subprocess.run(["bash", "tools/sh/import.sh"], cwd=ROOT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    if (not args or "unit" in args) and not unit():
        failed.append("unit")
    key = state("key")[1]
    if not os.environ.get("RERUN"):
        done = [n for n in names if state("passed", "wide", n)[0] == 0]
        if done:
            print("skipped, already passed on these exact files: " + " ".join(done))
        names = [n for n in names if n not in done]
    at_once = int(os.environ.get("JOBS") or min(4, max(1, (os.cpu_count() or 4) - 1)))
    exe, waiting, running = godot(), list(names), {}
    while waiting or running:
        while waiting and len(running) < at_once:
            n = waiting.pop(0)
            running[n] = (start(n, exe), time.time())
        time.sleep(0.5)
        for n, (p, t0) in list(running.items()):
            took = time.time() - t0
            if p.poll() is None and took > JOBS[n][2]:
                p.kill()   # only the run started here
                p.wait()
            if p.poll() is None:
                continue
            del running[n]
            ok, why = verdict(n, "timed out" if took > JOBS[n][2] else p.returncode)
            print("%s %-24s %4d s  %s" % ("ok  " if ok else "FAIL", n, took, why), flush=True)
            if ok:
                state("stamp", key, "wide " + n)
            else:
                failed.append(n)
    print("wide: %d jobs in %.0f min, %d failed%s   (logs: %s)" % (
        len(names), (time.time() - began) / 60, len(failed), ": " + " ".join(failed) if failed else "", LOGS))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
