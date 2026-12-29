"""Records patch notes line by line in the saved narrator voice (skill `patch-video`).

    narrate.py takes  <project> [--only id,id] [--n 4] [--seed 1]   several takes of every line (or of the named lines)
    narrate.py page   <project> [--only id,id]                      listen.html: hear every take, pick one, copy the picks
    narrate.py build  <project> ["picks"]                           narration.wav + timing.json from the picked takes

<project>/script.json:
    {"chapters": [{"id": "siege", "lines": [{"say": "On Normal, you can't lose it. How generous.", "gap": 0.5}]}]}
A line is one breath of thought, 1-3 sentences; a jab stays in the same line as the sentence it answers. `gap` = seconds of
silence after it (default 0.45; a chapter's last line 0.9). `alt` = other spellings of the
same words, which the takes rotate through ("How... generous."): the way to steer a pause or a stress. A line's id is <chapter>-<number>, e.g. siege-1.
Takes already on disk are kept, so redoing a line only adds to it. Picks live in <project>/picks.json ({"siege-1": 3}).

Needs $PATCH_VOICE: a folder with model-base/ (Qwen/Qwen3-TTS-12Hz-1.7B-Base) and voice/<name>.wav + .txt (the words said in
the wav). Run it with that folder's venv (qwen-tts, torch with CUDA, soundfile).
"""
import argparse
import base64
import glob
import html
import json
import os
import re
import subprocess
import sys
import tempfile

import numpy as np
import soundfile as sf

GAP, CHAPTER_GAP = 0.45, 0.9


def lines_of(project):
    script = json.load(open(f"{project}/script.json", encoding="utf-8"))
    out = []
    for ch in script["chapters"]:
        for i, line in enumerate(ch["lines"], 1):
            last = i == len(ch["lines"])
            out.append({"id": f"{ch['id']}-{i}", "chapter": ch["id"], "say": line["say"], "ways": [line["say"], *line.get("alt", [])], "gap": line.get("gap", CHAPTER_GAP if last else GAP)})
    return out


def wanted(project, only):
    rows = lines_of(project)
    if not only:
        return rows
    ids = set(only.split(","))
    missing = ids - {r["id"] for r in rows}
    if missing:
        sys.exit(f"no such line: {', '.join(sorted(missing))}")
    return [r for r in rows if r["id"] in ids]


def takes_of(project, line_id):
    found = {}
    for p in glob.glob(f"{project}/takes/{line_id}_*.wav"):
        found[int(re.search(r"_(\d+)\.wav$", p).group(1))] = p.replace("\\", "/")
    return dict(sorted(found.items()))


def trim(audio, rate):
    """Cuts the quiet off both ends, keeping a little air."""
    hop = rate // 100
    n = len(audio) // hop
    level = np.sqrt((audio[: n * hop].reshape(n, hop) ** 2).mean(1) + 1e-12)
    loud = np.where(level > np.percentile(level, 95) * 0.05)[0]
    if not len(loud):
        return audio
    a = max(loud[0] - 4, 0) * hop
    b = min(loud[-1] + 10, n) * hop
    out = audio[a:b].copy()
    f = min(rate // 100, len(out) // 2)
    out[:f] *= np.linspace(0, 1, f)
    out[-f:] *= np.linspace(1, 0, f)
    return out


def record(args):
    import torch
    from qwen_tts import Qwen3TTSModel
    home = os.environ["PATCH_VOICE"].replace("\\", "/")
    os.makedirs(f"{args.project}/takes", exist_ok=True)
    model = Qwen3TTSModel.from_pretrained(f"{home}/model-base", device_map="cuda:0", dtype=torch.bfloat16)
    ref_text = open(f"{home}/voice/{args.voice}.txt", encoding="utf-8").read().strip()
    prompt = model.create_voice_clone_prompt(ref_audio=f"{home}/voice/{args.voice}.wav", ref_text=ref_text)
    for r in wanted(args.project, args.only):
        have = takes_of(args.project, r["id"])
        first = max(have, default=0) + 1
        todo = args.n if args.only else args.n - len(have)
        if todo <= 0:
            continue
        torch.manual_seed(args.seed * 1000 + first)
        wavs, rate = model.generate_voice_clone(text=[r["ways"][(first - 1 + k) % len(r["ways"])] for k in range(todo)], language=["English"] * todo, voice_clone_prompt=prompt * todo,
                                                non_streaming_mode=True, max_new_tokens=600)
        secs = []
        for k, w in enumerate(wavs):
            w = trim(np.asarray(w, dtype=np.float32), rate)
            sf.write(f"{args.project}/takes/{r['id']}_{first + k}.wav", w, rate)
            secs.append(f"{len(w) / rate:.1f}s")
        print(r["id"], " ".join(secs), flush=True)


def words(text):
    return re.findall(r"[a-z']+", text.lower())


def heard(paths):
    """What Windows' own speech recogniser makes of each take: {path: text}. Empty on other systems. It garbles names, so
    only compare takes of the same line with each other."""
    if os.name != "nt":
        return {}
    with tempfile.TemporaryDirectory() as tmp:
        rows = []
        for i, p in enumerate(paths):
            a, rate = sf.read(p, dtype="float32")
            pad = np.zeros(rate // 2, dtype=np.float32)
            sf.write(f"{tmp}/{i:04d}.wav", np.concatenate([pad, a * 0.9 / max(abs(a).max(), 1e-6), pad]), rate, subtype="PCM_16")
            rows.append(p)
        ps = ("Add-Type -AssemblyName System.Speech; Get-ChildItem '%s\\*.wav' | Sort-Object Name | ForEach-Object { "
              "$r=New-Object System.Speech.Recognition.SpeechRecognitionEngine((New-Object Globalization.CultureInfo 'en-US')); "
              "$r.LoadGrammar((New-Object System.Speech.Recognition.DictationGrammar)); $r.SetInputToWaveFile($_.FullName); $o=@(); "
              "for($i=0;$i -lt 8;$i++){ try { $x=$r.Recognize(); if($x){$o+=$x.Text}else{break} } catch { break } }; $r.Dispose(); "
              "\"$($_.BaseName)|$($o -join ' ')\" }") % tmp.replace("/", "\\")
        out = subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True, errors="replace").stdout
    got = {}
    for row in out.splitlines():
        if "|" in row and row[:4].isdigit():
            got[rows[int(row[:4])]] = row.split("|", 1)[1]
    return got


def suggest(line, takes, text):
    """The safest take: the most words understood, then the length nearest the middle of all takes. It can't judge acting."""
    if not takes:
        sys.exit(f"{line['id']} has no takes yet")
    want = words(line["say"])
    length = {k: sf.info(p).duration for k, p in takes.items()}
    mid = float(np.median(list(length.values())))

    def score(k):
        got = words(text.get(takes[k], ""))
        hit = sum(1 for w in set(want) if w in got) / max(len(set(want)), 1)
        return hit - abs(length[k] - mid) / mid

    return max(takes, key=score)


def load_picks(project):
    p = f"{project}/picks.json"
    return json.load(open(p)) if os.path.exists(p) else {}


def page(args):
    rows = wanted(args.project, args.only)
    takes = {r["id"]: takes_of(args.project, r["id"]) for r in rows}
    text = heard([p for t in takes.values() for p in t.values()])
    picks = load_picks(args.project)
    body = []
    for r in rows:
        best = picks.get(r["id"]) or suggest(r, takes[r["id"]], text)
        cells = []
        for k, p in takes[r["id"]].items():
            mp3 = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-af", "loudnorm=I=-16:TP=-1.5", "-b:a", "96k", "-f", "mp3", "-"], capture_output=True, check=True).stdout
            cells.append(f'<label><input type="radio" name="{r["id"]}" value="{k}"{" checked" if k == best else ""}> Take {k}'
                         f'<audio controls preload="none" src="data:audio/mpeg;base64,{base64.b64encode(mp3).decode()}"></audio></label>')
        body.append(f'<section><h2>{html.escape(r["say"])}</h2><small>{r["id"]}</small>{"".join(cells)}</section>')
    doc = """<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Pick the takes</title><style>
body{background:#0b131e;color:#e8f0f8;font:17px/1.5 system-ui;max-width:760px;margin:0 auto;padding:24px 16px 120px}
section{border-top:1px solid #24364a;padding:18px 0}h2{font-size:19px;margin:0}small{color:#8ea4ba}
label{display:flex;gap:10px;align-items:center;margin-top:10px;flex-wrap:wrap}audio{height:36px;flex:1;min-width:220px}
footer{position:fixed;left:0;right:0;bottom:0;background:#14202f;padding:12px 16px;display:flex;gap:12px;align-items:center;justify-content:center}
button{font:inherit;padding:8px 16px;background:#73e6ff;color:#07131c;border:0;border-radius:6px}output{word-break:break-all;font-size:14px}</style>
<h1>Pick the takes</h1><p>One take is already picked for each line. Change any that don't sound right, then copy your picks and paste them in the chat.</p>
""" + "".join(body) + """<footer><button>Copy my picks</button><output></output></footer><script>
document.addEventListener('play',e=>document.querySelectorAll('audio').forEach(a=>a!==e.target&&a.pause()),true);
document.querySelector('button').onclick=()=>{const t='Picks: '+[...document.querySelectorAll('input:checked')].map(i=>i.name+'='+i.value).join(', ');
document.querySelector('output').textContent=t;navigator.clipboard&&navigator.clipboard.writeText(t).catch(()=>{})}</script>"""
    out = f"{args.project}/listen.html"
    open(out, "w", encoding="utf-8").write(doc)
    print("made", out, f"{os.path.getsize(out) / 1e6:.1f} MB")


def build(args):
    rows = lines_of(args.project)
    picks = load_picks(args.project)
    for k, v in re.findall(r"([\w-]+)\s*=\s*(\d+)", args.picks or ""):
        picks[k] = int(v)
    takes = {r["id"]: takes_of(args.project, r["id"]) for r in rows}
    open_rows = [r for r in rows if picks.get(r["id"]) not in takes[r["id"]]]
    if open_rows:
        text = heard([p for r in open_rows for p in takes[r["id"]].values()])
        for r in open_rows:
            picks[r["id"]] = int(suggest(r, takes[r["id"]], text))
    json.dump(picks, open(f"{args.project}/picks.json", "w"), indent=1)
    parts, timing, t, rate = [], [], 0.0, None
    for i, r in enumerate(rows):
        a, rate = sf.read(takes[r["id"]][picks[r["id"]]], dtype="float32")
        # Every take at the same loudness, so a cut between takes can't be heard as a jump.
        loud = np.sqrt((a[abs(a) > abs(a).max() * 0.05] ** 2).mean())
        a = a * min(0.1 / loud, 0.95 / abs(a).max())
        gap = 0.0 if i == len(rows) - 1 else r["gap"]
        parts += [a, np.zeros(int(gap * rate), dtype=np.float32)]
        end = t + len(a) / rate + int(gap * rate) / rate
        timing.append({"id": r["id"], "chapter": r["chapter"], "start": round(t, 3), "end": round(end, 3), "say": r["say"]})
        t = end
    sf.write(f"{args.project}/narration.wav", np.concatenate(parts), rate)
    json.dump(timing, open(f"{args.project}/timing.json", "w", encoding="utf-8"), indent=1)
    for r in timing:
        print(f"{r['start']:6.1f} - {r['end']:6.1f}  {r['id']}  take {picks[r['id']]}")
    print(f"narration.wav: {t:.1f} s")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("what", choices=["takes", "page", "build"])
    ap.add_argument("project")
    ap.add_argument("picks", nargs="?")
    ap.add_argument("--only", default="")
    ap.add_argument("--n", type=int, default=4)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--voice", default="rival")
    a = ap.parse_args()
    a.project = a.project.replace("\\", "/").rstrip("/")
    {"takes": record, "page": page, "build": build}[a.what](a)
