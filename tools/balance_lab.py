#!/usr/bin/env python3
"""Step 621: plays balance runs on a private copy of the game and remembers every one. balance_card.py and balance_tune.py stand on this.

  python tools/balance_lab.py stop      ends whatever the lab is playing, within seconds; every finished run is kept, and the same command carries on later
  python tools/balance_lab.py clean     deletes the private copies (never the finished runs)

- A copy lives in .logs/lab/game_<mark>: scripts, scenes and tools are copied (so editing the repo meanwhile can't reach a run), assets, art and imports are hard links.
- A run is remembered in .logs/lab/runs.jsonl under the game's mark (a hash of every file that can change a fight), so an edited game never reuses an old run.
- The runs are at low priority: the PC stays usable.
"""
import hashlib, json, os, random, re, shutil, statistics as st, subprocess, sys, threading, time
from concurrent.futures import ThreadPoolExecutor, as_completed

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import balance_batch as batch

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAB = os.path.join(ROOT, ".logs", "lab")
RUNS = os.path.join(LAB, "runs.jsonl")
STOP = os.path.join(LAB, "STOP")
COPIED = ["scripts", "scenes", "tests", "tools"]
LINKED = ["assets", "art"]
RUN_CAP = 3600   # s of real time: past this a run hangs
_lock = threading.Lock()


class Stopped(Exception):
    pass


# --- The game's files and a set of changed numbers ---------------------------------------------------

def read(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8", newline="") as f:
        return f.read()


def number_at(lever, text, pattern=None):
    """The match of a lever's number. Its pattern holds {n} where the number is, and must fit exactly once."""
    found = list(re.finditer((pattern or lever["at"]).replace("{n}", r"(?P<n>-?\d+(?:\.\d+)?)").replace("\\n", r"\r?\n"), text, re.M))
    if len(found) != 1:
        raise ValueError(f"lever {lever['id']}: its pattern fits {len(found)} places in {lever['file']}, it must fit 1")
    return found[0]


def value_of(lever):
    return float(number_at(lever, read(lever["file"])).group("n"))


def written(v):
    """As the code writes it: 0.9, 12.0, 0.755."""
    s = f"{v:.3f}".rstrip("0")
    return s + "0" if s.endswith(".") else s


def changed_files(levers, values):
    """{file: its text with the levers' numbers set}, for `values` {lever id: number}."""
    out = {}
    for lever in levers:
        if lever["id"] in values:
            text = out.get(lever["file"]) or read(lever["file"])
            factor = values[lever["id"]] / float(number_at(lever, text).group("n"))
            for p in [lever["at"]] + lever.get("with", []):   # "with": numbers that move by the same share (a stat's growth beside its base)
                m = number_at(lever, text, p)
                text = text[:m.start("n")] + written(float(m.group("n")) * factor) + text[m.end("n"):]
            out[lever["file"]] = text
    return out


def _walk(top):
    for d, dirs, files in os.walk(os.path.join(ROOT, top)):
        dirs[:] = sorted(x for x in dirs if x != "__pycache__")
        for f in sorted(files):
            yield os.path.relpath(os.path.join(d, f), ROOT).replace("\\", "/")


def _in_a_fight(rel):
    if rel.startswith("tests/"):
        return rel.startswith(("tests/smoke_arena", "tests/fixtures/"))
    if rel.startswith("tools/"):
        return rel in ("tools/balance_run.gd", "tools/human_hand.gd", "tools/fitted_hands.json", "tools/build_stages.gd")
    return not rel.endswith((".uid", ".import"))


def mark(files):
    """A short hash of everything that can change a fight, with `files` {file: text} in place of what is on disk."""
    h = hashlib.sha256()
    for top in COPIED + LINKED + ["project.godot"]:
        for rel in (_walk(top) if os.path.isdir(os.path.join(ROOT, top)) else [top]):
            if not _in_a_fight(rel):
                continue
            h.update(rel.encode())
            if top in LINKED:
                h.update(str(os.path.getsize(os.path.join(ROOT, rel))).encode())
            elif rel in files:
                h.update(files[rel].replace("\r\n", "\n").encode())
            else:
                with open(os.path.join(ROOT, rel), "rb") as f:
                    h.update(f.read().replace(b"\r\n", b"\n"))
    return h.hexdigest()[:12]


def copy_game(m, files):
    """The private copy for mark `m`. Whole or not there: it is built under another name first."""
    to = os.path.join(LAB, "game_" + m)
    if os.path.isdir(to):
        return to
    tmp = to + ".part"
    shutil.rmtree(tmp, ignore_errors=True)
    tops = [(t, False) for t in COPIED] + [(t, True) for t in LINKED] + [(".godot", False)]
    for top, link in tops:
        for d, dirs, names in os.walk(os.path.join(ROOT, top)):
            dirs[:] = [x for x in dirs if x not in ("__pycache__", "editor", "shader_cache")]
            rel = os.path.relpath(d, ROOT)
            os.makedirs(os.path.join(tmp, rel), exist_ok=True)
            as_link = link or "imported" in rel.replace("\\", "/").split("/")
            for n in names:
                a, b = os.path.join(d, n), os.path.join(tmp, rel, n)
                if as_link:
                    try:
                        os.link(a, b)
                        continue
                    except OSError:
                        pass   # another disk, or one without links
                shutil.copy2(a, b)
    shutil.copy2(os.path.join(ROOT, "project.godot"), tmp)
    for rel, text in files.items():
        with open(os.path.join(tmp, rel), "w", encoding="utf-8", newline="") as f:
            f.write(text)
    for wait in [1, 3, 10, 30, 0]:
        try:
            os.rename(tmp, to)
            break
        except PermissionError:   # Windows: a virus scan still has a new file open
            if wait == 0:
                raise
            time.sleep(wait)
    return to


def drop_copies(keep=()):
    if os.path.isdir(LAB):
        for n in os.listdir(LAB):
            if n.startswith("game_") and n not in {"game_" + k for k in keep}:
                shutil.rmtree(os.path.join(LAB, n), ignore_errors=True)   # links only: the files they point to stay


# --- Runs --------------------------------------------------------------------------------------------

def remembered():
    out = {}
    if os.path.exists(RUNS):
        with open(RUNS, encoding="utf-8") as f:
            for line in f:
                try:
                    r = json.loads(line)
                except ValueError:
                    continue   # a line cut off when the PC went down
                out[r["key"]] = r
    return out


def play(folder, key, args, hands, seed):
    log = os.path.join(LAB, "logs", re.sub(r"[^\w.-]+", "_", key) + ".log")
    os.makedirs(os.path.dirname(log), exist_ok=True)
    cmd = [os.environ["GODOT"], "--headless", "--fixed-fps", "60", "--path", folder, "--script", "res://tools/balance_run.gd", "--",
           "--no-hud", "--hands", hands, "--seed", str(seed), *args.split()]
    low = {"creationflags": subprocess.BELOW_NORMAL_PRIORITY_CLASS} if os.name == "nt" else {}
    t0 = time.time()
    with open(log, "w") as f:
        p = subprocess.Popen(cmd, stdout=f, stderr=subprocess.STDOUT, **low)
        while p.poll() is None:
            if os.path.exists(STOP) or time.time() - t0 > RUN_CAP:
                p.kill()   # only ever the run started here
                p.wait()
                if os.path.exists(STOP):
                    raise Stopped()
                break
            time.sleep(0.5)
    text = open(log, errors="replace").read()
    run = next((json.loads(x[8:]) for x in text.splitlines() if x.startswith("BALANCE {")), None)
    out = {k: run[k] for k in batch.KEEP if k in run} if run else {}
    out.update(key=key, seed=seed, broken=batch.broken(run, text), real_s=round(time.time() - t0))
    return out


def get(plan, jobs, levers=(), values=None, say=None):
    """Plays what is missing of `plan` [(args, hands, seeds)] on the game with `values` set; {(args, hands): {seed: run}}."""
    values = values or {}
    say = say or (lambda x: print(x, flush=True))
    files = changed_files(levers, values)
    m = mark(files)
    have = remembered()
    key = lambda a, h, s: f"{m}|{a}|{h}|{s}"
    todo = [(a, h, s) for a, h, seeds in plan for s in seeds if key(a, h, s) not in have]
    if todo:
        if os.path.exists(STOP):
            os.remove(STOP)
        folder = copy_game(m, files)
        say(f"  playing {len(todo)} runs, {jobs} at a time (python tools/balance_lab.py stop ends it; finished runs are kept)")
        t0 = time.time()
        with ThreadPoolExecutor(jobs) as pool:
            waiting = [pool.submit(play, folder, key(*t), *t) for t in todo]
            try:
                for i, w in enumerate(as_completed(waiting), 1):
                    r = w.result()
                    with _lock, open(RUNS, "a", encoding="utf-8") as f:
                        f.write(json.dumps(r) + "\n")
                    have[r["key"]] = r
                    left = (time.time() - t0) / i * (len(todo) - i)
                    say(f"  {i}/{len(todo)} {r['key'].split('|', 1)[1]}: {r['broken'] or 'ok'}, {r['real_s']} s, about {left / 60:.0f} min left")
            except Stopped:
                for w in waiting:
                    w.cancel()
                raise
    return {(a, h): {s: have[key(a, h, s)] for s in seeds} for a, h, seeds in plan}


# --- Statistics --------------------------------------------------------------------------------------

def spread(draw, n=2000):
    """The 90% range of `draw(rng)`, a resampled figure."""
    rng = random.Random(621)
    xs = sorted(draw(rng) for _ in range(n))
    return xs[int(n * 0.05)], xs[int(n * 0.95)]


def again(rng, xs):
    return st.mean(rng.choices(xs, k=len(xs)))


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else ""
    if what == "stop":
        os.makedirs(LAB, exist_ok=True)
        open(STOP, "w").close()
        print("stopping: the runs in play end within seconds, finished ones are kept")
    elif what == "clean":
        drop_copies()
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
