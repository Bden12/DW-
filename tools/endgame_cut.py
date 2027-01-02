#!/usr/bin/env python3
"""Cuts the endgame showcase (step 714): the siege, the modes and every endgame activity, told line by line by the patch-notes voice.

    python3 tools/endgame_cut.py <clip dir> <project> <out.mp4> [--only siege,fault] [--draft]

<clip dir>: the shots of tools/sh/trailer_endgame.sh. <project>: script.json, and once the voice is recorded (skill `patch-video`,
narrate.py build) narration.wav + timing.json. Without them the same cut is made on music, with the words as subtitles, each line held for as long as
it would take to say: record the voice later and run this again, nothing else changes.
Every line has its own shots (SHOTS), so a picture lands on its words; every cut lands on a beat of the music (117.5 BPM), and a chapter is
whole bars. CHAPTERS says which stretch of the track a chapter plays. Picture finish, sound softening and sizes are trailer_cut.py's.
--draft: fast and small, for looking at. --only: these chapters alone. --shots: prints name:seconds:from for the recorder, and stops.
"""
import argparse
import json
import math
import os
import re
import subprocess
import sys
import textwrap
from concurrent.futures import ThreadPoolExecutor

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import trailer_cut as tc
import trailer_moves as moves
from trailer_cut import BAR, BEAT, FPS, RATE, TV

LEAD = 0.35            # s from a line's first picture to its first word
TITLE_LEAD = 1.15      # the same for a chapter: the move comes to rest and its title opens before he speaks
VOICE_LUFS, MUSIC_LUFS, DUCK = -16.0, -22.0, 7.0   # dB the music steps back while the voice speaks
GAME_UNDER_VOICE = -10.5   # dB, on top of a shot's own level
# chapter: (title, the line under it, the music: the beat of the track it starts on, or ("to", beat) = it ends there, an impact on its first beat)
# The track: a pad to 32, lone drums to 64, full from 64 (a phrase every 32), a hole at 156-160, the last bar line at 216.
CHAPTERS = {
    "open": ("", "", ("to", 32), 0.0),
    "siege": ("GATE SIEGE", "At the door of the first three dungeons", 32, 0.5),
    "modes": ("DIFFICULTY MODES", "Hard opens when the Zenith Sovereign falls", 64, 0.5),
    "below": ("SECOND FLOORS", "Hard and up: under every dungeon", 32, 0.45),
    "distorted": ("DISTORTED DUNGEONS", "Hard and up: the Distortion Engine in camp", 64, 0.35),
    "deep": ("THE LANTERN DEEP", "Opens when the Spire Leviathan falls", 40, 0.35),
    "wager": ("THE LONG WAGER", "Opens when the Zenith Sovereign falls", 96, 0.45),
    "overload": ("OVERLOAD", "Opens when Nightmare's Sovereign falls", 128, 0.45),
    "fault": ("AETHER FAULTS", "Opens when Nightmare's Sovereign falls", 160, 0.6),
    "challenge": ("CHALLENGE RUNS", "From the title screen, in their own save", 96, 0.4),
    "close": ("", "", ("to", 228), 0.6),
}
# the move into a chapter (trailer_moves.py); menus dissolve in and out, every other cut is hard
MOVES = {"siege": "push", "modes": "whip", "below": "dark", "distorted": "tear", "deep": "dark", "wager": "whip", "overload": "push", "fault": "light", "challenge": "whip", "close": "push"}
# line: the words on the picture, and its shots (clip, start after its REC, share of the line, game sound in dB RMS)
SHOTS = {}
CAPS = {}


def shots(line, cap, *rows):
    SHOTS[line], CAPS[line] = rows, cap


# A name ending in _b is a second take of that shot (trailer_endgame.sh with SEED=7), renamed.
shots("open-1", "", ("sovereign", 0.3, 3, -30), ("e_gate", 0.6, 2, -34))
shots("open-2", "", ("m_rings", 2.0, 1, -31), ("d_court", 1.6, 1, -31), ("w_tide", 2.4, 1, -31), ("f_solarch", 4.6, 1, -31))
shots("siege-1", "WIN THE SIEGE TO OPEN THE DUNGEON", ("s_wave", 0.0, 4, -32), ("siege", 2.0, 3, -32))
shots("siege-2", "WARDS  ·  LANES  ·  THE HEART'S BARE SIDE", ("siege_b", 2.0, 1, -32), ("s_heart", 3.4, 2, -30))
shots("siege-3", "EVERY OFFER HAS A SECOND HALF", ("s_offer", 1.0, 4, -38), ("s_wave_b", 2.6, 2, -32), ("s_heart", 0.2, 3, -30))
shots("modes-1", "NORMAL  ·  HARD  ·  VERY HARD  ·  NIGHTMARE", ("m_stone", 1.8, 2, -38), ("v_fight_b", 0.4, 1, -31))
shots("modes-2", "BOSSES LEARN A NEW ATTACK, UP TO THREE IN A ROW", ("m_rings", 0.6, 5, -29), ("m_wedge", 0.8, 3, -29), ("v_fight", 0.4, 2, -30))
shots("modes-3", "BETTER GEAR GRADES IN EVERY MODE", ("v_fight", 2.8, 1, -30), ("f_astrarch", 1.6, 1, -30))
shots("below-1", "THE BOSS FALLS, A STAIR OPENS", ("d_court", 3.3, 2, -30), ("b_fall", 3.0, 8, -28), ("b_stair", 0.3, 6, -36))
shots("below-2", "THREE PUZZLES, THREE CHIMES, ONE KNELLBORN", ("b_locks", 0.9, 3, -34), ("b_tolmarrow", 1.9, 3, -28), ("b_vesper", 0.7, 2, -29))
shots("distorted-1", "MODIFIERS AND CURSES, ONE REROLL", ("d_page", 1.0, 4, -38), ("d_dark", 0.2, 3, -31), ("b_klaxon", 0.3, 3, -30))
shots("distorted-2", "PAYS IN AETHER CORES", ("d_dark_b", 0.3, 1, -31), ("d_court", 0.4, 1, -29))
shots("deep-1", "STAY IN THE LANTERN'S LIGHT", ("e_walk", 0.3, 4, -36), ("e_ambush", 0.2, 2, -32), ("e_ambush_b", 0.3, 2, -32))
shots("deep-2", "THE LODE WARDEN AT DEPTH 12, THEN NO LAST DEPTH", ("e_gate_b", 1.4, 3, -34), ("e_lode", 0.2, 4, -29), ("e_gate_b", 6.0, 3, -34))
shots("wager-1", "TAKE A BURDEN, RAISE THE POT", ("w_waves", 0.2, 4, -31), ("w_offer", 1.1, 4, -38), ("w_tide_b", 0.3, 3, -31))
shots("wager-2", "FALL, AND THE POT IS GONE", ("w_tide", 0.2, 1, -30), ("w_waves", 4.5, 1, -31))
shots("overload-1", "PICK A DUNGEON, PICK A LEVEL", ("v_page", 0.3, 4, -38), ("b_bellwether", 0.3, 3, -29), ("b_klaxon_b", 0.5, 3, -30))
shots("overload-2", "MYTHIC AT EACH FIRST CLEAR OF 5, 10, 15", ("f_astrarch", 4.6, 1, -29), ("b_vesper", 3.0, 1, -29))
shots("fault-1", "SIX ROOMS  ·  ONE WARDEN  ·  TWELVE MINUTES", ("f_gate", 1.4, 1, -38), ("f_room", 0.2, 1, -31), ("f_solarch", 0.2, 1, -29))
shots("fault-2", "FASTER CLEARS, HIGHER KEYS", ("f_closed", 0.2, 5, -30), ("f_room", 3.0, 9, -30))
shots("fault-3", "THE WEEKLY FAULT: THE SAME FOR EVERYONE", ("f_weekly", 0.0, 9, -38), ("f_solarch_b", 0.6, 10, -29), ("f_room_b", 1.0, 10, -31))
shots("challenge-1", "A NEW CREATURE, YOUR OWN RULES", ("c_title", 0.1, 5, -40), ("c_run", 0.2, 5, -31), ("c_run_b", 0.3, 4, -31))
shots("challenge-2", "", ("d_court_b", 1.0, 1, -29), ("e_lode", 3.2, 1, -29))
shots("close-1", "", ("s_heart", 5.8, 1, -30), ("b_tolmarrow", 5.5, 1, -29), ("f_solarch_b", 4.6, 1, -30), ("sovereign", 6.5, 1, -29))
shots("close-2", "", ("sovereign", 2.4, 1, -99))
TITLE_BEATS = 12
CARD_BEATS = 8
shots("card", "", ("sovereign", 2.6, 1, -99))   # --card: the logo after a chapter that is a video of its own
ENDS = ("close-2", "card")
MENUS = {"s_offer", "m_stone", "d_page", "w_offer", "v_page", "f_gate", "f_weekly", "c_title"}   # full of small print: the words get a darker fade behind them


def lines_of(project, only):
    """Every line with its seconds: as spoken, or as long as it would take (2.35 words a second, and a breath)."""
    script = json.load(open(os.path.join(project, "script.json"), encoding="utf-8"))
    spoken = {}
    path = os.path.join(project, "timing.json")
    if os.path.exists(path) and os.path.exists(os.path.join(project, "narration.wav")):
        spoken = {r["id"]: r for r in json.load(open(path, encoding="utf-8"))}
    out = []
    for ch in script["chapters"]:
        if only and ch["id"] not in only:
            continue
        for i, line in enumerate(ch["lines"], 1):
            lid = f"{ch['id']}-{i}"
            if lid not in SHOTS:
                sys.exit(f"no shots for {lid}: {line['say']}")
            r = spoken.get(lid)
            if spoken and (r is None or r["say"] != line["say"]):
                sys.exit(f"{lid} in script.json is not what timing.json says was recorded: run narrate.py build again")
            secs = r["end"] - r["start"] if r else len(line["say"].split()) / 2.35 + 0.4
            out.append({"id": lid, "ch": ch["id"], "say": line["say"], "secs": secs, "voice": r, "gap": line.get("gap", 0.45)})
    return out


def with_card(lines):
    """A chapter as a video of its own ends on the logo."""
    if lines[-1]["id"] in ENDS:
        return lines
    return lines + [{"id": "card", "ch": lines[-1]["ch"], "say": "", "secs": 0.0, "voice": None, "gap": 0.0}]


def lay_out(lines):
    """Beats for every line and shot: a line is whole beats, a chapter whole bars (its last line takes what is over)."""
    at = 0
    for i, ln in enumerate(lines):
        last = i + 1 == len(lines) or lines[i + 1]["ch"] != ln["ch"] or lines[i + 1]["id"] == "card"
        ln["first"] = i == 0 or lines[i - 1]["ch"] != ln["ch"]
        if ln["first"]:
            start = at
        ln["lead"] = TITLE_LEAD if ln["first"] and CHAPTERS[ln["ch"]][0] else 1.6 if at == 0 else LEAD
        beats = math.ceil((ln["lead"] + ln["secs"] + ln["gap"]) / BEAT)
        if ln["id"] == "close-2":
            beats = max(beats, TITLE_BEATS)
        if ln["id"] == "card":
            beats = CARD_BEATS
        if last:
            beats += -(at + beats - start) % 4
        ln["at"], ln["beats"] = at, beats
        rows, t = SHOTS[ln["id"]], 0
        share = sum(r[2] for r in rows)
        ln["cuts"] = []
        for k, r in enumerate(rows):
            end = beats if k == len(rows) - 1 else max(t + 2, round(beats * sum(x[2] for x in rows[:k + 1]) / share))
            ln["cuts"].append((r[0], r[1], r[3], at + t, end - t))
            t = end
        at += beats
    return at


def bed(lines, total):
    """The track by chapter, joined on the beat; a hit where a chapter asks for one and a riser into it."""
    out = np.zeros((2, int(total * RATE)), np.float32)
    rng = np.random.default_rng(11)
    x = int(0.03 * RATE)
    for ch in dict.fromkeys(ln["ch"] for ln in lines):
        mine = [ln for ln in lines if ln["ch"] == ch]
        at, n = mine[0]["at"], sum(ln["beats"] for ln in mine)
        where, hit = CHAPTERS[ch][2], CHAPTERS[ch][3]
        start = where[1] - n if isinstance(where, tuple) else where
        if start < 0 or start + n > 230:
            print(f"warning: {ch} plays beats {start} to {start + n}, past the track")
        part = tc.decode(tc.MUSIC, tc.MUSIC_OFFSET + max(start, 0) * BEAT - 0.03, n * BEAT + 0.06)
        part[:, :x] *= np.linspace(0, 1, x)
        part[:, -x:] *= np.linspace(1, 0, x)
        tc.add(out, part, at * BEAT - 0.03)
        if hit:
            tc.add(out, tc.boom(rng, 2.4, hit), at * BEAT)
            if at >= 4:
                tc.add(out, tc.riser(rng, 4 * BEAT, hit * 0.5), (at - 4) * BEAT)
    if lines[-1]["id"] == "card":
        tc.add(out, tc.riser(rng, 4 * BEAT, 0.2), (lines[-1]["at"] - 4) * BEAT)
        tc.add(out, tc.boom(rng, 2.4, 0.5), lines[-1]["at"] * BEAT)
    return out


def level(x, lufs, path):
    tc.write_wav(path, x)
    return x * 10 ** ((lufs - tc.loudness(path)) / 20)


def sound(lines, clips, project, work, total):
    n = int(total * RATE)
    music = level(bed(lines, total), MUSIC_LUFS, os.path.join(work, "music.wav"))
    cuts = [c for ln in lines for c in ln["cuts"]]
    recs = [rec_of(clips, c[0]) for c in cuts]
    game = tc.game_sound([(c[0], 0, c[1], c[2]) for c in cuts], recs, [c[3] * BEAT for c in cuts], [c[4] * BEAT for c in cuts], clips, total)[:, :n]
    voice = np.zeros((2, n), np.float32)
    talk = np.zeros(n, np.float32)
    for ln in lines:
        if ln["voice"]:
            at = ln["at"] * BEAT + ln["lead"]
            x = tc.decode(os.path.join(project, "narration.wav"), ln["voice"]["start"], ln["secs"])
            tc.add(voice, x, at)
            talk[int((at - 0.15) * RATE):int((at + ln["secs"] + 0.1) * RATE)] = 1.0
    if talk.any():
        voice = level(voice, VOICE_LUFS, os.path.join(work, "voice.wav"))
        k = int(0.25 * RATE)   # a quarter second down and up again
        c = np.cumsum(np.concatenate([np.zeros(k), talk]))
        talk = (c[k:] - c[:-k]) / k
        music = music * 10 ** (-DUCK * talk / 20)
        game = game * 10 ** (GAME_UNDER_VOICE * talk / 20)
    else:
        music = level(music, -16.0, os.path.join(work, "music.wav"))   # nothing to make room for
    out = music + game + voice
    rng = np.random.default_rng(5)
    for ln in lines:
        if ln["first"] and ln["at"]:
            tc.add(out, moves.whoosh(rng, MOVES[ln["ch"]], RATE), ln["at"] * BEAT - 0.45)
    fade = int(2.5 * RATE)
    out[:, -fade:] *= np.linspace(1, 0, fade)
    k = int(0.3 * RATE)
    out[:, :k] *= np.linspace(0, 1, k)
    return out / max(1.0, np.abs(out).max() / 0.9)


def file_of(clips, name):
    return os.path.join(clips, name + ".avi")


def rec_of(clips, name):
    return int(open(os.path.join(clips, name + ".rec")).read().strip() or 0) / FPS


def text(words, size, x, y, t0, t1, k, font, spaced=True):
    alpha = f"clip(min((t-{t0:.3f})/0.25,({t1:.3f}-t)/0.25),0,1)"
    return (f"drawtext=fontfile='{font}':text='{tc.esc(tc.track(words) if spaced else words)}':fontcolor=white:fontsize={size * k:.0f}:x={x}:y={y}:"
            f"borderw={max(1, size * k / 30):.0f}:bordercolor=black@0.55:shadowcolor=black@0.65:shadowx=0:shadowy={max(1, size * k / 18):.0f}:"
            f"alpha='{alpha}':enable='between(t,{t0:.3f},{t1:.3f})',")


def shade(tall, dark, spans, height, bar, k):
    """A dark fade up from the lower bar, so words over a menu or pale stone can be read."""
    # One set of boxes for every span: a set per shot makes a command line too long for Windows.
    steps, out = 12, ""
    when = "+".join(f"between(t,{a - 0.01:.3f},{b:.3f})" for a, b in spans)
    for i in range(steps):
        h = round(tall * k * (i + 1) / steps)
        out += f"drawbox=x=0:y={height - bar - h}:w=iw:h={h}:color=black@{dark}:t=fill:enable='{when}',"
    return out


def subtitles(ln, height, bar, k, font):
    """The line's words in the lower bar, a sentence or two at a time, each for its share of the line."""
    parts = []
    for s in re.findall(r".+?[.?!:]+(?:\s|$)", ln["say"]):
        if parts and len(parts[-1]) + len(s) < 72:
            parts[-1] += " " + s.strip()
        else:
            parts.append(s.strip())
    t, out = ln["at"] * BEAT + ln["lead"], ""
    size, count = 25, sum(len(p.split()) for p in parts)
    for i, p in enumerate(parts):
        end = t + ln["secs"] * len(p.split()) / count + (0.3 if i + 1 == len(parts) else 0.0)
        rows = [p] if len(p) <= 72 else textwrap.wrap(p, len(p) // 2 + 9)   # two even rows
        for j, row in enumerate(rows):
            y = height - bar / 2 + (j - len(rows) / 2) * size * 1.3 * k + size * 0.18 * k
            out += text(row.replace("'", "\u2019"), size, "(w-text_w)/2", f"{y:.0f}", t, end, k, font, False)
        t = end
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("clips")
    ap.add_argument("project")
    ap.add_argument("out")
    ap.add_argument("--only", default="")
    ap.add_argument("--draft", action="store_true")
    ap.add_argument("--shots", action="store_true")
    ap.add_argument("--card", action="store_true", help="end on the logo: with --only, a chapter as a video of its own")
    ap.add_argument("--subs", action="store_true", help="the spoken words in the lower bar; always on while there is no voice")
    a = ap.parse_args()
    lines = lines_of(a.project, set(filter(None, a.only.split(","))))
    if a.card:
        lines = with_card(lines)
    total = lay_out(lines) * BEAT
    if a.shots:   # half a second over. With the voice recorded the lengths are its own; before that they are a guess
        need = {}
        for name, start, _, _, beats in (c for ln in lines for c in ln["cuts"]):
            was = need.get(name, (0.0, 1e9))
            need[name] = (max(was[0], start + beats * BEAT + 0.5), min(was[1], start))
        print(" ".join(f"{n}:{s:.1f}:{f:.1f}" for n, (s, f) in need.items()))
        return
    work = os.path.join(a.project, "cut" + "-".join(["", *filter(None, a.only.split(","))]))   # two cuts can run at once
    os.makedirs(work, exist_ok=True)
    cuts = [c for ln in lines for c in ln["cuts"]]
    short = False
    for name, start, _, _, beats in cuts:
        left = tc.clip_len(file_of(a.clips, name)) - rec_of(a.clips, name) - start - beats * BEAT
        if left < -0.05:
            short = True
            print(f"warning: {name} from {start} is {-left:.1f} s too short: its last frame freezes")
    width, height = (640, 360) if a.draft else (int(os.environ.get("WIDTH", 1920)), int(os.environ.get("WIDTH", 1920)) * 9 // 16)
    k = height / 720.0
    bar = round(BAR * k / 2) * 2
    font = tc.FONT.replace("\\", "/").replace(":", "\\:")
    track = os.path.join(work, "sound.wav")
    tc.write_wav(track, sound(lines, a.clips, a.project, work, total))
    # One shot at a time to a lossless-looking piece, then the finish over all of it: thirty decoders at once do not fit in memory.
    parts = []
    last = next((ln["cuts"][-1] for ln in lines if ln["id"] in ENDS), None)   # behind the logo: dimmed, out of focus
    starts = {ln["at"]: MOVES[ln["ch"]] for ln in lines if ln["first"] and ln["at"]}
    jobs = []
    for i, cut in enumerate(cuts):
        name, start, _, at, beats = cut
        frames = round((at + beats) * BEAT * FPS) - round(at * BEAT * FPS)
        part = os.path.join(work, f"p{i:02d}.mp4")
        look = f"setpts=PTS-STARTPTS,fps={FPS},scale={width}:{height}:flags=lanczos:{TV},setsar=1,"
        if cut is last:
            look += f"gblur=sigma={9 * k:.1f},eq=brightness=-0.16:saturation=0.9,fade=t=in:st=0:d=0.9:color=white,"
        head, tail, before = starts.get(at), starts.get(at + beats), None
        if i and not head and cut is not last:
            was = cuts[i - 1]
            if (name in MENUS) != (was[0] in MENUS):
                head, before = "mix", (file_of(a.clips, was[0]), rec_of(a.clips, was[0]) + was[1] + was[4] * BEAT)
        jobs.append((part, file_of(a.clips, name), rec_of(a.clips, name) + start, frames, width, height, look, head, tail, before))
        parts.append(part)
    with ThreadPoolExecutor(3) as pool:   # the moves are numpy's work, which lets threads run side by side
        list(pool.map(lambda j: moves.write_part(*j), jobs))
    with open(os.path.join(work, "parts.txt"), "w") as f:
        f.writelines(f"file '{os.path.basename(p)}'\n" for p in parts)
    words = subs = ""
    cards = []   # (file, when, how far down)
    fades = {}
    said = any(ln["voice"] for ln in lines)
    for ln in lines:
        if a.subs or not said:
            subs += subtitles(ln, height, bar, k, font)
        t0, t1 = ln["at"] * BEAT + 0.15, (ln["at"] + ln["beats"]) * BEAT - 0.1
        title, sub = CHAPTERS[ln["ch"]][:2]
        for name, _, _, at, beats in ln["cuts"]:
            if title and ln["id"] != "card":
                menu = name in MENUS
                spans = fades.setdefault((250 if menu and ln["first"] else 130, 0.2 if menu else 0.07), [])
                if spans and abs(spans[-1][1] - at * BEAT) < 0.02:
                    spans[-1] = (spans[-1][0], (at + beats) * BEAT - 0.012)
                else:
                    spans.append((at * BEAT, (at + beats) * BEAT - 0.012))
        if ln["first"] and title:
            secs = min(3.6, t1 - t0 - 0.2)
            card = os.path.join(work, f"title-{ln['ch']}.mov")
            tall = moves.title_card(card, title, sub, secs, width, k, tc.FONT)
            cards.append((card, t0 + 0.2, height - bar - tall - round(14 * k)))
            t0 += secs + 0.3
        if CAPS[ln["id"]] and t1 - t0 > 1.2:
            words += text(CAPS[ln["id"]], 31, "(w-text_w)/2", f"h-{bar}-{62 * k:.0f}", t0, t1, k, font)
    words = "".join(shade(tall, dark, spans, height, bar, k) for (tall, dark), spans in fades.items()) + words
    logo = [ln for ln in lines if ln["id"] in ENDS]
    pic = ("[0:v]eq=contrast=1.05:saturation=1.08,format=gbrp,split[g0][g1];"
           f"[g1]scale=iw/4:ih/4:flags=area,gblur=sigma={3 * k:.2f},scale={width}:{height}:flags=bicubic,eq=brightness=-0.25:contrast=1.3,format=gbrp[bl];"
           f"[g0][bl]blend=all_mode=screen:all_opacity=0.14,format=rgb24,vignette=angle=PI/7,scale={TV},format=yuv420p,{words}"
           f"drawbox=x=0:y=0:w=iw:h={bar}:color=black:t=fill,drawbox=x=0:y=ih-{bar}:w=iw:h={bar}:color=black:t=fill{',' + subs.rstrip(',') if subs else ''}[pic];")
    head = ["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", os.path.join(work, "parts.txt"), "-i", track]
    for i, (card, t, y) in enumerate(cards):
        head += ["-itsoffset", f"{t:.3f}", "-i", card]
        pic += f"[pic][{i + 2}:v]overlay=0:{y}:eof_action=pass:format=auto[pic{i}];".replace("[pic]", f"[pic{i - 1}]" if i else "[pic]", 1)
    if cards:
        pic = pic[:pic.rindex("[pic")] + "[pic];"
    if logo:
        t = logo[0]["at"] * BEAT + 0.15
        head += ["-loop", "1", "-framerate", str(FPS), "-t", f"{total:.3f}", "-i", os.path.join(tc.ROOT, tc.LOGO)]
        pic += (f"[{len(cards) + 2}:v]scale={round(width * 0.5)}:-2:flags=lanczos,format=rgba,fade=t=in:st={t:.3f}:d=0.5:alpha=1[logo];"
                f"[pic][logo]overlay=(W-w)/2:(H-h)/2:enable='gte(t,{t:.3f})':shortest=1,")
    else:
        pic += "[pic]"
    pic += f"fade=t=in:st=0:d=0.6,fade=t=out:st={total - 1.2:.3f}:d=1.2,format=yuv420p[v]"
    subprocess.run(head + ["-filter_complex", pic, "-map", "[v]", "-map", "1:a", "-c:v", "libx264", "-preset", "ultrafast" if a.draft else "slow", "-crf", "30" if a.draft else "18",
                           "-maxrate", f"{16 * max(1, (height / 1080) ** 2):.0f}M", "-bufsize", f"{24 * max(1, (height / 1080) ** 2):.0f}M", "-x264-params", "aq-mode=3:aq-strength=0.9", "-color_range", "tv", "-colorspace", "bt709", "-color_primaries", "bt709",
                           "-color_trc", "bt709", "-c:a", "aac", "-b:a", "192k", "-t", f"{total:.3f}", "-movflags", "+faststart", a.out], check=True)
    print(f"{a.out}: {total:.1f} s, {os.path.getsize(a.out) / 1e6:.1f} MB, {tc.loudness(a.out)} LUFS, {'with the voice' if said else 'NO VOICE YET (subtitles and music)'}{', shots too short' if short else ''}")
    for ln in lines:
        print(f"  {ln['at'] * BEAT:6.1f}s {ln['id']:12s} " + ", ".join(f"{c[0]} {c[4] * BEAT:.1f}" for c in ln["cuts"]))


if __name__ == "__main__":
    main()
