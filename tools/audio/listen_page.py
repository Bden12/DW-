#!/usr/bin/env python3
"""Builds an old-vs-new listening page for sound effects (the sfx-rework skill).

    python3 tools/audio/listen_page.py OUT_DIR --title "Hazards, round 1" \
        --intro "What changed, in a sentence or two." [--ref origin/main] [--old-wav DIR] \
        [--notes notes.json] ROW [ROW ...]

ROW is one of:
    name            every variant of one sound in a row (footsteps: a 12-step walk)
    combo:family    a melee combo: the family's swing and hit climbing a semitone a step,
                    the finisher with the heavy layer, crit and kill (as the game layers them)
    gun:family      three shots, each landing (blasts for launcher and lobber)
    cycle:hazard    a floor hazard's cycle at its in-game timings and volumes (floor_hazard.gd):
                    cycle:shock, cycle:geyser, cycle:spore
    scene:<name>    sounds in context, at in-game timings and volumes (SCENES below)
    now:<row>       a sound already in the game that nobody has judged: one player, the game's
                    current version, marked "Good as it is" or "Needs work"

New = rendered now by tools/audio/sfx_forge.py (your working copy).
Old = the baked file at --ref (git), else the GDScript recipe exported to --old-wav
      ($GODOT --headless --path . --script res://tools/export_sfx.gd -- DIR all), else none
      (the row says "new sound").
--notes: a JSON object {row: "what to listen for"}.

Writes OUT_DIR/index.html, OUT_DIR/audio/*.mp3 and OUT_DIR/files.json (the `files` argument for
publish_files: publish with title, or republish with slug, base_version and mode "replace").
The page lets the user mark each row and copy their verdicts as text to paste back.
"""
import argparse
import io
import json
import os
import shutil
import subprocess
import sys
import time

import numpy as np
import soundfile as sf
from scipy.signal import resample, resample_poly

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import sfx_forge as F  # noqa: E402

F.foley.WAITING = ()   # the page is where waiting sounds get judged

SR = F.SR
HEAVY = {"greatblade", "warhammer", "mace", "flail", "lance", "breakers"}
# A new name that takes over a moment another sound covers today: what "Old" plays for it.
OLD_AS = {"steam_burst": ("steam_hiss", 1.0), "plate_off": ("react_sunder", 1.0), "status_burn": ("status_on", 1.0), "status_bleed": ("status_on", 1.0), "buff_self": ("status_on", 1.15), "status_spark": ("status_shock", 1.0),
          # Step 412: what one thud and one pop used to play for, at the pitch they played.
          "slam_heavy": ("hit_blunt", 0.57), "slam_light": ("hit_blunt", 0.7), "slam_water": ("hit_blunt", 0.85), "beast_roar": ("hit_blunt", 0.5),
          "war_beat": ("war_drum", 1.15), "flash_blast": ("blast", 1.0), "jaw_snap": ("hit_crush", 0.8), "strike_metal": ("hit_blunt", 1.45), "strike_wood": ("hit_blunt", 1.3),
          **{"hit_spell_" + e: ("hit_shot", 1.0) for e in ("fire", "water", "thunder", "dark", "ground")}}
_cache = {}


def variants(name):
    return F.STEP_VARIANTS if name.startswith("step_") else F.VARIANTS


def new(name, v):
    key = ("new", name, v)
    if key not in _cache:
        try:
            _cache[key] = F.render(name, v).astype(np.float64)
        except KeyError:
            sys.exit("no forge recipe for %s yet: add it to tools/audio/sfx_forge.py first" % name)
    return _cache[key]


def old(name, v, args):
    key = ("old", name, v)
    if key in _cache:
        return _cache[key]
    x = None
    path = "assets/audio/sfx/%s_%d.ogg" % (name, v)
    r = subprocess.run(["git", "-C", ROOT, "show", "%s:%s" % (args.ref, path)], capture_output=True)
    if r.returncode == 0:
        x, sr = sf.read(io.BytesIO(r.stdout))
    elif args.old_wav and os.path.exists(os.path.join(args.old_wav, "%s_v%d.wav" % (name, v % F.VARIANTS))):
        x, sr = sf.read(os.path.join(args.old_wav, "%s_v%d.wav" % (name, v % F.VARIANTS)))
    if x is not None:
        if x.ndim > 1:
            x = x[:, 0]
        if sr == 22050:
            x = resample_poly(x, 160, 73)
        elif sr != SR:
            x = resample(x, int(len(x) * SR / sr))
    _cache[key] = x
    return x


def get(kind, name, v, args, pitch=1.0):
    if kind == "old" and name in OLD_AS and old(name, v, args) is None:   # once shipped, a name is its own "old"
        name, k = OLD_AS[name]
        pitch *= k
    x = new(name, v) if kind == "new" else old(name, v, args)
    if x is None:
        return None
    return resample(x, int(len(x) / pitch)) if pitch != 1.0 else x


def mix(events, length, rng, duck=False):
    """An event is (time, sound, dB[, 1]); five parts = a status or tell, never pushed down. The 1 marks a lead sound (your blow, a parry, you being hurt).
    duck: the proposed mix, where lead sounds push everything else down 8 dB for a moment."""
    if duck:
        lead = mix([e for e in events if len(e) == 4], length, rng)
        rest = mix([e for e in events if len(e) == 3], length, rng)
        plain = mix([e for e in events if len(e) == 5], length, rng)
        a = np.abs(lead)
        hold = np.maximum.reduceat(a, np.arange(0, len(a), 480))
        env, y = np.zeros(len(hold)), 0.0
        for i, v in enumerate(hold):
            y = max(v, y * np.exp(-0.01 / 0.12))
            env[i] = y
        g = 10 ** (-8 * np.clip(env / 0.25, 0, 1) / 20)
        return plain + lead + rest * np.interp(np.arange(len(a)), np.arange(len(g)) * 480, g)
    o = np.zeros(int(length * SR))
    for t, x, db, *_ in events:
        if x is None:
            continue
        s = int(t * SR)
        m = min(len(x), len(o) - s)
        if m > 0:
            o[s:s + m] += x[:m] * 10 ** ((db + rng.uniform(-1.5, 1.5)) / 20)
    return o


def sequence(kind, row, args, rng):
    """The events for one row, or None if this side has nothing to play."""
    if row.startswith("combo:"):
        fam = row[6:]
        ev, t = [], 0.1
        for i in range(4):
            fin = i == 3
            p = 2 ** ((-2 if fin else i) / 12)
            ev.append((t, get(kind, "swing_" + fam, i, args, p), -9))
            if fin:
                ev.append((t, get(kind, "whoosh_heavy", i, args, 0.85), -14))
            c = 0.16 if fam in HEAVY else 0.11
            ev += [(t + c, get(kind, "hit_" + fam, i, args, p), -2), (t + c, get(kind, "impact_flesh", i, args), -7)]
            if fin:
                ev += [(t + c, get(kind, "impact_heavy", 0, args), -5), (t + c, get(kind, "crit_ring", 1, args), -7),
                       (t + c + 0.1, get(kind, "kill", 0, args), -3)]
            t += 0.5 if fam in HEAVY else 0.38
        return ev, t + 1.2
    if row.startswith("gun:"):
        g = row[4:]
        ev, t = [], 0.1
        fly = 0.35 if g in ("launcher", "lobber") else 0.1
        for i in range(3):
            ev += [(t, get(kind, "fire_" + g, i, args), -6), (t + fly, get(kind, "hit_" + g, i, args), -2),
                   (t + fly, get(kind, "impact_flesh", i, args), -7)]
            if g in ("launcher", "lobber"):
                ev.append((t + fly, get(kind, "blast_" + g, i, args), -4))
            t += 0.9 if g in ("rifle", "scattergun", "launcher") else 0.6
        return ev, t + 1.0
    if row.startswith("cycle:"):
        return hazard_cycle(kind, row[6:], args, rng)
    if row.startswith("scene:"):
        sc, length = SCENES[row[6:]]
        if isinstance(sc[1], str):
            ev = combat_scene(kind, args, *sc[1:])
            return ev, max(e[0] for e in ev) + 1.3
        return [(t, get(kind, n, v, args, p), db) for t, n, v, db, p in sc[1]], length
    name = row
    if kind == "old" and get(kind, name, 0, args) is None:
        return None
    if name.startswith("step_"):
        order = list(rng.permutation(variants(name))) * 3
        return [(0.05 + 0.38 * i + rng.uniform(-0.01, 0.01), get(kind, name, int(order[i]), args, rng.uniform(0.96, 1.04)), 0)
                for i in range(12)], 5.2
    xs = [get(kind, name, v, args) for v in range(F.VARIANTS)]
    gap = max(0.5, max(len(x) for x in xs if x is not None) / SR + 0.15)
    return [(0.05 + gap * v, x, 0) for v, x in enumerate(xs)], gap * F.VARIANTS + 0.3


# (label, [(time, sound, variant, dB, pitch)]), length. Volumes and pitches as the game's code plays them.
SCENES = {
    "duel_sword": (("A whole fight, longblade: walk in, combo, block, parry, get hit, finish it", "fight", "longblade", "flesh"), 12.6),
    "duel_sword_b": (("The same fight, second version: the old swing with the new blow", "fight", "longblade", "flesh", True), 0),
    "st_sword": (("Your hits set Burn, Bleed, Chill into Numb, Shock into a Jolt, Exposed", "statuses", "longblade"), 0),
    "st_daggers": (("Fast daggers stacking Poison, then Shock into a Jolt", "statuses", "twinblades"), 0),
    "st_you": (("Enemies hitting you: Poison, Bleed, Burn, Weaken, Exposed, Blind, then a cleanse", "onyou"), 0),
    "slams": (("Big enemies attacking: a sweep, a slam, a water burst, jaws, another slam", "slams"), 0),
    "spells": (("You casting on a pack: neutral, fire, water, thunder, dark, earth, then a fire kill", "spells"), 0),
    "objects": (("You breaking things: a metal post, a wooden banner", "objects"), 0),
    "orders": (("A commander: drum order, banner planted, a counted Volley, the rally horn, and you break the banner", "orders"), 0),
    "fields": (("Fields: poison set down and live, fire touches it and it blows; then frost meets fire", "fields"), 0),
    "bosses": (("Bosses: the ground erupts, a shockwave, jaws, Specimen Zero overheats", "bosses"), 0),
    # Step 489: only the finisher differs between the sides; the combo or shots round it are today's.
    **{"fin_" + f: ((l, "finisher", f), 0) for f, l in (
        ("warhammer", "Warhammer: a combo, twice; the last blow shakes the ground"), ("longblade", "Longblade: a combo, twice; the last cut throws a wave"),
        ("spear", "Spear: a combo, twice; the last thrust sends a bolt"), ("gauntlets", "Gauntlets: a combo, twice; the last palm pushes the air"),
        ("handcannon", "Handcannon: every third shot jumps on to more enemies"), ("rifle", "Rifle: every third shot goes straight through"),
        ("scattergun", "Scattergun: every third shot is a double load"), ("launcher", "Launcher: the third shell scatters bomblets"),
        ("lobber", "Lobber: the third flask bursts twice"), ("burner", "Burner: the third shot leaves the ground burning"))},
    # Step 491: your spells and the element reactions; the fight round them is today's on both sides.
    **{"sp_" + k: ((l, "casting", k), 0) for k, l in (
        ("bolt", "Ember Bolt: five casts at an enemy"), ("flare", "Flare Burst: twice on a pack"), ("frost", "Frost Breath: twice on a pack"),
        ("snare", "Root Snare: twice, in the middle of a fight"), ("help", "Helping yourself: Guard Up, Quickstep, Minor Mend, Purge"),
        ("embers", "Ember Trail: running, leaving fire behind you; an enemy steps in it"))},
    # Step 569: each combo on its own, three times over.
    **{"al_" + k: ((l, "alone", k), 0) for k, l in (
        ("conduct", "Conduct: the strike, then the current reaching three more"), ("blight", "Blight Flare: the swell, then the fireball"),
        ("sunder", "Sunder: the cleave, then the plates coming down"), ("arc_bleed", "Arc Bleed: ta, ta, TAH, then three leaps"),
        ("overload", "Overload: dragged in, blown out, sparks skipping"), ("flashfire", "Flashfire: the warning, then the blast"),
        ("steam", "Steam: fire boiling frost away"))},
    **{"re_" + k: ((l, "reaction", k), 0) for k, l in (
        ("shatter", "Shatter: ice and fire"), ("conduct", "Conduct: ice and lightning, jumping through the pack"), ("blight", "Blight: poison catches fire"),
        ("sunder", "Sunder: armor splits"), ("arc_bleed", "Arc Bleed: a cut that jumps to others"), ("overload", "Overload: fire and lightning"),
        ("flashfire", "Flashfire: poison ground catches fire (the warning, then the blast)"), ("steam", "Steam: fire ground boils the frost away"))},
    "duel_blasts": (("Launcher, lobber, burner", "blasts"), 0),
    **{"arms_" + f: ((l + ": a combo on flesh, then a killing combo on shell", "arms", f), 0) for f, l in (
        ("greatblade", "Greatblade"), ("rapier", "Rapier"), ("lance", "Lance"), ("mace", "Mace"),
        ("flail", "Flail"), ("talons", "Talons"), ("breakers", "Breakers"))},
    "duel_hammer": (("A whole fight, warhammer against a shelled enemy", "fight", "warhammer", "shell"), 15.5),
    "duel_daggers": (("A whole fight, twinblades", "fight", "twinblades", "flesh"), 11.6),
    "duel_guns": (("Gunfight: handcannon, rifle, scattergun, with enemies pressing in", "guns"), 13.0),
    "struck": (("The same longblade on four enemies: flesh, shell, spirit, stone", "struck"), 6.4),
    "menu": (("Using a menu: move down a list, pick, move, back out",
              [(0.1 + 0.19 * i, "ui_move", i, -8, 1.0) for i in range(5)] + [(1.45, "ui_confirm", 0, -6, 1.0)]
              + [(2.3 + 0.19 * i, "ui_move", i + 1, -8, 1.0) for i in range(4)] + [(3.4, "ui_back", 1, -6, 1.0)]
              + [(4.1, "ui_move", 3, -8, 1.0), (4.6, "ui_confirm", 2, -6, 1.0)]), 5.4),
    "guard": (("Blocking: shield up, a blow lands on it, then the parry flash and a parry",
              [(0.1, "guard_up", 0, -8, 1.0), (0.7, "block", 0, 0, 1.0), (1.9, "guard_up", 1, -8, 1.0), (2.5, "block", 1, 0, 1.0),
               (3.7, "guard_up", 2, -2, 1.8), (3.95, "parry", 0, 0, 1.0)]), 5.2),
    "onyou": (("Bad things landing on you: Poison, Bleed, Weaken, Exposed, then a cleanse",
              [(0.1, "status_poison", 0, -6, 1.0), (1.0, "status_bleed", 1, -6, 1.0), (1.9, "status_weaken", 0, -6, 1.0),
               (2.9, "status_exposed", 2, -6, 1.0), (4.0, "cleanse", 0, -6, 1.0)]), 5.4),
    "buffs": (("You are buffed (twice)",
              [(2.4, "buff_self", 0, -8, 1.0), (3.4, "buff_self", 1, -8, 1.0)]), 4.6),
    "wards": (("Siege wards firing: frost, spark, ember, thorn",
              [(0.1, "status_chill", 1, -10, 1.0), (1.1, "status_spark", 1, -10, 1.0), (2.1, "status_on", 1, -8, 1.0), (3.1, "status_numb", 1, -8, 1.0)]), 4.4),
    "arcs": (("Spire Leviathan's lightning: the same spark, played low and loud",
              [(0.1, "status_shock", 0, 2, 0.7), (1.1, "status_shock", 1, 1, 0.8), (1.5, "status_shock", 2, 1, 0.65), (2.6, "status_shock", 3, 6, 0.5)]), 4.2),
    "door": (("A dungeon door: going in, then coming back out",
              [(0.1, "void_pass", 0, 0, 1.0), (2.9, "void_pass", 2, -1, 1.12)]), 5.4),
    "pipe": (("Wall pipe: it builds pressure, then blasts across the arena",
              [(0.1, "pipe_charge", 0, 2, 1.0), (1.8, "pipe_beam", 0, 4, 1.0), (1.8, "pipe_beam", 1, 0, 1.1),
               (4.4, "pipe_charge", 1, 2, 1.0), (5.9, "pipe_beam", 2, 4, 1.0), (5.9, "pipe_beam", 3, 0, 1.1)]), 8.0),
    "pup": (("Spout Pup: it spits a gob of water, the gob lands",
             [(0.1 + 2.4 * i + d, n, i, 0, 1.0) for i in range(3) for d, n in ((0, "pup_spit"), (1.15, "pup_splash"))]), 7.4),
}


def blow(ev, t, c, kind, args, fam, i, mat="flesh", pitch=1.0, heavy=False, crit=False, kill=False, swing=-9, old_swing=False):
    """One melee blow as the game layers it: "old" at today's volumes, "new" at the proposed ones."""
    N = kind == "new"
    g = lambda name, v, p=1.0: get(kind, name, v % 5, args, p)
    ev.append((t, get("old", "swing_" + fam, i % 5, args, pitch), swing - 3) if old_swing and N else (t, g("swing_" + fam, i, pitch), swing))
    ev += [(t + c, g("hit_" + fam, i, pitch), -2, 1), (t + c, g("impact_" + mat, i), -5 if N else -7, 1)]
    if heavy:
        ev += [(t, g("whoosh_heavy", i, 0.85), -20 if N else -14), (t + c, g("impact_heavy", i), -7 if N else -5, 1)]
    if crit:
        ev.append((t + c, g("crit_ring", i), -7, 1))
    if kill:
        ev.append((t + c, g("kill", i), -3, 1))


# Per family: time between hits, contact, the finisher's contact, hits in the combo (SliceContent, MoveSets).
TIMES = {"longblade": (0.34, 0.134, 0.19, 4), "twinblades": (0.18, 0.076, 0.16, 6), "warhammer": (0.6, 0.386, 0.45, 3),
         "greatblade": (0.44, 0.27, 0.39, 3), "rapier": (0.2, 0.08, 0.16, 5), "lance": (0.44, 0.22, 0.39, 3),
         "mace": (0.4, 0.22, 0.33, 4), "flail": (0.45, 0.265, 0.47, 4), "talons": (0.16, 0.063, 0.17, 7),
         "breakers": (0.5, 0.3, 0.39, 3)}


def combat_scene(kind, args, what, fam="", mat="", old_swing=False):
    ev, N = [], kind == "new"
    g = lambda name, v, p=1.0: get(kind, name, v % 5, args, p)
    semis = lambda s: 2 ** (s / 12)
    if what == "struck":
        for i, m in enumerate(("flesh", "shell", "spirit", "earth")):
            for k in range(2):
                blow(ev, 0.1 + i * 1.55 + k * 0.55, 0.11, kind, args, "longblade", i * 2 + k, m, semis(k))
        return ev
    if what == "guns":
        t = 0.2
        for gun, shots, gap, fly in (("handcannon", 6, 0.36, 0.05), ("rifle", 4, 0.78, 0.06), ("scattergun", 4, 0.64, 0.05)):
            for i in range(shots):
                ev += [(t, g("fire_" + gun, i), -6, 1), (t + fly, g("hit_" + gun, i), -4 if N else -2), (t + fly, g("impact_" + ("shell" if gun == "rifle" else "flesh"), i), -7)]
                if i == shots - 1:
                    ev.append((t + fly, g("kill", i), -3, 1))
                t += gap
            t += 0.8
        for i, at in enumerate((1.4, 3.0, 5.1, 8.0, 9.9)):
            ev.append((at, g("whoosh", i, 0.85), -8))
        ev += [(5.35, g("hurt", 0), -1, 1), (0.9, g("step_grass", 2), -6), (3.4, g("step_grass", 5), -6), (3.75, g("step_grass", 1), -6)]
        return ev
    if what in ("orders", "fields", "bosses"):
        h = lambda name, v, p=1.0: get("new", name, v % 5, args, p)      # the fight round it is today's, on both sides
        fight = lambda t, m, k=0: [blow(ev, t + 0.36 * i, 0.134, "new", args, "longblade", i + k, "flesh", semis(i % 3)) for i in range(m)]
        s = lambda t, name, v, db, p=1.0: ev.append((t, g(name, v, p), db, 0, 0))
        if what == "orders":
            s(0.1, "war_drum", 0, 0); fight(0.9, 4)
            s(2.9, "banner_plant", 0, -3); fight(3.5, 3, 1)
            for i in range(3):
                s(5.0 + 1.1 * i, "war_beat", i, -4)
                ev.append((5.35 + 1.1 * i, h("whoosh", i, 1.2), -8))
            fight(6.3, 4, 2)
            s(8.3, "war_horn", 0, 2); fight(9.0, 3, 3)
            for i in range(3):
                ev += [(10.7 + 0.42 * i, h("swing_longblade", i), -9), (10.83 + 0.42 * i, h("strike_wood", i), -6, 1)]
            s(11.67, "banner_break", 0, 0)
            s(13.3, "war_drum", 2, -6, 1.35)
        elif what == "fields":
            s(0.1, "field_place", 0, -8); fight(0.5, 2)
            s(1.1, "field_arm", 0, -5)
            s(2.6, "field_place", 1, -8); s(3.6, "field_arm", 1, -5)
            s(4.6, "flash_ignite", 0, -4); s(5.4, "flash_blast", 0, -2)
            s(7.6, "field_place", 2, -8); s(8.6, "field_arm", 2, -5); s(9.7, "steam_hiss", 0, -3); fight(10.1, 3, 2)
        else:
            s(0.1, "blast", 0, 0); s(2.0, "blast", 1, 3, 0.6); s(4.4, "jaw_snap", 0, -2); s(5.6, "jaw_snap", 1, -2); s(7.0, "steam_hiss", 1, 3, 0.7)
            ev.append((8.6, h("whoosh", 0), -40))
        return ev
    if what in ("slams", "spells", "objects"):
        h = lambda name, v, p=1.0: get("new", name, v % 5, args, p)      # everything else is today's, on both sides
        if what == "slams":
            for i, (nm, db, hurt) in enumerate((("slam_light", -3, 0), ("slam_heavy", 0, 1), ("slam_water", -2, 0), ("jaw_snap", -2, 1), ("slam_heavy", 0, 0))):
                t = 0.1 + i * 1.5
                ev += [(t, h("whoosh_heavy", i, 0.8), -4), (t + 0.42, g(nm, i), db, 0, 0)] + ([(t + 0.43, h("hurt", i), -1, 1)] if hurt else [])
                ev += [(t + 0.85 + 0.32 * k, h("step_dirt", i + k), -4) for k in range(2)]
            return ev
        if what == "objects":
            for i, nm in enumerate(("strike_metal",) * 3 + ("strike_wood",) * 3):
                t = 0.1 + i * 0.55 + (0.4 if i > 2 else 0)
                ev += [(t, h("swing_longblade", i), -9), (t + 0.13, g(nm, i), -6, 1)]
            return ev
        for i, e in enumerate(("hit_shot", "hit_spell_fire", "hit_spell_water", "hit_spell_thunder", "hit_spell_dark", "hit_spell_ground", "hit_spell_fire")):
            for k in range(2):
                t = 0.1 + i * 1.3 + k * 0.5
                ev += [(t, g(e, i + k), -2, 1)] + ([(t + 0.0, h("impact_flesh", i + k), -7, 1)] if N else [])
        return ev + [(t, h("kill", 0), -3, 1)]
    if what in ("statuses", "onyou"):
        # The fight itself is today's on both sides; only the statuses differ. New ones answer 70 ms after the blow.
        lag = 0.07 if N else 0.0
        h = lambda name, v, p=1.0: get("new", name, v % 5, args, p)
        if what == "onyou":
            for i, st in enumerate(("status_poison", "status_bleed", "status_burn", "status_weaken", "status_exposed", "status_on")):
                t = 0.1 + i * 1.15
                ev += [(t, h("whoosh", i, 0.8), -9), (t + 0.3, h("hurt", i), -1, 1), (t + 0.3 + lag, g(st, i), -6, 0, 0)]
            return ev + [(7.5, g("cleanse", 0), -6, 0, 0)]
        if fam == "longblade":
            seq = ["status_burn", "", "status_bleed", "", "status_chill", "status_chill", "status_numb", "", "status_spark", "status_spark", "jolt", "", "status_exposed", ""]
        else:
            seq = ["status_poison", "", "status_poison", "", "", "status_poison", "", "", "status_spark", "", "status_spark", "", "jolt", "", ""]
        gap, c, _, hits = TIMES[fam]
        t, seen = 0.1, set()
        for i, st in enumerate(seq):
            blow(ev, t, c, "new", args, fam, i, "flesh", semis(i % 3))
            if st:
                db = -4 if st in ("jolt", "status_numb") else (-9 if st in seen else -6)
                ev.append((t + c + lag, g(st, i), db, 0, 0))
                seen.add(st)
            t += gap * (1.7 if fam == "longblade" else 1.3)
        return ev
    if what == "finisher":
        h = lambda name, v, p=1.0: get("new", name, v % 5, args, p)
        fin = lambda t, name, v, db, p=1.0: ev.append((t, g("finish_" + name, v, p), db, 0, 0))
        if fam in TIMES or fam in ("spear", "gauntlets"):
            gap, c, fc, hits = TIMES.get(fam, (0.3, 0.13, 0.2, 4) if fam == "spear" else (0.24, 0.08, 0.16, 5))
            name, lag, db = {"warhammer": ("quake", 0.12, -3), "longblade": ("wave", 0.0, -6), "spear": ("spike", 0.0, -6), "gauntlets": ("palm", 0.0, -5)}[fam]
            t = 0.1
            for r in range(2):
                for i in range(hits):
                    last = i == hits - 1
                    at = fc if last else c
                    blow(ev, t, at, "new", args, fam, i + r, "flesh", semis(-2 if last else i), heavy=last or fam == "warhammer", crit=last and r == 1)
                    if last:
                        fin(t + at + lag, name, r, db)
                        ev.append((t + at + lag + 0.05, h("hit_" + fam, r + 2), -8))      # it reaches a second enemy
                    t += gap
                t += 1.1
            return ev
        shots = {"handcannon": 0.36, "rifle": 0.78, "scattergun": 0.64, "launcher": 0.95, "lobber": 0.8, "burner": 0.375}[fam]
        t = 0.1
        for r in range(2):
            for i in range(3):
                k, fly = r * 3 + i, {"launcher": 0.35, "lobber": 0.4}.get(fam, 0.06)
                ev += [(t, h("fire_" + fam, k), -6, 1), (t + fly, h("hit_" + fam, k), -5), (t + fly, h("impact_flesh", k), -7)]
                boom = {"launcher": "blast_launcher", "lobber": "blast_lobber", "burner": "blast"}.get(fam)
                if boom:
                    ev.append((t + fly, h(boom, k), -3 if fam != "burner" else -9, 1))
                if i == 2:
                    if fam == "handcannon":
                        for b in range(2):
                            fin(t + fly + 0.13 * b, "ricochet", r * 2 + b, -7)
                            ev.append((t + fly + 0.13 * b + 0.1, h("hit_handcannon", k + b), -5))
                    elif fam == "launcher":
                        fin(t + fly + 0.15, "cluster", r, -5)
                        ev += [(t + fly + 0.15, h(boom, k + b, 1.25), -9) for b in range(3)]
                    elif fam == "lobber":
                        fin(t + fly + 0.4, "afterburst", r, -4)
                        ev.append((t + fly + 0.4, h(boom, k + 1), -3, 1))
                    elif fam == "burner":
                        for b in range(3):
                            fin(t + fly + 0.5 * (b + 1), "fire", r * 3 + b, -8, 1.0 + 0.08 * b)
                            ev.append((t + fly + 0.5 * (b + 1), h(boom, k + b, 1.25), -9))
                    else:
                        fin(t, "pierce" if fam == "rifle" else "scatter", r, -6)
                t += shots
            t += 1.6 if fam == "burner" else 1.1
        return ev
    if what in ("casting", "reaction", "alone"):
        h = lambda name, v, p=1.0: get("new", name, v % 5, args, p)
        s = lambda t, name, v, db, p=1.0: ev.append((t, g(name, v, p), db, 0, 0))
        fight = lambda t, m, k=0: [blow(ev, t + 0.36 * i, 0.134, "new", args, "longblade", i + k, "flesh", semis(i % 3)) for i in range(m)]
        land = lambda t, e, k: ev.extend([(t, h("hit_spell_" + e, k), -2, 1), (t, h("impact_flesh", k), -7, 1)])
        def meet(at, r):   # two elements meeting: what the game plays, at its volumes and beats
            if fam == "flashfire":
                s(at, "flash_ignite", r, -4)
                s(at + 0.8, "flash_blast", r, -2)
            elif fam == "steam":
                s(at, "steam_burst", r, -3)
            else:
                s(at, "react_" + fam, r, -2)
                s(at, "react_burst_" + fam, r, -1)
                if fam == "conduct":   # one zap as the current reaches each enemy
                    for i, d in enumerate((0.19, 0.27, 0.36)):
                        s(at + d, "conduct_zap", i, -4, 1.0 + 0.07 * i)
                elif fam == "arc_bleed":   # the leaps, a beat apart, a tone higher each
                    for i in range(3):
                        s(at + 0.39 + 0.11 * i, "arc_bleed_leap", i, -3.5, 1.0595 ** (2 * i))
        if what == "alone":
            for r in range(3):
                meet(0.1 + r * (3.4 if fam == "flashfire" else 2.6), r)
        elif what == "reaction":
            for r in range(2):
                t = 0.1 + r * 3.2
                fight(t, 3, r * 2)
                meet(t + 0.72 + 0.134, r)
                fight(t + 2.1, 2, r + 3)
        elif fam == "bolt":
            for i in range(5):
                s(0.1 + 0.62 * i, "spell_bolt", i, -5)
                land(0.1 + 0.62 * i + 0.3, "fire", i)
        elif fam in ("flare", "frost"):
            for r in range(2):
                fight(0.1 + 2.5 * r, 2, r)
                s(1.0 + 2.5 * r, "spell_" + fam, r, -3)
                for k in range(3):
                    land(1.02 + 2.5 * r + 0.012 * k, "fire" if fam == "flare" else "water", r + k)
        elif fam == "snare":
            for r in range(2):
                fight(0.1 + 2.6 * r, 2, r); s(1.0 + 2.6 * r, "spell_snare", r, -3); fight(1.8 + 2.6 * r, 2, r + 2)
        elif fam == "help":
            for i, n in enumerate(("guard", "quick", "mend", "purge")):
                s(0.1 + 1.7 * i, "spell_" + n, i, -3)
        else:
            for i in range(9):
                ev.append((0.1 + 0.3 * i, h("step_grass", i), -4))
            for i in range(7):
                s(0.2 + 0.35 * i, "ember_lay", i, -8)
            for i in range(4):
                s(2.9 + 0.5 * i, "ember_burn", i, -10)
        return ev
    if what == "blasts":
        for i in range(2):
            ev += [(0.1 + i * 1.6, g("fire_launcher", i), -6, 1), (0.65 + i * 1.6, g("blast_launcher", i), -2, 1), (0.66 + i * 1.6, g("hit_launcher", i), -6)]
            ev += [(3.7 + i * 1.3, g("fire_lobber", i), -6, 1), (4.35 + i * 1.3, g("blast_lobber", i), -3, 1), (4.36 + i * 1.3, g("hit_lobber", i), -6)]
        for i in range(5):
            ev += [(6.7 + i * 0.375, g("fire_burner", i), -6, 1), (6.8 + i * 0.375, g("hit_burner", i), -5)]
        return ev + [(8.3, g("kill", 1), -3, 1)]
    gap, c, fc, hits = TIMES[fam]

    def combo(t, first, n, crit=-1, kill=False):
        for i in range(n):
            fin = i == hits - 1
            blow(ev, t, fc if fin else c, kind, args, fam, i + first, mat, semis(-2 if fin else i),
                 heavy=fin or fam == "warhammer", crit=i == crit, kill=kill and i == n - 1, old_swing=old_swing)
            t += gap * (1.6 if fin else 1.0)
        return t
    if what == "arms":
        mat = "flesh"
        t = combo(0.1, 0, hits, crit=hits - 1) + 0.5
        mat = "shell"
        combo(t, 2, hits, crit=1, kill=True)
        return ev
    ev += [(0.1 + 0.34 * i, g("step_grass", i), -4) for i in range(4)]
    t = combo(1.5, 0, hits, crit=hits - 1) + 0.35
    ev += [(t, g("whoosh", 1, 0.8), -9), (t + 0.3, g("block", 0), -3, 1)]          # it swings back: you block
    ev += [(t + 1.0, g("whoosh", 2, 0.8), -9), (t + 1.3, g("parry", 0), 0, 1)]     # and parry
    t = combo(t + 1.75, 2, hits - 1, crit=1) + 0.1
    ev += [(t, g("whoosh_heavy", 0), -6), (t + 0.32, g("hurt", 1), -1, 1)]
    ev += [(t + 0.75 + 0.32 * i, g("step_grass", i + 4), -4) for i in range(2)]
    combo(t + 1.5, 1, hits, crit=hits - 1, kill=True)
    return ev


# floor_hazard.gd's timings and the dB each phase plays its sound at.
def hazard_cycle(kind, h, args, rng):
    ev, t = [], 0.1
    if h == "shock":   # off 2.0 s (hum, idle ticks), warn 0.8 s (crackle), live 1.6 s (zap)
        for i in range(2):
            ev.append((t, get(kind, "shock_hum", i, args), -16))
            ev += [(t + a, get(kind, "shock_tick", i * 2 + k, args), -20) for k, a in enumerate((0.7, 1.6))]
            ev += [(t + 2.0, get(kind, "shock_crackle", i, args), -6), (t + 2.8, get(kind, "shock_zap", i, args), -2)]
            t += 4.4
        ev.append((t, get(kind, "shock_hum", 2, args), -16))
        return ev, t + 2.0
    if h == "geyser":  # warn 1.0 s (rumble), then the burst; a 3.2 s period
        for i in range(3):
            ev += [(t, get(kind, "geyser_rumble", i, args), -3), (t + 1.0, get(kind, "geyser_burst", i, args), 0)]
            t += 3.2
        return ev, t + 0.3
    if h == "spore":   # hissing 0.6 s, the cloud 3.0 s, then it re-arms
        for i in range(2):
            ev += [(t, get(kind, "spore_hiss", i, args), -2), (t + 0.6, get(kind, "spore_burst", i, args), -2)]
            t += 4.0
        return ev, t
    raise SystemExit("unknown hazard cycle " + h)


def label(row):
    if row.startswith("now:"):
        return label(row[4:])
    if row.startswith("scene:"):
        return SCENES[row[6:]][0][0]
    if row.startswith("cycle:"):
        return row[6:].capitalize() + ": its cycle, at in-game timings and volumes"
    if row.startswith("combo:"):
        return row[6:].capitalize() + " combo: climbing hits, then the finisher, crit and kill"
    if row.startswith("gun:"):
        return row[4:].capitalize() + ": three shots, each landing"
    if row.startswith("step_"):
        return row[5:].capitalize() + " (a 12-step walk)"
    return row.replace("_", " ").capitalize() + " (all variants)"


def group(row):
    if row.startswith("now:"):
        return "Already in the game, never judged"
    if row.startswith("scene:fin_"):
        return "Finishers where you hear them"
    if row.startswith("scene:sp_"):
        return "Your spells where you hear them"
    if row.startswith("scene:al_"):
        return "Each on its own"
    if row.startswith("scene:re_"):
        return "Two elements meeting, in a fight"
    if row in F.foley.FINISH + F.foley.SPELLS:
        return "Each on its own"
    if row.startswith("scene:duel"):
        return "Whole fights"
    if row.startswith("scene:st_"):
        return "Statuses in a fight"
    if row.startswith("scene:arms"):
        return "The other weapons"
    if row.startswith("scene:"):
        return "In context"
    if row in F.STATUS or row in F.foley.STRIKES + F.foley.SIGNALS:
        return "Each on its own"
    if row in ("block", "parry", "hurt", "kill", "crit_ring"):
        return "The big moments"
    if row in F.UI:
        return "Menu sounds"
    if row in F.STATUS or row in F.foley.STRIKES + F.foley.SIGNALS:
        return "Buffs and shield" if row in ("cleanse", "buff_on", "buff_self", "guard_up") else "Statuses"
    if row in F.PLACES:
        return "Places"
    if row.startswith("cycle:"):
        return "In context"
    if row.startswith("combo:"):
        return "Melee combos"
    if row.startswith("gun:"):
        return "Guns"
    if row.startswith("step_"):
        return "Footsteps"
    return row.split("_")[0].capitalize()


def lufs(o, tmp):
    """Overall loudness (EBU R128, the broadcast standard)."""
    sf.write(tmp, o, SR)
    out = subprocess.run(["ffmpeg", "-hide_banner", "-i", tmp, "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
    return float([l for l in out.splitlines() if l.strip().startswith("I:")][-1].split()[1])


def write_mp3(o, path, tmp):
    o = o / max(1.0, np.abs(o).max() / 0.98)
    sf.write(tmp, o.astype(np.float32), SR)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-b:a", "128k", path], check=True)
    return [round(float(x.max()), 3) for x in np.array_split(np.abs(o), 90)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("rows", nargs="+")
    ap.add_argument("--title", default="Sounds: old vs new")
    ap.add_argument("--intro", default="")
    ap.add_argument("--ref", default="origin/main")
    ap.add_argument("--old-wav", default="")
    ap.add_argument("--notes", default="")
    args = ap.parse_args()
    notes = json.load(open(args.notes, encoding="utf-8")) if args.notes else {}
    shutil.rmtree(args.out, ignore_errors=True)
    os.makedirs(os.path.join(args.out, "audio"))
    tmp = os.path.join(args.out, "tmp.wav")
    rng = np.random.default_rng(5)
    rows = []
    for row in args.rows:
        rid = row.replace("now:", "").replace(":", "_")
        r = {"g": group(row), "id": rid, "label": label(row), "note": notes.get(row, "")}
        now = row.startswith("now:")
        r["now"] = now
        old_level = None
        for kind in ("old", "new"):
            s = None if now and kind == "new" else sequence(kind, row[4:] if now else row, args, rng)
            o = mix(s[0], s[1], rng, (kind == "new" or row in ("scene:slams", "scene:spells", "scene:objects", "scene:orders", "scene:fields", "scene:bosses") or row.startswith(("scene:st_", "scene:fin_", "scene:sp_", "scene:re_"))) and row.startswith("scene:")) if s else None
            if s and row.startswith("scene:"):
                # Judged on sound, not volume: both at the same overall level.
                o = o / max(1.0, np.abs(o).max() / 0.98)   # as write_mp3 will
                level = lufs(o, tmp)
                if kind == "old":
                    keep, old_level = o, level
                    continue
                if old_level is not None:   # the louder of the two comes down
                    keep = keep * 10 ** (min(0.0, level - old_level) / 20)
                    o = o * 10 ** (min(0.0, old_level - level) / 20)
                    r["old"] = write_mp3(keep, os.path.join(args.out, "audio", "%s_old.mp3" % rid), tmp)
            r[kind] = write_mp3(o, os.path.join(args.out, "audio", "%s_%s.mp3" % (rid, kind)), tmp) if s else None
        rows.append(r)
        print("%-24s old %s" % (row, "yes" if r["old"] else "none"))
    os.remove(tmp)
    page = open(os.path.join(HERE, "listen_page.html"), encoding="utf-8").read()
    esc = lambda t: t.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
    page = (page.replace("__ROWS__", json.dumps(rows)).replace("__TITLE__", esc(args.title))
            .replace("__INTRO__", esc(args.intro)).replace("__KEY__", "sf-verdicts-%d" % int(time.time())))
    open(os.path.join(args.out, "index.html"), "w", encoding="utf-8").write(page)
    out = os.path.abspath(args.out)
    files = [{"as": "index.html", "path": os.path.join(out, "index.html")}] + \
            [{"as": "audio/" + f, "path": os.path.join(out, "audio", f)} for f in sorted(os.listdir(os.path.join(out, "audio")))]
    json.dump(files, open(os.path.join(out, "files.json"), "w"))
    print("%d rows -> %s (publish with files.json)" % (len(rows), out))


if __name__ == "__main__":
    main()
