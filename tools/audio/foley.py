#!/usr/bin/env python3
"""EvoShard foley (step 412): combat sounds layered from real CC0 recordings plus the forge's synthesis.

The recordings (docs/audio/README.md "Recordings") sit outside the repo, in SF_SOUND_SOURCES (default
D:/CLAUDESF/sound-sources); foley_slice.py cuts them into single events and writes catalogue.json.
Only the finished, layered sounds are baked into assets/audio/sfx.

Each sound has ONE job in the mix, so six at once still read as one blow:
  swing_*   air, 250 Hz up, gone by the moment of contact
  hit_*     the lead: the snap and the body of the blow, 80 Hz - 8 kHz, loudest in its first 60 ms
  impact_*  what was struck: a material colour just behind the snap, no low end of its own
  impact_heavy  only weight: 40-200 Hz, nothing above
  crit_ring only sparkle, above 2.5 kHz
  kill      the body's end: starts 70 ms late, after the blow that caused it
"""
import json
import os
import types

import numpy as np
import soundfile as sf
from scipy import signal

SR = 48000
SRC = os.environ.get("SF_SOUND_SOURCES", "D:/CLAUDESF/sound-sources")
_cat = None
_files = {}


def catalogue():
    global _cat
    if _cat is None:
        _cat = json.load(open(os.path.join(SRC, "catalogue.json"), encoding="utf-8"))
    return _cat


def _load(p):
    if p not in _files:
        x, sr = sf.read(os.path.join(SRC, p), always_2d=True)
        x = x[:, int(np.argmax(np.abs(x).max(0)))]
        if sr != SR:
            g = np.gcd(sr, SR)
            x = signal.resample_poly(x, SR // g, sr // g)
        _files[p] = (x, sr)
    return _files[p]


def pool(*pats, cen=(0, 1e9), dur=(0, 9), lo=(0, 1), top=None, clip=True):
    """Events whose path holds one of `pats`, within the given ranges. top: keep only events within
    that many dB of their file's loudest (a session's real blows, not its handling noise)."""
    ev = [e for e in catalogue() if any(s in e["p"] for s in pats)]
    if top is not None:
        peak = {}
        for e in ev:
            peak[e["p"]] = max(peak.get(e["p"], -200), e["db"])
        ev = [e for e in ev if e["db"] >= peak[e["p"]] - top]
    ev = [e for e in ev if cen[0] <= e["cen"] <= cen[1] and dur[0] <= e["dur"] <= dur[1]
          and lo[0] <= e["lo"] <= lo[1] and (clip or e["clip"] < 4)]
    if not ev:
        raise ValueError("no takes for %s" % (pats,))
    return ev


def _f(kind, x, f, order=4):
    return signal.sosfilt(signal.butter(order, f, kind, fs=SR, output="sos"), x)


def take(e, n, pitch=1.0, hp=60, lp=None, length=None, tau=None, lead=0.0015):
    """One recorded event: cut, lined up on its attack, pitched, filtered, shaped, peak 1."""
    x, sr = _load(e["p"])
    a = int(e["a"] * SR / sr)
    b = int(e["b"] * SR / sr) if length is None else a + int(length * pitch * SR)
    s = x[max(0, a - 480):min(len(x), b)].copy()
    s = _f("high", s, hp)
    if lp:
        s = _f("low", s, lp)
    if pitch != 1.0:
        s = np.interp(np.arange(0, len(s) - 1, pitch), np.arange(len(s)), s)
    k = int(0.35 * SR) if len(s) > 0.35 * SR else len(s)
    on = int(np.argmax(np.abs(s[:k]) > 0.3 * np.abs(s[:k]).max()))
    s = s[max(0, on - int(lead * SR)):]
    m = min(int(0.02 * SR), len(s) // 3)
    s[-m:] *= np.linspace(1, 0, m) ** 2
    if tau:
        s *= np.exp(-np.arange(len(s)) / SR / tau)
    o = np.zeros(n)
    s = s[:n]
    o[:len(s)] = s
    return o / (np.abs(o).max() + 1e-9)


class Picker:
    """Deals takes so the variants of one sound never share a recording while there are enough."""

    def __init__(self, name, variant):
        import zlib
        self.v, self.seed, self.k = variant, zlib.crc32(name.encode()), 0

    def __call__(self, ev):
        self.k += 1
        order = np.random.default_rng(self.seed + self.k).permutation(len(ev))
        return ev[int(order[self.v % len(ev)])]


def snap(x, amount=0.8):
    """Transient shaping: lifts the attack over the body, so a blow reads as a hit and not a thud."""
    a = np.abs(x)
    fast = _f("low", a, 220, 1)
    slow = _f("low", a, 18, 1)
    g = 1 + amount * np.clip((fast - slow) / (slow + 0.08 * a.max()), 0, 2.5)
    return x * g


def glue(x, drive=1.6):
    """Bus saturation: layers squeezed together until they are one object, peaks rounded off."""
    x = x / (np.abs(x).max() + 1e-9)
    return np.tanh(drive * x) / np.tanh(drive)


def peak_mid(x, f, db):
    """A broad lift around f: the chest of a shot, where small speakers can still play it."""
    b = _f("low", _f("high", x, f / 1.6, 1), f * 1.6, 1)
    return x + (10 ** (db / 20) - 1) * b


def heard_db(x, win=0.05):
    """Loudness as the ear weighs it (roughly A-weighting): deep bass counts for little."""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-9
    a = 1.2589 * 12194.0 ** 2 * f ** 4 / ((f ** 2 + 20.6 ** 2) * np.sqrt((f ** 2 + 107.7 ** 2) * (f ** 2 + 737.9 ** 2)) * (f ** 2 + 12194.0 ** 2))
    y = np.fft.irfft(X * a, len(x))
    w = min(int(win * SR), len(y))
    return 10 * np.log10(np.convolve(y * y, np.ones(w) / w, mode="valid").max() + 1e-12)


def blade(cen=(0, 1e9)):
    return pool("Sword Katana Blade", "Sabre Katana Blade", "Sabre Norse Sword Blade", "Katana Blade on Blade", cen=cen, dur=(0.1, 0.6), top=14)


PILOT = ["swing_longblade", "swing_twinblades", "swing_warhammer", "swing_spear", "swing_gauntlets",
         "hit_longblade", "hit_twinblades", "hit_warhammer", "hit_spear", "hit_gauntlets",
         "hit_handcannon", "hit_rifle", "hit_scattergun", "fire_handcannon", "fire_rifle", "fire_scattergun",
         "impact_flesh", "impact_shell", "impact_spirit", "impact_earth", "impact_heavy",
         "block", "parry", "crit_ring", "hurt", "kill"]
# Second round: every other family, the explosions, the shared whooshes and the per-type fallbacks.
PILOT += ["swing_greatblade", "swing_rapier", "swing_lance", "swing_mace", "swing_flail", "swing_talons", "swing_breakers",
          "hit_greatblade", "hit_rapier", "hit_lance", "hit_mace", "hit_flail", "hit_talons", "hit_breakers",
          "hit_launcher", "hit_lobber", "hit_burner", "fire_launcher", "fire_lobber", "fire_burner",
          "blast_launcher", "blast_lobber", "whoosh", "whoosh_heavy"]
# Rebuilt but not yet approved by ear: the listening page plays the new one, a bake keeps the old.
STATUSES = ["status_on", "status_burn", "status_bleed", "status_poison", "status_chill", "status_spark", "status_numb",
            "status_weaken", "status_exposed", "jolt", "guard_up"]
PILOT += STATUSES
# One thud (hit_blunt) used to stand for every slam, water burst, struck object and a boss's roar, and one pop
# (hit_shot) for every spell. Each moment has its own now.
STRIKES = ["slam_heavy", "slam_light", "slam_water", "beast_roar", "jaw_snap", "strike_metal", "strike_wood",
           "hit_blunt", "hit_shot", "hit_spell_fire", "hit_spell_water", "hit_spell_thunder", "hit_spell_dark", "hit_spell_ground"]
PILOT += STRIKES
# A commander's orders, the fields on the ground and the shared explosion. No drum or horn is among the recordings:
# their pitch is modelled, the hands, wood and skin on them are real.
SIGNALS = ["war_drum", "war_beat", "war_horn", "banner_plant", "banner_break", "field_place", "field_arm",
           "flash_ignite", "flash_blast", "steam_hiss", "steam_burst", "blast"]
PILOT += SIGNALS
# What comes out of the world, props that aren't props, what bursts or breaks, and the per-type blows. The user asked
# for this last batch straight in, with no listening page.
EMERGE = ["burrow_burst", "rise_crack", "hatch_crack", "mimic_breath", "vent_rattle", "pot_gurgle", "urn_smash", "rust_burst",
          "spore_pop", "break_metal", "break_flesh", "break_stone", "hit_slash", "hit_pierce", "hit_crush", "hit_force"]
PILOT += EMERGE
# The Gate Sieges (step 449): wards borrowed the statuses' sounds, the fence and pods whatever was near, and the Door Core,
# a machine, the Rotbloom's wet ones.
SIEGE = ["siege_frost", "siege_spark", "siege_ember", "siege_thorn", "siege_sentinel", "choke_rot", "choke_cables", "fence_up",
         "drop_fall", "drop_land", "core_rise", "core_tell", "core_open", "core_blast", "core_lash", "core_beam", "core_reboot",
         "core_surge", "core_cap"]
PILOT += SIEGE
# The finishers (step 489): a combo's last blow and a gun's third shot were still pure synthesis on top of recorded blows.
# Each plays WITH its blow or report, so it says only what the blow doesn't: the ground, the air, the round flying on.
FINISH = ["finish_quake", "finish_wave", "finish_spike", "finish_palm", "finish_ricochet", "finish_pierce", "finish_scatter",
          "finish_cluster", "finish_afterburst", "finish_fire"]
PILOT += FINISH
# Your spells and the element reactions (step 491). spell_bolt, spell_flare and spell_mend are new: those casts were silent.
SPELLS = ["spell_bolt", "spell_flare", "spell_mend", "spell_guard", "spell_quick", "spell_snare", "spell_purge", "spell_frost", "ember_lay", "ember_burn"]
PAIRS = ["shatter", "conduct", "blight", "sunder", "arc_bleed", "overload", "cauterize", "septic", "rupture",   # step 599
         "immolate", "frostbite", "exsanguinate",   # step 600
         "slag", "black_ice", "deep_freeze",   # step 605
         "brittle", "neurotoxin", "short_out",   # step 606
         "lightning_rod", "wither", "blister"]   # step 608
SPELLS += ["react_" + p for p in PAIRS] + ["react_burst_" + p for p in PAIRS]
# Step 569: the moments that play from a combo's own animation (Conduct's arrivals, Arc Bleed's leaps), and a robot's plate
# coming off, which had borrowed Sunder's first half.
SPELLS += ["conduct_zap", "arc_bleed_leap", "plate_off"]
PILOT += SPELLS
# What every region's puzzles share (step 492).
PUZZLES = ["valve_turn", "plate_step", "plate_solved", "plate_reset", "mirror_notch", "lens_hum", "peal_bell", "peal_wrong", "lamp_catch",
           "slab_crack", "bulwark_clank", "vine_rot", "hook_throw", "hook_latch"]
PILOT += PUZZLES
# Gloamfen (step 493): toads, leeches, eggs, roots, mud, the Rot Heart.
SWAMP = ["toad_croak", "toad_flop", "toad_tongue", "leech_chitter", "leech_latch", "leech_drain", "leech_shake", "egg_pulse", "egg_smash",
         "egg_hatch", "bog_drum", "spore_pod", "spore_drop", "mud_surge", "mud_surface", "stalk_creep", "stalk_burst", "root_burst",
         "bulb_swell", "bulb_burst", "rot_burst", "sac_pop", "roots_creak", "roots_snap", "stump_creak", "poison_spit", "toxic_bubble",
         "rot_tell", "rot_lash", "heart_open", "heart_rise"]
PILOT += SWAMP
# Robots, wards, rifts, sand and falling stone (step 494).
MACHINES = ["volt_croak", "volt_flop", "splice_drain", "conduit_hum", "conduit_burst", "cable_snap", "overseer_order", "overseer_focus",
            "sentry_ping", "sentry_lock", "sentry_shot", "ward_block", "ward_shatter", "mend_pulse", "laser_charge", "run_klaxon", "purge_hum",
            "power_down", "prism_charge", "prism_beam", "rift_hum", "rift_tick", "rift_close", "siege_offer", "cache_grow", "plinth_build",
            "plinth_upgrade", "plinth_sell", "sand_pour", "sand_heartbeat", "sand_drag", "sand_ripple", "vault_rock_warn", "vault_rock_fall",
            "vault_rumble", "vault_seal"]
PILOT += MACHINES
# Skyreach and every bell (step 495).
SKY = ["aurora_chime", "zenith_drum", "zenith_chime", "star_drain", "star_flare", "comet_whoosh", "comet_impact", "moon_hum", "moon_burst",
       "cloud_shadow", "cloud_breach", "shell_reflect", "shell_tear", "shell_regrow", "bell_toll", "bell_hit", "bell_raise", "bell_crack",
       "bell_roll", "moon_well", "moon_chime", "moon_gone", "moon_tide", "star_fall", "star_crash", "star_updraft", "sun_beam",
       "sun_flare_warn", "sun_flare", "glass_burn", "veil_part", "lion_roar", "lion_pounce", "glare_hum", "glare_burn", "moth_hum",
       "moth_pulse", "stag_call", "star_node_charge", "constellation_zap", "star_node_break"]
PILOT += SKY
# The Deep and the last few (step 496).
DEEP = ["hush_heart", "glim_chirr", "glim_flare", "deep_throw", "seed_wake", "cap_fuse", "cap_blast", "marrow_hum", "lamp_work",
        "seam_break", "crystal_groan", "crystal_crash", "roof_groan", "rock_crash", "lamp_burst", "post_fall", "iron_fly",
        "lode_clang", "lamp_roll", "lode_hum", "pipe_groan", "pipe_slam", "organ_draw", "organ_blow", "gate_lock", "gate_open",
        "flame_take", "flame_gutter", "flame_out", "lode_roar", "lode_run", "wick_inhale", "wick_crawl", "wick_gulp", "wick_snap",
        "wick_roar", "lode_skid", "lode_rake", "lode_slam", "lode_dig", "iron_burst"]
PILOT += DEEP
WAITING = ()


def owns(name):
    return name in PILOT and name not in WAITING


# How loud each is to the ear (heard_db), by its role: the blow leads, air and colour stay under it.
# Steps 50-52 matched raw RMS, which deep bass fills: with the game's volumes on top, spear, hammer and fist
# blows came out about level with their own swing.
HEARD = {"hit_twinblades": -11.5, "hit_spear": -11.0, "hit_longblade": -10.5, "hit_gauntlets": -10.5, "hit_warhammer": -9.0,
         "hit_handcannon": -11.0, "hit_rifle": -11.5, "hit_scattergun": -10.5,
         "fire_handcannon": -11.0, "fire_rifle": -10.5, "fire_scattergun": -9.5,
         "impact_flesh": -12.5, "impact_shell": -11.5, "impact_spirit": -12.5, "impact_earth": -12.0, "impact_heavy": -24.0,
         "block": -10.0, "parry": -7.5, "crit_ring": -12.0, "hurt": -9.5, "kill": -10.0,
         "hit_greatblade": -9.5, "hit_rapier": -12.0, "hit_lance": -10.0, "hit_mace": -10.0, "hit_flail": -10.0,
         "hit_talons": -12.0, "hit_breakers": -9.0, "hit_launcher": -10.5, "hit_lobber": -11.5, "hit_burner": -12.5,
         "fire_launcher": -11.0, "fire_lobber": -12.5, "fire_burner": -12.5, "blast_launcher": -8.5, "blast_lobber": -10.0,
         # Statuses answer 70 ms after the blow (Combatant.STATUS_LAG), in the space it leaves.
         "status_on": -10.0, "status_burn": -9.5, "status_bleed": -9.5, "status_poison": -9.5, "status_chill": -9.5,
         "status_spark": -9.0, "status_numb": -10.0, "status_weaken": -10.0, "status_exposed": -9.0, "jolt": -7.5,
         "guard_up": -11.0,
         "slam_heavy": -8.0, "slam_light": -10.0, "slam_water": -9.0, "beast_roar": -8.0, "jaw_snap": -9.0,
         "strike_metal": -11.0, "strike_wood": -11.5, "hit_blunt": -11.0, "hit_shot": -11.5, "hit_spell_fire": -10.5,
         "hit_spell_water": -10.5, "hit_spell_thunder": -10.0, "hit_spell_dark": -10.5, "hit_spell_ground": -10.0,
         "war_drum": -8.5, "war_beat": -9.0, "war_horn": -8.0, "banner_plant": -11.0, "banner_break": -8.5, "field_place": -11.5,
         "field_arm": -10.0, "flash_ignite": -9.5, "flash_blast": -8.0, "steam_hiss": -10.5, "blast": -8.0,
         "burrow_burst": -9.0, "rise_crack": -9.5, "hatch_crack": -10.5, "mimic_breath": -14.0, "vent_rattle": -10.5,
         "pot_gurgle": -13.0, "urn_smash": -10.5, "rust_burst": -8.0, "spore_pop": -9.0,
         "break_metal": -10.0, "break_flesh": -10.5, "break_stone": -10.5,
         "hit_slash": -10.5, "hit_pierce": -11.5, "hit_crush": -10.0, "hit_force": -10.5,
         "siege_frost": -11.0, "siege_spark": -10.5, "siege_ember": -10.0, "siege_thorn": -10.0, "siege_sentinel": -11.0,
         "choke_rot": -9.5, "choke_cables": -9.5, "fence_up": -10.0, "drop_fall": -9.5, "drop_land": -8.0,
         "core_rise": -9.0, "core_tell": -9.5, "core_open": -9.0, "core_blast": -9.0, "core_lash": -9.5, "core_beam": -9.0,
         "core_reboot": -9.5, "core_surge": -8.5, "core_cap": -9.0,
         # Step 489: the old quake was the quietest of the ten to the ear (-14.4, nearly all sub) and the needle the loudest (-5.4).
         "finish_quake": -8.0, "finish_afterburst": -8.5, "finish_scatter": -9.5, "finish_palm": -9.5, "finish_wave": -10.0,
         "finish_pierce": -10.5, "finish_spike": -10.5, "finish_cluster": -10.5, "finish_ricochet": -11.0, "finish_fire": -10.5,
         "spell_bolt": -11.5, "spell_flare": -9.5, "spell_mend": -13.0, "spell_guard": -11.0, "spell_quick": -12.0, "spell_snare": -10.5,
         "spell_purge": -12.0, "spell_frost": -11.0, "ember_lay": -13.0, "ember_burn": -13.0,
         # Step 569: each combo's opening sits under its own blow; the blows are as loud as Shatter's.
         "react_shatter": -12.5, "react_burst_shatter": -7.5, "react_conduct": -14.0, "react_burst_conduct": -7.5,
         "react_blight": -12.5, "react_burst_blight": -8.0, "react_sunder": -12.5, "react_burst_sunder": -7.5,
         "react_arc_bleed": -9.5, "react_burst_arc_bleed": -8.5, "react_overload": -11.5, "react_burst_overload": -7.5,
         "react_cauterize": -12.0, "react_burst_cauterize": -8.5, "react_septic": -11.0, "react_burst_septic": -8.5,
         "react_rupture": -13.0, "react_burst_rupture": -7.5,
         "react_immolate": -13.0, "react_burst_immolate": -7.5, "react_frostbite": -12.5, "react_burst_frostbite": -8.0,
         "react_exsanguinate": -12.5, "react_burst_exsanguinate": -9.0,
         "react_slag": -12.0, "react_burst_slag": -8.5, "react_black_ice": -13.0, "react_burst_black_ice": -8.5,
         "react_deep_freeze": -14.0, "react_burst_deep_freeze": -11.0,
         "react_brittle": -13.0, "react_burst_brittle": -7.5, "react_neurotoxin": -13.0, "react_burst_neurotoxin": -9.0,
         "react_short_out": -13.0, "react_burst_short_out": -8.5,
         "react_lightning_rod": -13.0, "react_burst_lightning_rod": -7.5, "react_wither": -14.0, "react_burst_wither": -10.5,
         "react_blister": -13.0, "react_burst_blister": -8.0,
         "conduct_zap": -11.5, "arc_bleed_leap": -10.5, "plate_off": -10.5, "steam_burst": -9.5,
         "valve_turn": -12.5, "plate_step": -13.0, "plate_solved": -10.5, "plate_reset": -11.5, "mirror_notch": -13.0, "lens_hum": -12.5,
         "peal_bell": -12.0, "peal_wrong": -11.0, "lamp_catch": -13.0, "slab_crack": -10.5, "bulwark_clank": -10.0, "vine_rot": -12.5,
         "hook_throw": -11.0, "hook_latch": -10.5,
         "toad_croak": -11.0, "toad_flop": -10.5, "toad_tongue": -10.5, "leech_chitter": -12.5, "leech_latch": -11.5, "leech_drain": -13.0,
         "leech_shake": -12.0, "egg_pulse": -15.0, "egg_smash": -11.5, "egg_hatch": -11.5, "bog_drum": -11.0, "spore_pod": -12.0,
         "spore_drop": -13.0, "mud_surge": -12.0, "mud_surface": -11.5, "stalk_creep": -13.0, "stalk_burst": -10.0, "root_burst": -10.0,
         "bulb_swell": -13.0, "bulb_burst": -10.5, "rot_burst": -10.5, "sac_pop": -11.0, "roots_creak": -12.5, "roots_snap": -10.5,
         "stump_creak": -13.0, "poison_spit": -11.5, "toxic_bubble": -13.0, "rot_tell": -12.0, "rot_lash": -10.5, "heart_open": -10.5,
         "heart_rise": -11.5,
         "volt_croak": -10.5, "volt_flop": -10.5, "splice_drain": -13.0, "conduit_hum": -13.0, "conduit_burst": -9.5, "cable_snap": -10.5,
         "overseer_order": -10.5, "overseer_focus": -9.5, "sentry_ping": -9.5, "sentry_lock": -10.5, "sentry_shot": -9.0, "ward_block":
         -10.5, "ward_shatter": -10.0, "mend_pulse": -13.0, "laser_charge": -11.5, "run_klaxon": -10.5, "purge_hum": -14.0, "power_down":
         -12.0, "prism_charge": -10.5, "prism_beam": -9.5, "rift_hum": -14.0, "rift_tick": -10.5, "rift_close": -11.0, "siege_offer": -11.5,
         "cache_grow": -11.5, "plinth_build": -11.5, "plinth_upgrade": -11.0, "plinth_sell": -12.0, "sand_pour": -13.0, "sand_heartbeat":
         -16.0, "sand_drag": -12.0, "sand_ripple": -13.0, "vault_rock_warn": -11.5, "vault_rock_fall": -9.5, "vault_rumble": -14.0,
         "vault_seal": -10.5,
         "aurora_chime": -12.0, "zenith_drum": -10.5, "zenith_chime": -11.5, "star_drain": -13.0, "star_flare": -11.0, "comet_whoosh": -11.5,
         "comet_impact": -9.5, "moon_hum": -13.0, "moon_burst": -10.5, "cloud_shadow": -13.0, "cloud_breach": -10.5, "shell_reflect": -10.5,
         "shell_tear": -10.0, "shell_regrow": -12.5, "bell_toll": -12.0, "bell_hit": -10.5, "bell_raise": -13.0, "bell_crack": -10.0,
         "bell_roll": -12.0, "moon_well": -13.0, "moon_chime": -10.5, "moon_gone": -11.5, "moon_tide": -12.0, "star_fall": -11.0,
         "star_crash": -9.5, "star_updraft": -13.0, "sun_beam": -10.0, "sun_flare_warn": -11.0, "sun_flare": -9.5, "glass_burn": -11.0,
         "veil_part": -12.5, "lion_roar": -10.0, "lion_pounce": -10.0, "glare_hum": -11.0, "glare_burn": -11.0, "moth_hum": -13.5,
         "moth_pulse": -10.5, "stag_call": -11.5, "star_node_charge": -10.5, "constellation_zap": -9.5, "star_node_break": -10.0,
         "hush_heart": -18.0, "glim_chirr": -14.0, "glim_flare": -11.5, "deep_throw": -12.0, "seed_wake": -12.0, "cap_fuse": -12.0,
         "cap_blast": -9.0, "marrow_hum": -14.0, "lamp_work": -12.0, "seam_break": -10.5, "crystal_groan": -12.0,
         "crystal_crash": -10.0, "roof_groan": -13.0, "rock_crash": -10.0, "lamp_burst": -10.0, "post_fall": -10.5, "iron_fly": -11.0,
         "lode_clang": -10.5, "lamp_roll": -12.0, "lode_hum": -14.0, "pipe_groan": -13.0, "pipe_slam": -10.5, "organ_draw": -13.0,
         "organ_blow": -11.0, "gate_lock": -12.0, "gate_open": -13.0, "flame_take": -13.0, "flame_gutter": -12.5, "flame_out": -12.5,
         "lode_roar": -10.0, "lode_run": -12.5, "wick_inhale": -12.0, "wick_crawl": -13.5, "wick_gulp": -11.5, "wick_snap": -10.0,
         "wick_roar": -11.0, "lode_skid": -11.5, "lode_rake": -10.0, "lode_slam": -9.0, "lode_dig": -12.0, "iron_burst": -10.0,
         "whoosh": -12.0, "whoosh_heavy": -12.0,
         "swing_greatblade": -13.0, "swing_breakers": -13.5, "swing_lance": -13.5, "swing_flail": -13.5, "swing_warhammer": -13.0}   # other swings: -14.5


def combat(F, rng, name, variant):
    """The layered sound. F is the sfx_forge module (its synthesis fills in weight, air and magic)."""
    pick = Picker(name, variant)
    j = F.jit(rng)
    add, n = F.add, int((2.6 if name == "react_burst_blight" else 2.4 if name in ("react_burst_shatter", "react_burst_conduct", "react_burst_overload", "react_burst_sunder", "react_burst_cauterize", "react_burst_septic", "react_burst_rupture", "react_burst_immolate", "react_burst_frostbite", "react_burst_exsanguinate", "react_burst_slag", "react_burst_black_ice", "react_burst_deep_freeze", "react_burst_brittle", "react_burst_neurotoxin", "react_burst_short_out", "react_burst_lightning_rod", "react_burst_wither", "react_burst_blister") else 5.6 if name == "lode_hum" else 4.8 if name == "gate_open" else 4.5 if name == "bell_toll" else 4.0 if name == "peal_bell" else 3.0 if name in ("heart_rise", "vault_seal", "power_down", "bell_raise", "moon_well", "organ_blow", "gate_lock", "lode_roar", "wick_roar") else 2.2 if name in PUZZLES + SWAMP + MACHINES + SKY + DEEP + SIGNALS + EMERGE + SIEGE else 1.6 if name in FINISH + SPELLS else 1.2) * SR)
    o = np.zeros(n)

    def lay(ev, gain, at=0.0, **k):
        k["pitch"] = k.get("pitch", 1.0) * rng.uniform(0.96, 1.04)
        add(o, take(pick(ev), n, **k), at, gain * rng.uniform(0.9, 1.1))

    kind, _, what = name.partition("_")
    punches = lambda **k: pool("punches/", **k)
    if name in SIGNALS:
        return signals(F, rng, name, o, j, add, lay)
    if name in SIEGE:
        return siege(F, rng, name, o, j, add, lay)
    if name in DEEP:
        return deep(F, rng, name, o, j, add, lay)
    if name in SKY:
        return sky(F, rng, name, o, j, add, lay)
    if name in MACHINES:
        return machine(F, rng, name, o, j, add, lay)
    if name in SWAMP:
        return swamp(F, rng, name, o, j, add, lay)
    if name in PUZZLES:
        return puzzle(F, rng, name, o, j, add, lay)
    if name in SPELLS:
        return spell(F, rng, name, o, j, add, lay)
    if name in FINISH:
        return finisher(F, rng, name, o, j, add, lay)
    if name in EMERGE:
        return emerge(F, rng, name, o, j, add, lay)
    if name in STRIKES:
        return strike(F, rng, name, o, j, add, lay)
    if name in STATUSES:
        return status(F, rng, name, o, j, add, lay)
    if name in ("whoosh", "whoosh_heavy"):
        kind, what = "swing", name
    if kind == "swing":
        # Real blades through air (their wind rumble cut away), a shaped rush under the heavy ones. `peak`
        # is just before the family's real contact (MoveSets.TIME x CONTACT), so the blow lands as the air passes.
        src, pitch, length, peak, air = {
            "longblade": (("Katana Swing", "Sabre Swing"), 1.15, 0.24, 0.12, (0.35, 500, 2600)),
            "twinblades": (("Dagger Swing", "Seax Swing"), 1.35, 0.14, 0.065, (0.25, 800, 4200)),
            "warhammer": (("Axe Swing",), 0.55, 0.55, 0.35, (0.9, 160, 800)),
            "spear": (("Spear Swing",), 1.1, 0.19, 0.13, (0.3, 600, 3000)),
            "gauntlets": (("Dagger Swing", "Axe Swing"), 0.8, 0.15, 0.075, (0.7, 300, 1500)),
            "greatblade": (("Sabre Swing", "Axe Swing"), 0.62, 0.45, 0.25, (0.8, 200, 1100)),
            "rapier": (("Dagger Swing", "Spear Swing"), 1.7, 0.14, 0.07, (0.45, 1100, 5200)),
            "lance": (("Spear Swing",), 0.62, 0.3, 0.21, (0.8, 260, 1600)),
            "mace": (("Axe Swing",), 0.78, 0.34, 0.2, (0.7, 220, 1100)),
            "flail": (("Axe Swing", "Spear Swing"), 0.72, 0.42, 0.25, (0.6, 260, 1300)),
            "talons": (("Dagger Swing", "Seax Swing"), 1.6, 0.12, 0.055, (0.5, 1200, 5000)),
            "breakers": (("Axe Swing",), 0.6, 0.42, 0.27, (1.0, 170, 850)),
            "whoosh": (("Axe Swing", "Sabre Swing"), 0.95, 0.28, 0.15, (0.6, 380, 1900)),
            "whoosh_heavy": (("Axe Swing", "Sabre Swing"), 0.62, 0.45, 0.26, (0.8, 200, 1000)),
        }[what]
        m = int(length * SR)
        at = 1 - peak / length   # bell() peaks at 1 - its argument; approved sounds rely on that, so mirror here
        add(o, swing_take(pick, src, pitch * rng.uniform(0.94, 1.06), length, peak))
        add(o, F._swing(rng, length, air[1], j(air[2]), 1.0, at, 2.4, 0.12)[:m], 0.0, air[0])
        if what == "longblade":      # a breath of steel as it passes
            add(o, F.ring(rng, m, j(2350, 0.02), 0.09) * F.bell(m, at, 5), 0.0, 0.16)
        elif what == "flail":        # the chain comes round with it
            lay(pool("keys_0", dur=(0.15, 0.5)), 0.22, 0.03, pitch=0.7, hp=1500, length=0.3)
        elif what == "breakers":     # stone knuckles grinding
            add(o, F.particles(rng, n, 0.05, 0.25, 22, 400, 1800, 0.001, 0.004), 0.0, 0.16)
        if what in ("warhammer", "greatblade", "breakers", "whoosh_heavy"):
            add(o, F.norm(F.lp(F.pink(rng, m), 260, 2)) * F.bell(m, at, 2.4), 0.0, 0.4)
        return o
    if name == "hit_longblade":
        # A cut that lands: the edge's bright bite, a wet split under it, the thump of a body, and
        # a short breath of the blade itself.
        lay(blade((3000, 9000)), 0.7, pitch=0.86, hp=1400, tau=0.05)
        lay(pool("Sabre Draw Fast", "Sabre Sheath Fast", dur=(0.1, 0.5), top=16), 0.55, pitch=1.1, hp=1800, tau=0.05, length=0.16)
        lay(punches(cen=(900, 2100)), 0.8, pitch=1.05, hp=150, tau=0.08)
        lay(pool("splatter/", "wood_cracking", top=16), 0.4, 0.006, pitch=0.9, hp=700, tau=0.05)
        add(o, F.thump(n, j(240), j(120), 0.05, 0.01, 1.8), 0.0, 0.3)
        # The blade sings on: tuned, so a combo's climb is heard as a rising line (lost in the pilot).
        add(o, F.ring(rng, n, 2349.3 * rng.uniform(0.995, 1.005), 0.26), 0.003, 0.34)
        lay(blade((3500, 9000)), 0.2, 0.004, pitch=0.8, hp=2000, length=0.4, tau=0.16)
    elif name == "hit_twinblades":
        for at, g in ((0.0, 1.0), (j(0.058, 0.15), 0.5)):
            lay(pool("Dagger Katana", "Dagger Norse", "Dagger Spear Blade on Blade", top=14), 0.5 * g, at, pitch=1.05, hp=2200, tau=0.025)
            lay(pool("Dagger Sheath Fast", "splatter/", dur=(0.05, 0.4), top=16), 0.5 * g, at, pitch=1.15, hp=1200, tau=0.03, length=0.1)
            lay(punches(cen=(900, 2100)), 0.75 * g, at, pitch=1.4, hp=180, tau=0.04)
    elif name == "hit_warhammer":
        # A ton of iron: a blunt smack, something breaking, the head's dull clank, the ground taking it.
        lay(punches(lo=(0.45, 0.8), cen=(500, 2100)), 1.0, pitch=0.7, hp=95, tau=0.17)
        lay(pool("wood_slam", "metal_slam", "wood_hammer"), 1.0, pitch=0.72, hp=130, tau=0.13)
        lay(pool("Mace Axe", "Mace Seax", top=12), 0.32, pitch=0.42, hp=250, lp=5000, tau=0.09)
        lay(pool("wood_breaking", "wood_cracking", "splatter/", top=14), 0.55, 0.008, pitch=0.62, hp=400, tau=0.09)
        lay(pool("wood_falling", "misc_07"), 0.22, j(0.13), pitch=0.6, hp=200, lp=4000, length=0.35)
        add(o, F.thump(n, j(150), j(58), 0.12, 0.018, 2.4), 0.0, 0.34)
    elif name == "hit_greatblade":
        # A cleave: a broad bright bite, a deep body, bone going, the long slab of steel groaning on.
        lay(blade((2500, 9000)), 0.65, pitch=0.6, hp=900, tau=0.09)
        lay(punches(cen=(500, 1800)), 1.0, pitch=0.8, hp=100, tau=0.14)
        lay(pool("wood_breaking", "wood_cracking", "splatter/", top=14), 0.6, 0.006, pitch=0.75, hp=500, tau=0.08)
        lay(pool("Sabre Draw Fast", dur=(0.15, 0.5), top=16), 0.4, 0.01, pitch=0.75, hp=1000, length=0.3, tau=0.1)
        add(o, F.modal(rng, n, j(587, 0.02), [1.0, 2.0, 3.4], [0.35, 0.22, 0.12], [1, .5, .3], beat=0.004), 0.003, 0.14)
        add(o, F.thump(n, j(160), j(62), 0.11, 0.015, 2.4), 0.0, 0.32)
    elif name == "hit_rapier":
        # A needle: a tick, a thin bright ring, almost no body.
        lay(pool("Dagger Norse", "Dagger Katana", cen=(5000, 12000), top=14), 0.8, pitch=1.25, hp=2600, tau=0.05)
        lay(pool("wet_squish/", dur=(0.05, 1), top=14), 0.35, 0.004, pitch=1.4, hp=900, length=0.08, tau=0.025)
        lay(punches(cen=(900, 2100)), 0.4, pitch=1.6, hp=280, tau=0.03)
        add(o, F.ring(rng, n, j(4186, 0.02), 0.1), 0.001, 0.22)
    elif name == "hit_lance":
        # A charge landing: timber splintering round a deep drive.
        lay(pool("wood_slam", "wood_hammer", "wood_close"), 0.9, pitch=0.85, hp=130, tau=0.12)
        lay(punches(lo=(0.4, 0.8), cen=(500, 2100)), 0.8, pitch=0.85, hp=100, tau=0.12)
        lay(pool("wood_cracking", "wood_breaking", top=14), 0.85, 0.005, pitch=0.9, hp=700, tau=0.12)
        lay(pool("wood_cracking", "wood_falling", top=14), 0.3, j(0.07), pitch=1.1, hp=900, length=0.2)
        add(o, F.thump(n, j(170), j(66), 0.09, 0.015, 2.4), 0.0, 0.3)
    elif name == "hit_mace":
        # Studs: a hard iron clank driven into a body, short and square.
        lay(pool("Mace Axe", "Mace Seax", "Mace Spear Blade", top=12), 0.75, pitch=0.62, hp=350, tau=0.075)
        lay(punches(lo=(0.4, 0.8), cen=(500, 2100)), 0.95, pitch=0.9, hp=110, tau=0.1)
        lay(pool("shield_blocks/"), 0.45, pitch=0.8, hp=250, tau=0.06)
        lay(pool("wood_cracking", top=14), 0.35, 0.005, pitch=0.8, hp=700, tau=0.05)
        add(o, F.thump(n, j(180), j(75), 0.07, 0.012, 2.2), 0.0, 0.28)
    elif name == "hit_flail":
        # The head lands, then the chain arrives after it.
        lay(pool("Mace Axe", "Mace Spear Haft", top=12), 0.45, pitch=0.6, hp=300, tau=0.06)
        lay(punches(lo=(0.4, 0.85), cen=(400, 2100)), 1.0, pitch=0.8, hp=100, tau=0.13)
        lay(pool("keys_0", "metal_falling_01", dur=(0.1, 0.5)), 0.42, 0.02, pitch=0.75, hp=1300, length=0.2, tau=0.09)
        lay(pool("keys_0", dur=(0.1, 0.5)), 0.32, j(0.12), pitch=0.65, hp=1300, length=0.25, tau=0.1)
        add(o, F.thump(n, j(155), j(60), 0.1, 0.015, 2.4), 0.0, 0.3)
    elif name == "hit_talons":
        # Three claws: a quick rip, not one blow.
        for i in range(3):
            lay(pool("splatter/", "Dagger Sheath Fast", dur=(0.05, 0.4), top=14), 0.75 - 0.12 * i, i * j(0.017, 0.2), pitch=1.3 + 0.12 * i, hp=1300, tau=0.02, length=0.07)
        lay(punches(cen=(900, 2100)), 0.55, pitch=1.5, hp=200, tau=0.035)
        lay(pool("wet_squish/", dur=(0.05, 1), top=14), 0.35, 0.02, pitch=1.2, hp=600, length=0.1, tau=0.04)
    elif name == "hit_breakers":
        # Siege fists: rock on rock, then rubble.
        lay(pool("wood_slam", "wood_hammer", "metal_slam"), 0.8, pitch=0.6, hp=95, lp=5000, tau=0.13)
        lay(punches(lo=(0.45, 0.85), cen=(400, 2100)), 1.0, pitch=0.75, hp=95, tau=0.15)
        lay(pool("ice_shatter/", "wood_breaking"), 0.6, 0.004, pitch=0.4, hp=350, lp=5000, tau=0.09)
        add(o, F.particles(rng, n, 0.05, 0.35, 34, 400, 2400, 0.001, 0.005, front=1.6), 0.0, 0.36)
        add(o, F.thump(n, j(140), j(55), 0.12, 0.018, 2.4), 0.0, 0.34)
    elif name == "hit_spear":
        # The point drives in, "thuk", and the shaft shivers.
        lay(pool("Spear Spear Blade on Haft", "Seax Spear Blade on Haft", "Dagger Spear Blade on Haft", top=12), 1.0, pitch=0.72, hp=180, tau=0.07)
        lay(punches(cen=(500, 1500)), 0.55, pitch=1.2, hp=150, tau=0.05)
        lay(pool("wet_squish/", dur=(0.05, 1), top=14), 0.45, 0.01, hp=500, length=0.14, tau=0.06)
        lay(pool("Spear Spear Haft on Haft", top=12), 0.25, 0.012, pitch=0.8, hp=200, lp=3500, tau=0.1)
    elif name == "hit_gauntlets":
        # Knuckles: the real punch leads and nothing gets in its way; a plate knocks on it.
        lay(punches(cen=(700, 2100)), 1.0, hp=110, tau=0.12)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.55, pitch=1.35, hp=350, tau=0.05)
        lay(pool("shield_blocks/"), 0.32, pitch=0.9, hp=600, tau=0.035)
        add(o, F.thump(n, j(230), j(105), 0.045, 0.01, 1.9), 0.0, 0.35)
    elif name in ("hit_handcannon", "hit_rifle", "hit_scattergun"):
        # A round striking a body: a slap and a puff of what it hit, no second gunshot.
        if name == "hit_scattergun":
            for i in range(5):
                lay(punches(cen=(900, 2100)), rng.uniform(0.4, 0.9), 0.0 if i == 0 else rng.uniform(0.012, 0.085), pitch=j(1.0, 0.3), hp=130, tau=0.04)
            lay(pool("splatter/", top=16), 0.5, 0.01, hp=900, tau=0.06)
        else:
            rifle = name == "hit_rifle"
            lay(punches(cen=(900, 2100)), 1.0, pitch=1.45 if rifle else 0.85, hp=190 if rifle else 120, lp=None if rifle else 5000, tau=0.035 if rifle else 0.09)
            if rifle:   # the round's own crack going by
                lay(pool("Crossbow Shoot", top=12), 0.5, hp=2500, tau=0.02)
            lay(pool("splatter/", "wood_cracking", top=14), 0.55, pitch=1.1 if rifle else 0.8, hp=1000, tau=0.03)
            lay(pool("wet_towel/", dur=(0.2, 1)), 0.4, 0.006, pitch=1.2, hp=400, tau=0.05)
    elif name == "hit_launcher":     # shrapnel arriving; the blast is its own sound
        lay(punches(cen=(500, 1800)), 0.9, pitch=0.95, hp=130, tau=0.08)
        for i in range(3):
            lay(pool("metal_hit", "Dagger Axe Blade on Haft", top=14), 0.35, rng.uniform(0, 0.06), pitch=j(1.0, 0.2), hp=900, tau=0.035)
    elif name == "hit_lobber":       # the brew splashing on a body
        lay(pool("wet_towel/", dur=(0.2, 1)), 1.0, hp=200, tau=0.1)
        lay(pool("wet_squish/", dur=(0.05, 1), top=14), 0.6, 0.01, hp=500, length=0.25, tau=0.1)
        add(o, F.noise_burst(rng, n, 4000, 15000, 0.16, 0.02), 0.02, 0.16)
    elif name == "hit_burner":       # fire catching on it
        lay(pool("flare/"), 0.8, pitch=1.2, hp=300, length=0.3, tau=0.08)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.4, pitch=1.1, hp=250, lp=3500, tau=0.06)
        add(o, F.particles(rng, n, 0.01, 0.35, 34, 1500, 7000, 0.0003, 0.0012, front=1.5), 0.0, 0.3)
    elif name == "fire_launcher":    # a tube's cough, a mortar lift, the round hissing off
        lay(pool("cannon_02", "bang_10", "bang_08", "bang_07"), 1.0, pitch=0.85, hp=85, length=0.5, tau=0.12)
        add(o, F.hollow(rng, n, j(190), 5.0, 0.07), 0.0, 0.4)
        lay(pool("flare/"), 0.3, 0.03, pitch=1.5, hp=1500, length=0.55, tau=0.25)
    elif name == "fire_lobber":      # cork, flask, a wobble of air
        add(o, F.hollow(rng, n, j(330), 7.0, 0.045), 0.0, 0.9)
        lay(pool("wood_hit_05", "wood_hit_07", "wood_hit_08", "wood_hammer_02"), 0.8, pitch=1.15, hp=150, tau=0.06)
        lay(pool("Heavy Arrow Pass", "Bolt Passby", dur=(0.15, 1), top=12), 0.25, 0.05, pitch=0.7, hp=500, length=0.35, tau=0.18)
    elif name == "fire_burner":      # gas catching, a gout, a flicker
        lay(pool("flare/"), 0.9, pitch=j(0.75, 0.12), hp=180, length=0.4, tau=0.1)
        m = int(0.6 * SR)
        fc = 250 + 2600 * (1 - np.exp(-F.tt(m) / 0.03))
        body = F.svf(F.pink(rng, m), fc, 0.8, "low") * F.env(m, 0.02, 0.1) * (1 + 0.5 * F.lp(F.white(rng, m), 25, 1) / 2)
        add(o, F.norm(F.hp(body, 110, 2)), 0.0, 0.7)
        add(o, F.particles(rng, n, 0.05, 0.4, 26, 1500, 7000, 0.0003, 0.001, front=1.8), 0.0, 0.2)
    elif kind == "blast":
        # The explosion: a real charge going off, its roll, then what it threw coming down.
        big = what == "launcher"
        lay(pool("cannon_01", "cannon_04", "bang_01", "bang_04", "bang_09"), 1.0, pitch=0.72 if big else 1.05, hp=65 if big else 110, length=0.9, tau=0.24 if big else 0.13)
        lay(pool("N_26P", "K_17P", "B_16P", top=7), 0.6, pitch=0.6 if big else 0.95, hp=140, length=0.9, tau=0.28 if big else 0.12)
        if big:
            lay(pool("wood_falling", "wood_breaking", "metal_falling_01", top=16), 0.25, j(0.2), pitch=0.8, hp=400, length=0.4)
            add(o, F.particles(rng, n, 0.12, 0.8, 46, 500, 3500, 0.001, 0.004, front=1.7), 0.0, 0.25)
            add(o, F.thump(n, j(110), j(42), 0.25, 0.03, 2.6), 0.0, 0.35)
        else:                        # a flask bursting: glass, then the brew
            lay(pool("ice_shatter/"), 0.6, pitch=0.95, hp=1500, length=0.4, tau=0.15)
            lay(pool("wet_towel/", dur=(0.2, 1)), 0.6, 0.015, hp=250, tau=0.12)
            add(o, F.noise_burst(rng, n, 4000, 15000, 0.25, 0.04), 0.04, 0.1)
        o *= np.clip(np.linspace(3.0, 0, n), 0, 1)
        o = peak_mid(o, 420, 4.0)
    elif kind == "fire":
        # A real shot, close, with a tail from the same gun further off; then its action.
        near, far, pitch, tau, sub = {
            "handcannon": (("A_42P", "V_27P"), ("A_34P", "V_22P"), 0.92, 0.09, 0.2),
            "rifle": (("M_21P", "D_32P"), ("M_26P", "B_16P", "D_24P"), 1.04, 0.08, 0.14),
            "scattergun": (("N_30P", "O_21P", "K_22P"), ("N_26P", "K_17P"), 0.78, 0.17, 0.3)}[what]
        lay(pool(*near, top=7), 1.0, pitch=pitch, hp={'handcannon': 110, 'rifle': 150, 'scattergun': 80}[what], length=0.5, tau=tau)
        lay(pool(*far, top=7), 0.4, 0.004, pitch=pitch, hp=140, length=0.8, tau=0.24)
        add(o, F.thump(n, j(170), j(58), 0.08, 0.014, 2.6), 0.0, sub)
        o = glue(peak_mid(o, 420 if what == 'scattergun' else 750, 5.0), 2.2)
        act = pool("Crossbow Place Bolt", "Crossbow Set Nut", "lock_open", "metal_close", top=16)
        if what != "handcannon":
            t = j(0.34 if what == "rifle" else 0.4)
            lay(act, 0.2, t, hp=400, length=0.12)
            lay(act, 0.26, t + j(0.11), pitch=1.1, hp=400, length=0.12)
        return o
    elif name == "impact_flesh":
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.9, hp=220, lp=4200, tau=0.08, pitch=1.1)
        lay(pool("wet_squish/", dur=(0.05, 1), top=14), 0.7, 0.012, hp=350, lp=5000, length=0.2, tau=0.09)
    elif name == "impact_shell":
        # Hard plate: a hollow knock with a dull metal edge, a chip skittering off.
        lay(pool("shield_blocks/"), 0.9, hp=350, tau=0.09)
        lay(pool("Mace Spear Haft", "Axe Spear Haft on Haft", top=12), 0.6, pitch=0.85, hp=400, tau=0.06)
        lay(pool("Mace Sabre", "Mace Katana", top=10), 0.35, pitch=0.7, hp=1200, tau=0.1)
        lay(pool("wood_falling", "misc_12", "misc_11"), 0.2, j(0.09), pitch=1.3, hp=1500, length=0.2)
    elif name == "impact_spirit":
        # Nothing solid: the blow passes through glassy cold, a breath sucked after it.
        lay(pool("ice_shatter/"), 0.6, pitch=0.6, hp=900, tau=0.1)
        for f in (1318.5, 1760.0, 2637.0):
            add(o, F.glass(rng, n, f * rng.uniform(0.99, 1.01), 0.13, 1.0, 0.004), rng.uniform(0, 0.03), 0.22)
        add(o, F.sweep_band(rng, n, 2600, 600, 2.0, F.env(n, 0.05, 0.09), src=F.pink(rng, n)), 0.01, 0.5)
    elif name == "impact_earth":
        lay(pool("wood_hammer", "wood_hit_05", "wood_hit_07", "wood_close"), 0.9, pitch=0.75, hp=180, lp=3500, tau=0.07)
        lay(pool("wood_cracking", "wood_breaking", top=14), 0.5, 0.004, pitch=0.7, hp=600, tau=0.06)
        add(o, F.particles(rng, n, 0.03, 0.22, 26, 700, 3800, 0.0008, 0.004, front=1.4), 0.0, 0.4)
    elif name == "impact_heavy":
        lay(punches(lo=(0.85, 1)), 0.8, pitch=0.7, hp=38, lp=230, tau=0.2)
        lay(pool("cannon_01", "cannon_04", "bang_01"), 0.45, pitch=0.6, hp=38, lp=260, length=0.5, tau=0.16)
        add(o, F.thump(n, j(115), j(44), 0.17, 0.02, 2.2), 0.0, 0.9)
        return F.lp(o, 420, 2)
    elif name == "block":
        # The shield takes it: a real blow on a shield, wood and leather behind it, your arm giving.
        lay(pool("shield_blocks/"), 0.85, pitch=0.85, hp=160, tau=0.13)
        lay(pool("Haft on Hilt", "Spear Sabre Haft on Blade", top=12), 0.5, pitch=0.75, hp=300, tau=0.1)
        lay(pool("wood_slam", "wood_hammer"), 0.7, pitch=0.9, hp=90, tau=0.09)
        add(o, F.thump(n, j(200), j(100), 0.06, 0.012, 1.8), 0.0, 0.25)
    elif name == "parry":
        # The best sound in the game: real steel meeting steel, ringing on in the music's key.
        lay(pool("Sabre Norse Sword Blade", "Norse Sword Katana", "Spear Norse Sword Blade", dur=(0.22, 1), top=9), 1.0, hp=700, length=0.55, tau=0.24)
        lay(pool("shield_blocks/"), 0.4, hp=250, tau=0.05)
        for f, g in ((1174.66, 0.26), (1760.0, 0.24), (2349.3, 0.14)):
            add(o, F.glass(rng, n, f, 0.3, 0.8, 0.002), 0.004, g)
        add(o, F.sweep_band(rng, n, 5000, 900, 1.0, F.env(n, 0.004, 0.09), src=F.pink(rng, n)), 0.0, 0.18)
        return o
    elif name == "crit_ring":
        lay(blade((4500, 9000)), 0.7, pitch=1.15, hp=2600, length=0.4, tau=0.12)
        for i, f in enumerate((2349.3, 3520.0)):
            add(o, F.glass(rng, n, f, 0.16, 0.7, 0.001), 0.012 * i, 0.3)
        return np.concatenate([np.zeros(int(0.02 * SR)), F.hp(o, 1900, 2)])   # a breath after the blow
    elif name == "hurt":
        # You: a blow heard from inside, dull and close, cloth and breath, your creature's own "hff".
        lay(punches(lo=(0.6, 1)), 0.95, pitch=0.9, hp=60, lp=5000, tau=0.13)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.6, hp=250, tau=0.08)
        add(o, F.grunt(rng, n, j(330, 0.08), j(0.13, 0.12)), 0.035, 0.42)
    elif name == "kill":
        # Falls after the blow: the last breath of it, the body dropping, shards let go.
        t0 = 0.07
        lay(pool("splatter/", "wood_breaking", top=12), 0.6, t0, pitch=0.8, hp=500, length=0.2, tau=0.1)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.95, t0 + j(0.03), pitch=0.8, hp=90, tau=0.2)
        add(o, F.thump(n, j(150), j(65), 0.1, 0.02, 2.0), t0 + 0.02, 0.22)
        add(o, F.sweep_band(rng, n, 700, 3200, 1.1, F.env(n, 0.09, 0.16), src=F.pink(rng, n)), t0 + 0.03, 0.3)
        for k in range(int(rng.integers(4, 7))):
            f = (1174.66, 1760.0, 2349.3, 2637.0, 3520.0)[int(rng.integers(5))]
            add(o, F.glass(rng, int(0.5 * SR), f, rng.uniform(0.08, 0.18), 0.6), t0 + 0.06 + 0.05 * k * rng.uniform(0.7, 1.3), rng.uniform(0.08, 0.17))
        return o
    else:
        raise KeyError(name)
    o = glue(snap(o), 1.7)
    if kind == "impact" and name != "impact_heavy":   # what was struck answers just after the snap
        o = np.concatenate([np.zeros(int(0.006 * SR)), o])
    return o


def _war_skin(F, rng, o, j, add, lay, at, f, g):
    """One stroke on a big war drum: the hand and stick, then the skin's own (inharmonic) modes over a hollow body."""
    n = len(o)
    punches = pool("punches/", lo=(0.3, 0.9), cen=(400, 2100))
    lay(punches, 0.6 * g, at, pitch=0.78, hp=110, tau=0.06)
    lay(pool("wood_hammer", "wood_hit_08", "wood_misc_07"), 0.4 * g, at, pitch=0.7, hp=180, tau=0.045)
    # A struck membrane's modes (Bessel zeros): what makes it a drum and not a thud. The low ones die slowest.
    skin = F.modal(rng, n, f, (1.0, 1.594, 2.136, 2.296, 2.653, 2.918, 3.6), (0.26, 0.2, 0.15, 0.13, 0.1, 0.08, 0.05), (0.4, 1.0, 0.9, 0.65, 0.6, 0.45, 0.3))
    add(o, F.norm(skin), at, 0.95 * g)
    add(o, F.thump(n, f * 1.5, f * 0.96, 0.13, 0.02, 2.2), at, 0.28 * g)


def _brass(F, rng, points, length, blow):
    """A big animal horn: harder breath (0..1 over time) doesn't only make it louder, it makes it brighter."""
    m = int(length * SR)
    t = F.tt(m)
    f = np.exp(np.interp(t, [a for a, _ in points], [np.log(b) for _, b in points]))
    lip = F.norm(F.lp(F.white(rng, m), 14, 1))
    ph = 2 * np.pi * np.cumsum(f * (1 + 0.004 * lip + 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.5) / 0.3, 0, 1))) / SR
    p = np.interp(t, [a for a, _ in blow], [b for _, b in blow])
    tone = sum(p ** (1 + 0.32 * k) * np.sin((k + 1) * ph + k) / (k + 1) ** 0.55 for k in range(16))
    tone = 0.55 * tone + 0.6 * F.norm(F.svf(tone, 520, 1.4)) * p + 0.35 * F.norm(F.svf(tone, 1150, 1.8)) * p ** 1.5   # the bell's own colour
    rasp = 1 + 0.12 * p * np.sign(np.sin(ph * 0.5)) * F.norm(F.lp(F.white(rng, m), 60, 1))
    breath = F.norm(F.svf(F.pink(rng, m), 1500, 0.8)) * p * 0.09
    return F.norm(tone * rasp) + breath


def signals(F, rng, name, o, j, add, lay):
    """Orders, banners, fields and the shared explosion."""
    n = len(o)
    punches = lambda **k: pool("punches/", **k)
    length = {"war_drum": 1.0, "war_beat": 0.65, "war_horn": 1.6, "banner_plant": 0.7, "banner_break": 1.0, "field_place": 0.7,
              "field_arm": 0.8, "flash_ignite": 0.85, "flash_blast": 2.0, "steam_hiss": 1.4, "steam_burst": 2.0, "blast": 1.4}[name]
    drive = 1.7
    if name == "war_drum":
        # An order: a hard stroke and its answer, a fifth of a second on, seed rattles shaken by it.
        second = j(0.2, 0.04)
        _war_skin(F, rng, o, j, add, lay, 0.0, j(92, 0.03), 1.0)
        _war_skin(F, rng, o, j, add, lay, second, j(110, 0.03), 0.8)
        add(o, F.particles(rng, n, second + 0.02, 0.3, 34, 2200, 6000, 0.001, 0.004, front=1.8), 0.0, 0.22)
    elif name == "war_beat":
        # One beat of a Volley's count: a single stroke with the stick on the rim, so it can be counted.
        _war_skin(F, rng, o, j, add, lay, 0.0, j(112, 0.02), 1.0)
        lay(pool("wood_hit_0", "Spear Spear Haft on Haft", top=12), 0.55, pitch=1.05, hp=500, tau=0.04)
    elif name == "war_horn":
        # The rally: two horns not quite together, a scoop up into the note, a leap of a fourth, held and pushed harder.
        a = j(110.0, 0.015)
        for detune, late, g in ((1.0, 0.0, 1.0), (1.008, j(0.035), 0.6)):
            f = a * detune
            add(o, _brass(F, rng, [(0, f * 0.86), (0.09, f), (0.34, f), (0.43, f * 4 / 3), (1.15, f * 4 / 3), (1.45, f * 1.26)], 1.45,
                          [(0, 0), (0.07, 0.55), (0.3, 0.6), (0.42, 0.75), (0.95, 1.0), (1.15, 0.8), (1.45, 0)]), late, g)
        o = F.room(rng, o, 0.3, 0.22)[:n]
        drive = 1.5
    elif name == "banner_plant":
        # A pole rammed home: wood into earth, the shaft shivering, dirt, two snaps of cloth.
        lay(pool("wood_slam", "wood_hammer", "wood_close"), 1.0, pitch=0.8, hp=100, tau=0.1)
        lay(punches(lo=(0.4, 0.9), cen=(300, 2100)), 0.7, pitch=0.75, hp=90, tau=0.09)
        lay(pool("Spear Spear Haft on Haft", "wood_hit_0", top=12), 0.4, 0.015, pitch=0.7, hp=250, tau=0.1)
        add(o, F.particles(rng, n, 0.01, 0.2, 26, 500, 2600, 0.001, 0.004, front=1.7), 0.0, 0.35)
        for i, at in enumerate((j(0.17), j(0.33))):
            m = int(0.13 * SR)
            add(o, F.norm(F.svf(F.pink(rng, m), np.linspace(1700, 600, m), 1.0) * F.bell(m, 0.7, 2.5)), at, 0.42 - 0.12 * i)
            lay(pool("wet_towel/", dur=(0.2, 1)), 0.16, at + 0.05, pitch=1.6, hp=700, tau=0.03)
    elif name == "banner_break":
        # Yours to enjoy: the pole splits, cloth rips, splinters, then it goes over and hits the ground.
        lay(pool("wood_breaking"), 1.0, pitch=0.8, hp=130, tau=0.2)
        lay(pool("wood_cracking", "wood_hit_0", top=16), 0.9, pitch=0.7, hp=200, tau=0.08)
        lay(punches(cen=(500, 2100)), 0.5, pitch=0.85, hp=100, tau=0.07)
        m = int(0.24 * SR)
        rip = F.svf(F.white(rng, m), np.linspace(1400, 4200, m), 1.2) * (F.lp(F.white(rng, m), 160, 1) > 0) * F.env(m, 0.02, 0.12)
        add(o, F.norm(F.lp(rip, 7000)), 0.05, 0.32)
        for i in range(3):
            lay(pool("wood_cracking", "wood_falling", top=20), 0.3, 0.1 + i * j(0.07), pitch=1.2, hp=700, length=0.15, tau=0.05)
        down = j(0.42, 0.05)
        lay(pool("wood_falling", "wood_slam", top=18), 0.7, down, pitch=0.75, hp=110, tau=0.12)
        lay(punches(lo=(0.4, 0.9)), 0.4, down, pitch=0.7, hp=90, tau=0.08)
    elif name == "field_place":
        # Something set on the ground that starts to spread: a soft pat, then a breath creeping outward.
        lay(punches(lo=(0.4, 0.95), cen=(200, 1200)), 0.9, pitch=0.8, hp=90, lp=1800, tau=0.08)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.35, pitch=0.8, hp=200, lp=2500, tau=0.07)
        m = int(0.6 * SR)
        sh = np.clip(F.tt(m) / 0.12, 0, 1) * np.exp(-np.maximum(F.tt(m) - 0.12, 0) / 0.16)
        add(o, F.norm(F.svf(F.pink(rng, m), np.linspace(420, 1500, m), 1.3) * sh * F.sputter(rng, m, 18, 0.4)), 0.03, 0.75)
        add(o, F.particles(rng, n, 0.08, 0.4, 20, 900, 3200, 0.001, 0.005, front=1.2), 0.0, 0.16)
    elif name == "field_arm":
        # It is live now, get out: a pull inward, a hard shut, and a sour hum that throbs.
        t0 = 0.13
        m = int(t0 * SR)
        add(o, F.norm(F.svf(F.pink(rng, m), np.linspace(500, 2600, m), 1.6)) * np.linspace(0, 1, m) ** 2, 0.0, 0.6)
        lay(pool("metal_slam", "wood_close", "shield_blocks/"), 0.8, t0, pitch=0.6, hp=110, tau=0.09)
        lay(punches(cen=(400, 1700)), 0.6, t0, pitch=0.8, hp=100, tau=0.07)
        h = int(0.62 * SR)
        throb = (0.62 + 0.38 * np.cos(2 * np.pi * 8.5 * F.tt(h))) * F.env(h, 0.01, 0.2)
        for f, g in ((j(146.8, 0.01), 0.6), (j(155.6, 0.01), 0.5), (j(311.1, 0.01), 0.35), (j(440.0, 0.01), 0.16)):   # D against E flat
            add(o, F.tone(h, [(0, f), (0.6, f * 0.97)], (1, 0.5, 0.3, 0.18)) * throb, t0, g * 0.7)
    elif name == "flash_ignite":
        # The poison catches: a flare strikes, and for the 0.8 s you have, fire runs across it, louder and faster.
        lay(pool("flare/"), 0.9, pitch=j(0.8, 0.08), hp=220, length=0.8, tau=0.3)
        lay(punches(lo=(0.4, 0.95)), 0.5, pitch=0.8, hp=90, tau=0.07)
        m = int(0.8 * SR)
        u = np.linspace(0, 1, m)
        add(o, F.norm(F.svf(F.pink(rng, m), 260 + 2400 * u ** 1.6, 1.0) * (0.15 + 0.85 * u ** 1.4) * F.sputter(rng, m, 22, 0.45)), 0.0, 0.95)
        for i in range(16):          # crackles crowd together towards the burst
            at = 0.78 * np.sqrt((i + rng.uniform(0.2, 0.8)) / 16)
            lay(pool("fw_02", "fw_loop", cen=(1000, 9000), dur=(0.02, 0.4)), rng.uniform(0.25, 0.5) * (0.4 + at), at, pitch=j(0.9, 0.25), hp=800, tau=0.012, length=0.05)
    elif name == "flash_blast":
        # Step 569: the whole circle going up. No crack of a charge: a wide "fwoomp", a wall of flame roaring outward and
        # fluttering as it goes, then embers hissing where it was.
        lay(punches(lo=(0.4, 0.95)), 0.6, pitch=0.55, hp=70, tau=0.16)
        lay(pool("cannon_01", "cannon_04", "bang_09"), 0.45, 0.01, pitch=0.6, hp=70, lp=1600, length=0.8, tau=0.2)
        m = int(1.6 * SR)
        t = F.tt(m)
        flutter = 1 + 0.45 * F.norm(F.lp(F.white(rng, m), 22, 2))
        add(o, F.norm(F.svf(F.pink(rng, m), 320 + 2900 * np.clip(t / 0.09, 0, 1) * np.exp(-np.maximum(t - 0.09, 0) / 0.33), 0.75, "low")
            * np.clip(t / 0.045, 0, 1) * np.exp(-np.maximum(t - 0.2, 0) / 0.34) * flutter), 0.0, 1.0)
        add(o, F.norm(F.svf(F.pink(rng, m), 1900, 1.2) * np.clip(t / 0.08, 0, 1) * np.exp(-t / 0.3) * F.sputter(rng, m, 34, 0.7)), 0.03, 0.4)
        lay(pool("flare/"), 0.9, 0.0, pitch=j(0.55, 0.08), hp=160, length=1.2, tau=0.34)
        for i in range(34):   # the embers, thinning away
            u = rng.uniform(0, 1)
            lay(pool("fw_02", "fw_loop", cen=(1000, 9000), dur=(0.02, 0.4)), rng.uniform(0.1, 0.4) * (1.0 - 0.6 * u), 0.2 + 1.5 * u,
                pitch=j(0.95, 0.3), hp=900, tau=0.012, length=0.05)
        add(o, F.thump(n, j(95), j(40), 0.3, 0.05, 2.0), 0.0, 0.45)
    elif name == "steam_burst":
        # Step 569: fire boiling the frost away: the ice cracks, a column of steam rushes up past you, spreads low, and
        # its water patters back down.
        add(o, F.crack(rng, n, 1100, 7000, 0.008, 2.0), 0.0, 0.7)
        lay(pool("ice_shatter/"), 0.8, pitch=j(0.8, 0.08), hp=500, length=0.4, tau=0.09)
        lay(punches(lo=(0.4, 0.9), cen=(200, 1500)), 0.55, pitch=0.6, hp=80, tau=0.12)
        m = int(1.7 * SR)
        t = F.tt(m)
        sh = np.clip(t / 0.06, 0, 1) * np.exp(-np.maximum(t - 0.22, 0) / 0.4)
        add(o, F.norm(F.svf(F.pink(rng, m), 900 + 5200 * np.clip(t / 0.18, 0, 1) * np.exp(-np.maximum(t - 0.18, 0) / 0.55), 0.9)
            * sh * F.sputter(rng, m, 26, 0.5)), 0.02, 1.0)
        add(o, F.norm(F.svf(F.pink(rng, m), 520, 0.8) * sh), 0.04, 0.55)
        add(o, F.bubbles(rng, n, 0.04, 0.5, 16, 300, 900), 0.0, 0.25)
        add(o, F.droplets(rng, n, 0.45, 1.3, 26), 0.0, 0.3)
        drive = 1.3
    elif name == "steam_hiss":
        # Frost meeting fire: ice cracks, water spits on hot stone, a rush of steam that thins away.
        lay(pool("ice_shatter/"), 0.55, pitch=0.8, hp=700, length=0.35, tau=0.07)
        lay(pool("wet_squish/", dur=(0.1, 1), top=14), 0.4, 0.01, pitch=1.2, hp=600, length=0.25, tau=0.08)
        m = int(1.35 * SR)
        t = F.tt(m)
        sh = np.clip(t / 0.05, 0, 1) * np.exp(-np.maximum(t - 0.12, 0) / 0.33)
        add(o, F.norm(F.svf(F.pink(rng, m), 1700 + 3600 * np.exp(-t / 0.35), 0.8) * sh * F.sputter(rng, m, 30, 0.6)), 0.0, 1.0)
        add(o, F.norm(F.svf(F.pink(rng, m), 700, 0.9) * sh), 0.0, 0.35)          # its body, so it isn't only fizz
        add(o, F.crackles(rng, n, 0.05, 0.7, 14, 1.6, 2600), 0.0, 0.3)
        add(o, F.bubbles(rng, n, 0.05, 0.5, 10, 350, 900), 0.0, 0.22)
        drive = 1.3
    elif name == "blast":
        # The shared explosion (a boss splitting the ground): charge, stone thrown up, the roll, rubble coming down.
        lay(pool("cannon_01", "cannon_04", "bang_01", "bang_09"), 1.0, pitch=0.66, hp=65, length=0.95, tau=0.24)
        lay(pool("wood_breaking", "ice_shatter/"), 0.65, 0.006, pitch=0.42, hp=250, lp=4500, length=0.5, tau=0.13)
        lay(pool("K_17P", "N_26P", top=7), 0.45, pitch=0.55, hp=120, length=1.0, tau=0.3)
        lay(pool("wood_falling", "wood_slam", top=18), 0.3, j(0.28), pitch=0.5, hp=200, length=0.4, tau=0.12)
        add(o, F.particles(rng, n, 0.12, 0.95, 60, 350, 2600, 0.001, 0.006, front=1.5), 0.0, 0.42)
        add(o, F.thump(n, j(115), j(42), 0.25, 0.03, 2.6), 0.0, 0.35)
        o = peak_mid(o, 420, 4.0)
    if name in ("war_drum", "war_beat"):
        o = peak_mid(o, 330, 7.0)    # the skin's middle, where small speakers can still play a big drum
        drive = 2.3
    m = int(length * SR)
    o = o[:m] * np.clip(np.linspace(4.0, 0, m), 0, 1)
    if name not in ("war_horn", "steam_hiss", "steam_burst"):
        o = snap(o)
    return glue(o, drive)


def emerge(F, rng, name, o, j, add, lay):
    """Things coming out of the world, props that aren't props, things bursting, and the four per-type blows."""
    n = len(o)
    punches = lambda **k: pool("punches/", **k)
    wet = lambda lo=0.1: pool("wet_squish/", dur=(lo, 1), top=14)
    length = {"burrow_burst": 0.95, "rise_crack": 1.4, "hatch_crack": 0.8, "mimic_breath": 1.3, "vent_rattle": 1.05,
              "pot_gurgle": 0.95, "urn_smash": 0.75, "rust_burst": 1.3, "spore_pop": 1.1,
              "break_metal": 0.9, "break_flesh": 0.7, "break_stone": 0.9}.get(name, 0.6)
    drive, snappy = 1.6, True

    def band(at, dur, f0, f1, q, shape, g, pink=True):
        m = int(dur * SR)
        src = F.pink(rng, m) if pink else F.white(rng, m)
        add(o, F.norm(F.svf(src, np.linspace(f0, f1, m), q) * shape(m)), at, g)

    if name == "burrow_burst":
        # The ground gives way under your feet: a deep heave, roots and crust tearing, a fan of soil, clods coming down.
        lay(punches(lo=(0.45, 0.95), cen=(200, 1800)), 1.0, pitch=0.62, hp=75, tau=0.15)
        lay(pool("wood_slam", "wood_close", "wood_hammer"), 0.55, pitch=0.6, hp=90, lp=2500, tau=0.12)
        lay(pool("wood_breaking", "splatter/", top=14), 0.6, 0.008, pitch=0.6, hp=350, lp=5000, length=0.3, tau=0.1)
        band(0.02, 0.5, 2400, 500, 0.9, lambda m: F.env(m, 0.03, 0.12), 0.65)
        add(o, F.particles(rng, n, 0.05, 0.6, 60, 400, 2600, 0.001, 0.005, front=1.4), 0.0, 0.4)
        for i in range(3):
            lay(punches(lo=(0.4, 0.95)), 0.16, 0.3 + i * j(0.12), pitch=0.9, hp=120, lp=1500, tau=0.03)
        add(o, F.thump(n, j(125), j(48), 0.16, 0.02, 2.4), 0.0, 0.25)
        o = peak_mid(o, 380, 5.0)
    elif name == "rise_crack":
        # The tell: slabs crack closer together, each harder, over stone dragging; at 1.0 s (SpawnStyle.TELL) it heaves out.
        at = 0.0
        for i, gap in enumerate((0.26, 0.22, 0.18, 0.14, 0.11, 0.09)):
            g = 0.45 + 0.09 * i
            lay(pool("wood_breaking", "wood_cracking", "splatter/", top=14), g, at, pitch=0.55 + 0.03 * i, hp=300, lp=6000, length=0.2, tau=0.055)
            lay(punches(lo=(0.4, 0.9), cen=(300, 2100)), 0.6 * g, at, pitch=0.8, hp=110, tau=0.05)
            at += gap * rng.uniform(0.88, 1.08)
        band(0.0, 1.05, 260, 700, 1.4, lambda m: np.linspace(0.25, 1, m) * F.sputter(rng, m, 26, 0.25), 0.4)
        lay(pool("wood_slam", "wood_close"), 0.9, 1.0, pitch=0.6, hp=85, tau=0.1)
        lay(punches(lo=(0.45, 0.95)), 0.8, 1.0, pitch=0.65, hp=80, tau=0.12)
        add(o, F.particles(rng, n, 0.05, 1.25, 70, 500, 3000, 0.001, 0.005, front=0.8), 0.0, 0.3)
    elif name == "hatch_crack":
        # Shell gives, then what was in it: a brittle split, a wet gush, small legs already running.
        lay(pool("wood_cracking", "splatter/", cen=(2500, 9000), top=14), 1.0, pitch=0.95, hp=600, length=0.18, tau=0.055)
        lay(pool("ice_shatter/"), 0.28, 0.004, pitch=0.6, hp=900, lp=6000, length=0.2, tau=0.05)
        lay(wet(), 0.85, 0.02, pitch=0.85, hp=250, length=0.35, tau=0.12)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.45, 0.03, pitch=0.95, hp=180, lp=3000, tau=0.09)
        at = 0.2
        while at < 0.62:             # skitter: ticks in bunches, not an even patter
            for _ in range(int(rng.integers(3, 6))):
                lay(pool("Crossbow Lever Trigger", "wood_cracking", top=16), rng.uniform(0.12, 0.26), at, pitch=j(1.7, 0.2), hp=1200, length=0.03, tau=0.008)
                at += rng.uniform(0.014, 0.028)
            at += rng.uniform(0.03, 0.07)
    elif name == "mimic_breath":
        # Faint: air drawn in through teeth and let go through a wooden box, a hinge giving with it. No attack, no menace of its own.
        band(0.0, 0.55, 380, 900, 1.6, lambda m: F.bell(m, 0.7, 1.6), 0.6)
        band(0.6, 0.68, 620, 240, 1.5, lambda m: F.bell(m, 0.28, 1.4) * F.sputter(rng, m, 14, 0.5), 1.0)
        m = int(0.6 * SR)            # a throat behind it, more felt than heard
        add(o, F.tone(m, [(0, j(118)), (0.6, j(88))], (1, 0.6, 0.45, 0.3, 0.2)) * F.bell(m, 0.3, 1.5) * F.sputter(rng, m, 24, 0.3), 0.62, 0.35)
        for at in (j(0.3, 0.15), j(0.74, 0.1)):
            lay(pool("wood_squeak", top=20), 0.32, at, pitch=0.55, hp=250, lp=3500, length=0.28, tau=0.12)
        snappy, drive = False, 1.2
    elif name == "vent_rattle":
        # The grate shaking in its frame, faster and harder, air pushing up behind it; 0.9 s, then they come.
        at, k = 0.0, 0.0
        while at < 0.88:
            k = at / 0.88
            lay(pool("metal_hit", "metal_sheet", "tools_0", "metal_falling", cen=(1500, 7000), top=16), (0.35 + 0.65 * k) * rng.uniform(0.7, 1.0), at, pitch=j(0.75, 0.1), hp=450, lp=6500, length=0.07, tau=0.02)
            if rng.random() < 0.5:
                lay(pool("shield_blocks/", "wood_hit_0"), 0.3 + 0.35 * k, at, pitch=0.8, hp=180, lp=2500, tau=0.022)
            at += (0.085 - 0.05 * k) * rng.uniform(0.75, 1.25)
        band(0.0, 0.98, 380, 1900, 1.1, lambda m: np.linspace(0.1, 1, m) ** 1.5 * F.sputter(rng, m, 20, 0.5), 0.6)
        snappy = False
    elif name == "pot_gurgle":
        # Something alive in a jar: fat bubbles and a slop of water, all of it heard through clay.
        add(o, F.bubbles(rng, n, 0.03, 0.62, int(rng.integers(9, 13)), 200, 620), 0.0, 1.0)
        lay(wet(), 0.4, j(0.08), pitch=0.6, hp=180, lp=2200, length=0.35, tau=0.12)
        lay(wet(), 0.3, j(0.42, 0.1), pitch=0.7, hp=180, lp=2200, length=0.3, tau=0.1)
        f = j(265, 0.05)
        o += 0.7 * F.peak(o, f, 7) + 0.35 * F.peak(o, f * 2.7, 8)      # the jar's own note
        snappy, drive = False, 1.3
    elif name == "urn_smash":
        # Fired clay: a hard pop as the belly goes, thick shards knocking about, the last of the brine.
        lay(pool("wood_hit_07", "wood_hit_08", "shield_blocks/"), 0.7, pitch=1.15, hp=220, tau=0.035)
        lay(pool("ice_shatter/"), 1.0, 0.002, pitch=0.62, hp=450, lp=8000, length=0.4, tau=0.09)
        add(o, F.modal(rng, n, j(780, 0.1), (1, 1.62, 2.41, 3.3), (0.035, 0.028, 0.02, 0.014), (1, 0.8, 0.5, 0.3)), 0.0, 0.5)
        for _ in range(int(rng.integers(6, 9))):          # each shard is its own little dull bell
            f = rng.uniform(900, 2600)
            add(o, F.modal(rng, int(0.12 * SR), f, (1, 1.71, 2.6), (0.018, 0.012, 0.008), (1, 0.6, 0.35)), 0.05 + 0.4 * rng.uniform(0, 1) ** 1.4, rng.uniform(0.12, 0.34))
        lay(wet(), 0.35, 0.02, pitch=1.0, hp=300, length=0.3, tau=0.09)
        add(o, F.droplets(rng, n, 0.08, 0.35, 7), 0.0, 0.14)
    elif name == "rust_burst":
        # The shell goes like a boiler: a charge inside sheet iron, plates thrown, spinning down on the ground after.
        lay(pool("cannon_01", "cannon_04", "bang_01", "bang_09"), 1.0, pitch=0.8, hp=75, length=0.8, tau=0.18)
        lay(pool("metal_slam", "metal_sheet_05", "metal_sheet_04"), 0.8, 0.003, pitch=0.6, hp=180, lp=6000, length=0.5, tau=0.15)
        lay(pool("wood_breaking", "splatter/", top=14), 0.5, 0.006, pitch=0.6, hp=400, tau=0.08)
        for _ in range(6):
            t = 0.22 + 0.75 * rng.uniform(0, 1)
            lay(pool("metal_falling", "metal_hit", top=18), rng.uniform(0.2, 0.42) * (1.2 - t * 0.7), t, pitch=j(0.62, 0.2), hp=450, lp=6000, length=0.2, tau=0.055)
        add(o, F.particles(rng, n, 0.12, 0.9, 44, 700, 3200, 0.001, 0.004, front=1.4), 0.0, 0.3)
        add(o, F.thump(n, j(120), j(45), 0.2, 0.025, 2.5), 0.0, 0.35)
        o = peak_mid(o, 420, 4.0)
    elif name == "spore_pop":
        # A bulb stretched too far: a rubbery wet pop, a soft push of gas, then the cloud fizzing outward. That hiss is the warning.
        m = int(0.07 * SR)
        add(o, F.tone(m, [(0, j(170)), (0.045, j(620))], (1, 0.4)) * F.env(m, 0.001, 0.022), 0.0, 0.6)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.9, pitch=1.0, hp=130, tau=0.07)
        lay(wet(), 0.75, 0.008, pitch=0.85, hp=300, length=0.3, tau=0.09)
        band(0.01, 0.3, 900, 220, 0.9, lambda m: F.env(m, 0.015, 0.08), 0.6)
        band(0.05, 1.0, 3000, 1300, 0.9, lambda m: F.env(m, 0.08, 0.26) * F.sputter(rng, m, 24, 0.5), 0.6)
        add(o, F.particles(rng, n, 0.08, 0.7, 40, 2200, 6500, 0.0005, 0.002, front=1.3), 0.0, 0.18)
    elif name == "break_metal":
        # A post, module or core scrapped: the frame buckles, a spark of current dies, bolts and plates scatter.
        lay(pool("metal_slam", "metal_sheet_05", "metal_sheet_04", "shield_blocks/"), 1.0, pitch=0.7, hp=130, length=0.45, tau=0.12)
        lay(pool("Mace Axe", "Mace Spear Blade", top=12), 0.55, pitch=0.6, hp=350, tau=0.07)
        lay(punches(cen=(500, 2100)), 0.6, pitch=0.85, hp=110, tau=0.08)
        add(o, F.zing(rng, n, j(1900), j(180), 0.12, 0.1), 0.02, 0.3)
        for i in range(6):
            lay(pool("metal_falling", "tools_0", "metal_spring", top=18), rng.uniform(0.2, 0.42), 0.1 + 0.6 * rng.uniform(0, 1) ** 1.3, pitch=j(0.85, 0.2), hp=700, length=0.16, tau=0.045)
    elif name == "break_flesh":
        # A sac bursting on a beast: the skin splits, it empties, heavy drops.
        lay(pool("wet_towel/", dur=(0.2, 1)), 1.0, pitch=0.85, hp=110, tau=0.11)
        lay(pool("splatter/", cen=(1500, 9000), top=12), 0.75, pitch=0.85, hp=500, length=0.2, tau=0.07)
        lay(wet(), 0.9, 0.015, pitch=0.75, hp=250, length=0.4, tau=0.14)
        add(o, F.droplets(rng, n, 0.14, 0.4, 9), 0.0, 0.22)
        add(o, F.thump(n, j(170), j(75), 0.07, 0.012, 2.0), 0.0, 0.25)
    elif name == "break_stone":
        # A slab letting go: a grinding crack, the break, blocks tumbling off it.
        lay(pool("wood_breaking", "wood_cracking", top=14), 0.8, pitch=0.5, hp=250, lp=5000, length=0.35, tau=0.1)
        lay(pool("ice_shatter/"), 0.5, 0.004, pitch=0.42, hp=300, lp=4500, length=0.4, tau=0.1)
        lay(punches(lo=(0.45, 0.95), cen=(200, 2000)), 0.9, pitch=0.7, hp=80, tau=0.11)
        for i in range(5):
            lay(pool("wood_hammer", "wood_hit_08", "wood_close"), rng.uniform(0.2, 0.4), 0.12 + 0.5 * rng.uniform(0, 1), pitch=j(0.72, 0.15), hp=140, lp=2800, tau=0.035)
        add(o, F.particles(rng, n, 0.04, 0.7, 56, 450, 2600, 0.001, 0.005, front=1.3), 0.0, 0.4)
    # The per-type blows: a weapon with no family sound of its own. Plainer than any family's.
    elif name == "hit_slash":
        lay(blade((3000, 9000)), 0.7, pitch=0.95, hp=1500, tau=0.045)
        lay(punches(cen=(900, 2100)), 0.85, pitch=1.1, hp=150, tau=0.07)
        lay(pool("splatter/", top=16), 0.45, 0.005, pitch=1.0, hp=800, tau=0.045)
    elif name == "hit_pierce":
        lay(pool("Dagger Spear Blade on Haft", "Seax Spear Blade on Haft", top=12), 0.9, pitch=0.95, hp=300, tau=0.05)
        lay(punches(cen=(900, 2100)), 0.6, pitch=1.35, hp=180, tau=0.04)
        lay(wet(0.05), 0.4, 0.006, pitch=1.2, hp=600, length=0.1, tau=0.04)
    elif name == "hit_crush":
        lay(punches(lo=(0.45, 0.85), cen=(400, 2100)), 1.0, pitch=0.78, hp=95, tau=0.13)
        lay(pool("wood_slam", "wood_hammer"), 0.8, pitch=0.8, hp=120, tau=0.1)
        lay(pool("wood_cracking", "wood_breaking", top=14), 0.5, 0.006, pitch=0.75, hp=500, tau=0.07)
        add(o, F.thump(n, j(155), j(62), 0.1, 0.015, 2.3), 0.0, 0.3)
    elif name == "hit_force":
        lay(punches(cen=(700, 2100)), 1.0, pitch=1.08, hp=120, tau=0.09)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.45, pitch=1.5, hp=400, tau=0.04)
        add(o, F.thump(n, j(220), j(110), 0.045, 0.01, 1.9), 0.0, 0.28)
    m = int(length * SR)
    o = o[:m] * np.clip(np.linspace(4.0, 0, m), 0, 1)
    return glue(snap(o) if snappy else o, drive)


def siege(F, rng, name, o, j, add, lay):
    """The Gate Sieges: wards firing, a ward choked, the lab's fence and drop pods, the Door Core's machine voice."""
    n = len(o)
    punches = lambda **k: pool("punches/", **k)
    spark = lambda: pool("fw_02", "fw_loop", cen=(1000, 9000), dur=(0.02, 0.4))
    clank = lambda: pool("metal_slam", "metal_sheet_05", "metal_sheet_04", "shield_blocks/")
    length = {"siege_frost": 0.55, "siege_spark": 0.4, "siege_ember": 0.75, "siege_thorn": 0.6, "siege_sentinel": 0.45,
              "choke_rot": 0.9, "choke_cables": 0.85, "fence_up": 0.95, "drop_fall": 1.5, "drop_land": 1.4,
              "core_rise": 2.15, "core_tell": 0.95, "core_open": 1.2, "core_blast": 0.9, "core_lash": 0.7, "core_beam": 0.9,
              "core_reboot": 2.0, "core_surge": 1.3, "core_cap": 0.9}[name]
    drive, snappy = 1.6, True

    def band(at, dur, f0, f1, q, shape, g):
        m = int(dur * SR)
        add(o, F.norm(F.svf(F.pink(rng, m), np.geomspace(f0, f1, m), q) * shape(m)), at, g)

    def motor(at, dur, f0, f1, shape, g, buzz=0.35):
        """A big electric machine: a hum and its harmonics gliding, roughened by its own current."""
        m = int(dur * SR)
        f = np.geomspace(f0, f1, m)
        ph = 2 * np.pi * np.cumsum(f) / SR
        y = sum(a * np.sin(k * ph) for k, a in ((1, 0.7), (2, 1.0), (3, 0.55), (4, 0.5), (6, 0.35), (8, 0.2), (11, 0.12)))
        add(o, F.norm(y * (1 - buzz + buzz * np.sign(np.sin(ph * 0.5))) * shape(m)), at, g)

    rise = lambda p: (lambda m: np.linspace(0.05, 1, m) ** p * np.clip(np.linspace(m / SR / 0.02, 0, m), 0, 1))
    fall = lambda a, t: (lambda m: F.env(m, a, t))
    if name == "siege_frost":
        # A ring of cold let go: one soft glass note, frost running outward. Heard every second, so small and round.
        band(0.0, 0.5, 3200, 1100, 1.1, fall(0.03, 0.11), 0.6)
        lay(pool("ice_shatter/"), 0.45, 0.01, pitch=1.15, hp=1600, length=0.14, tau=0.045)
        add(o, F.glass(rng, n, j(1318.5, 0.01), 0.16, 0.7, 0.004), 0.0, 0.55)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.25, pitch=1.1, hp=220, lp=1800, tau=0.05)
        snappy = False
    elif name == "siege_spark":
        # The coil lets one bolt go: a tight snap and a tail of current.
        lay(pool("shot_02", "shot_03", "fw_02"), 0.85, pitch=1.2, hp=600, length=0.12, tau=0.025)
        add(o, F.zing(rng, n, j(2500), j(420), 0.04, 0.06), 0.0, 0.55)
        for i in range(3):
            lay(spark(), rng.uniform(0.25, 0.45), rng.uniform(0.04, 0.2), pitch=j(1.2, 0.2), hp=1200, tau=0.01, length=0.04)
    elif name == "siege_ember":
        # A coal lobbed and bursting on the lane.
        lay(pool("flare/"), 0.8, pitch=j(0.8, 0.1), hp=240, length=0.55, tau=0.15)
        lay(punches(lo=(0.4, 0.95)), 0.75, pitch=0.8, hp=100, tau=0.08)
        m = int(0.55 * SR)
        add(o, F.norm(F.svf(F.pink(rng, m), 280 + 1900 * np.exp(-F.tt(m) / 0.08), 0.9, "low") * F.env(m, 0.01, 0.12)), 0.0, 0.8)
        for i in range(4):
            lay(spark(), rng.uniform(0.15, 0.32), rng.uniform(0.1, 0.5), pitch=j(0.75, 0.2), hp=800, tau=0.012, length=0.05)
    elif name == "siege_thorn":
        # Roots snatch: a creak drawn tight, a lash, the grip closing.
        lay(pool("wood_squeak", top=20), 0.5, pitch=0.75, hp=300, length=0.16, tau=0.09)
        band(0.02, 0.12, 700, 3000, 1.3, rise(1.6), 0.5)
        lay(pool("wood_cracking", "wood_breaking", top=14), 0.9, 0.13, pitch=0.85, hp=350, length=0.22, tau=0.07)
        lay(pool("wood_hammer", "wood_hit_08", "wood_hit_05"), 0.6, 0.13, pitch=0.85, hp=130, tau=0.06)
        for i in range(3):
            lay(pool("wood_cracking", top=20), 0.22, 0.2 + i * j(0.07), pitch=1.3, hp=1000, length=0.06, tau=0.02)
    elif name == "siege_sentinel":
        # A shard guard's blow: hard crystal driven like a spear.
        lay(pool("Spear Spear Blade on Haft", "Spear Spear Haft on Haft", top=12), 0.8, pitch=0.9, hp=200, tau=0.06)
        lay(punches(cen=(500, 2100)), 0.7, pitch=1.05, hp=120, tau=0.06)
        add(o, F.glass(rng, n, j(880, 0.015), 0.1, 1.0, 0.001), 0.0, 0.4)
        lay(pool("ice_shatter/"), 0.22, 0.008, pitch=0.8, hp=1200, length=0.12, tau=0.04)
    elif name == "choke_rot":
        # Your ward goes under: growth slaps over it and tightens, its note sagging out.
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.9, pitch=0.75, hp=110, tau=0.12)
        lay(pool("wet_squish/", dur=(0.1, 1), top=14), 0.8, 0.02, pitch=0.7, hp=220, lp=4000, length=0.45, tau=0.17)
        for i in range(3):
            lay(pool("wood_squeak", "wood_cracking", top=18), 0.32, 0.1 + i * j(0.12), pitch=0.6, hp=250, length=0.18, tau=0.07)
        m = int(0.7 * SR)
        add(o, F.tone(m, [(0, 660), (0.08, 640), (0.65, 233)], (1, 0.35, 0.15)) * F.env(m, 0.005, 0.2), 0.0, 0.55)
    elif name == "choke_cables":
        # The lab's way of it: cables whip round the ward and clamp, its power browning out.
        lay(pool("keys_0", "metal_spring", dur=(0.08, 0.5)), 0.5, pitch=0.6, hp=600, length=0.2, tau=0.08)
        for i, at in enumerate((0.05, j(0.14), j(0.22))):
            lay(clank(), 0.6 + 0.12 * i, at, pitch=0.8, hp=170, length=0.2, tau=0.05)
        motor(0.0, 0.8, 330, 70, fall(0.005, 0.24), 0.75, 0.5)
        for i in range(4):
            lay(spark(), 0.35, rng.uniform(0.2, 0.55), pitch=j(1.0, 0.2), hp=1000, tau=0.012, length=0.05)
    elif name == "fence_up":
        # Two pylons strike a beam between them: breaker thrown, a hard ignition, then the steady hum that holds.
        lay(pool("lock_open", "metal_close", "metal_slam"), 0.9, pitch=0.8, hp=150, tau=0.07)
        lay(pool("shot_01", "shot_02"), 0.6, 0.07, pitch=0.9, hp=400, length=0.15, tau=0.035)
        band(0.03, 0.2, 500, 4200, 1.3, rise(1.3), 0.45)
        motor(0.07, 0.85, 196, 220, lambda m: F.env(m, 0.02, 0.22, 0.22), 0.85, 0.3)
        for f, g in ((880, 0.22), (1318.5, 0.14)):
            m = int(0.7 * SR)
            add(o, F.tone(m, [(0, f * 0.9), (0.06, f)], (1, 0.3)) * F.env(m, 0.02, 0.18), 0.08, g)
        add(o, F.crackles(rng, n, 0.08, 0.5, 8, 1.6, 3000), 0.0, 0.2)
    elif name == "drop_fall":
        # Something heavy on its way down, 1.5 s (GateSiege.POD_WARN): a falling note under a roar that closes in, cut by the landing.
        m = int(1.48 * SR)
        t = F.tt(m)
        u = np.linspace(0, 1, m)
        close = np.clip((1.48 - t) / 0.03, 0, 1)
        add(o, F.norm(F.svf(F.pink(rng, m), 420 + 1900 * u ** 2, 0.8) * (0.08 + 0.92 * u ** 2.2) * F.sputter(rng, m, 18, 0.55) * close), 0.0, 1.0)
        add(o, F.tone(m, [(0, j(1250, 0.03)), (1.48, j(420, 0.03))], (1, 0.35, 0.12), 0.006, 9) * (0.25 + 0.75 * u) * np.clip(t / 0.05, 0, 1) * close, 0.0, 0.5)
        add(o, F.norm(F.lp(F.pink(rng, m), 220, 2)) * u ** 2.5 * close, 0.0, 0.35)
        for i in range(6):           # its plates shaking
            at = 1.4 * np.sqrt((i + rng.uniform(0.1, 0.9)) / 6)
            lay(pool("metal_hit", "metal_sheet", top=16), 0.1 + 0.16 * at, at, pitch=j(0.8, 0.1), hp=700, length=0.07, tau=0.025)
        snappy = False
    elif name == "drop_land":
        # It hits: iron into the ground, the hull ringing, bolts blown and three plates thrown down.
        lay(pool("metal_slam", "metal_sheet_05", "metal_sheet_04"), 1.0, pitch=0.55, hp=85, lp=6000, length=0.6, tau=0.17)
        lay(pool("cannon_01", "cannon_04", "bang_09"), 0.75, pitch=0.7, hp=70, lp=2500, length=0.7, tau=0.16)
        lay(punches(lo=(0.45, 0.95)), 0.8, pitch=0.6, hp=75, tau=0.14)
        add(o, F.modal(rng, n, j(233, 0.03), (1, 1.52, 2.44, 3.6), (0.3, 0.22, 0.14, 0.08), (1, 0.8, 0.5, 0.3), beat=0.006), 0.0, 0.3)
        band(0.34, 0.6, 4200, 1500, 0.9, fall(0.01, 0.16), 0.4)                     # its seal letting go
        lay(pool("Crossbow Shoot", "metal_spring", top=14), 0.5, 0.33, pitch=0.7, hp=400, tau=0.04)
        for i in range(3):
            lay(clank(), 0.5 - 0.07 * i, 0.5 + i * j(0.1, 0.25), pitch=0.65, hp=160, length=0.25, tau=0.07)
        add(o, F.particles(rng, n, 0.05, 0.6, 36, 400, 2600, 0.001, 0.005, front=1.5), 0.0, 0.3)
        o = peak_mid(o, 420, 4.0)
    elif name == "core_rise":
        # The security core comes up on its lift: clamps, a turbine winding up out of nothing, one lock at the top (RISE_TIME 2.2 s).
        for at in (0.0, j(0.16, 0.05)):
            lay(clank(), 0.75, at, pitch=0.6, hp=100, length=0.35, tau=0.1)
        motor(0.05, 1.95, 48, 196, rise(1.1), 0.95, 0.4)
        band(0.2, 1.75, 300, 2600, 1.2, rise(1.8), 0.4)
        for i in range(9):           # the ratchet under it, quicker as it climbs
            lay(pool("lock_open", "Crossbow Set Nut", "tools_0", top=18), 0.22 + 0.02 * i, 0.3 + 1.5 * ((i / 9.0) ** 0.8), pitch=0.8, hp=300, length=0.08, tau=0.03)
        lay(clank(), 1.0, 1.9, pitch=0.55, hp=90, tau=0.09)
        lay(punches(lo=(0.45, 0.95)), 0.7, 1.9, pitch=0.65, hp=80, tau=0.09)
        o = peak_mid(o, 420, 3.0)
    elif name == "core_tell":
        # It has picked a target: a relay shuts, two hard warning notes, charge building behind them.
        lay(pool("lock_open", "metal_close"), 0.6, pitch=0.9, hp=250, tau=0.04)
        for at, f in ((0.03, 466.2), (0.27, 622.3)):
            m = int(0.2 * SR)
            y = F.tone(m, [(0, f)], (1, 0, 0.5, 0, 0.3, 0, 0.18))
            add(o, y * np.clip(np.minimum(F.tt(m) / 0.006, (0.2 - F.tt(m)) / 0.04), 0, 1), at, 0.6)
        motor(0.0, 0.9, 82, 175, rise(1.2), 0.6, 0.5)
        band(0.1, 0.8, 500, 3000, 1.4, rise(1.8), 0.4)
        snappy = False
    elif name == "core_open":
        # Its shutters fail: power falls away, plates swing back, then a clear bell: strike now.
        motor(0.0, 0.9, 262, 41, fall(0.004, 0.27), 0.8, 0.45)
        for at in (0.05, j(0.18), j(0.3)):
            lay(clank(), 0.6, at, pitch=0.7, hp=140, length=0.3, tau=0.07)
        band(0.1, 0.8, 3600, 900, 0.9, fall(0.03, 0.2), 0.4)
        for f, g in ((659.3, 0.5), (987.8, 0.4), (1318.5, 0.2)):
            add(o, F.glass(rng, n, f, 0.28, 0.8, 0.002), 0.36, g)
    elif name == "core_blast":
        # A capacitor's charge going off in its circle: a crack, a flat electric thud, current crawling off the floor.
        lay(pool("shot_01", "shot_03", "bang_07"), 0.9, pitch=0.8, hp=160, length=0.35, tau=0.06)
        lay(pool("cannon_02", "bang_01", "bang_09"), 0.7, pitch=0.8, hp=80, length=0.6, tau=0.13)
        add(o, F.hp(F.norm(F.sat(F.fm(n, j(150), j(75), 3.0), 1.8)) * F.env(n, 0.002, 0.08), 110), 0.0, 0.6)
        add(o, F.zing(rng, n, j(1800), j(160), 0.09, 0.12), 0.0, 0.4)
        for i in range(7):
            lay(spark(), rng.uniform(0.25, 0.5), rng.uniform(0.08, 0.6), pitch=j(1.0, 0.25), hp=900, tau=0.012, length=0.05)
    elif name == "core_lash":
        # A power cable tears out along the line and strikes the end of it.
        band(0.0, 0.14, 500, 3400, 1.2, rise(1.5), 0.5)
        lay(pool("keys_0", "metal_spring", dur=(0.08, 0.5)), 0.4, 0.02, pitch=0.6, hp=600, length=0.2, tau=0.08)
        lay(clank(), 1.0, 0.13, pitch=0.7, hp=120, length=0.35, tau=0.09)
        lay(punches(lo=(0.4, 0.9)), 0.8, 0.13, pitch=0.75, hp=90, tau=0.09)
        lay(pool("shot_02", "shot_03"), 0.5, 0.135, pitch=1.0, hp=400, length=0.15, tau=0.03)
        for i in range(4):
            lay(spark(), 0.35, rng.uniform(0.18, 0.5), pitch=j(1.0, 0.2), hp=1000, tau=0.012, length=0.05)
    elif name == "core_beam":
        # The sweeper fires: a hard light all at once, held a moment, then gone.
        lay(pool("shot_01", "shot_02"), 0.7, pitch=0.85, hp=250, length=0.2, tau=0.04)
        motor(0.0, 0.75, 311, 277, lambda m: F.env(m, 0.004, 0.13, 0.2), 0.9, 0.5)
        add(o, F.zing(rng, n, j(3200), j(900), 0.12, 0.18, 220.0, 1.2), 0.0, 0.45)
        band(0.0, 0.6, 5200, 1800, 0.9, lambda m: F.env(m, 0.003, 0.1, 0.15), 0.5)
        lay(punches(lo=(0.4, 0.95)), 0.6, pitch=0.7, hp=85, tau=0.09)
    elif name == "core_reboot":
        # It is waking the wrecks, and you have 4 s to break the coil: relays closing one after another up a ladder of notes.
        for i, f in enumerate((220.0, 261.6, 311.1, 370.0, 440.0, 523.3)):      # stacked minor thirds: never at rest
            at = 0.27 * i
            lay(pool("lock_open", "metal_close", "Crossbow Set Nut", top=18), 0.5, at, pitch=0.85, hp=250, length=0.12, tau=0.035)
            m = int(0.3 * SR)
            add(o, F.tone(m, [(0, f)], (1, 0.5, 0.35, 0.2)) * F.env(m, 0.004, 0.09), at, 0.45 + 0.05 * i)
        motor(0.0, 1.95, 55, 165, rise(1.0), 0.6, 0.5)
        band(0.0, 1.95, 400, 2400, 1.2, rise(1.8), 0.35)
        snappy = False
    elif name == "core_surge":
        # The pulse goes out across the yard: one deep wave of current, and scrap stirring.
        lay(pool("cannon_01", "cannon_04"), 0.7, pitch=0.65, hp=70, length=0.9, tau=0.2)
        motor(0.0, 1.1, 247, 55, fall(0.004, 0.3), 0.9, 0.5)
        band(0.0, 0.9, 700, 3600, 1.0, fall(0.05, 0.22), 0.5)
        for i in range(8):
            lay(pool("metal_hit", "tools_0", "metal_falling", top=18), rng.uniform(0.15, 0.32), rng.uniform(0.2, 1.05), pitch=j(0.7, 0.15), hp=450, length=0.14, tau=0.04)
        o = peak_mid(o, 420, 4.0)
    elif name == "core_cap":
        # One of its capacitors, or the relay coil, blown by you: glass and plate go, the charge squeals out.
        lay(pool("ice_shatter/"), 0.75, pitch=0.8, hp=700, length=0.35, tau=0.08)
        lay(clank(), 0.9, pitch=0.8, hp=140, length=0.35, tau=0.08)
        lay(pool("shot_02", "shot_03"), 0.6, 0.01, pitch=1.0, hp=350, length=0.2, tau=0.04)
        motor(0.0, 0.7, 660, 82, fall(0.003, 0.14), 0.5, 0.3)
        for i in range(5):
            lay(pool("metal_falling", "tools_0", top=18), rng.uniform(0.15, 0.32), rng.uniform(0.12, 0.65), pitch=j(0.95, 0.15), hp=800, length=0.12, tau=0.035)
    m = int(length * SR)
    o = o[:m]
    if name not in ("drop_fall", "core_rise", "core_reboot"):     # these build to their end
        o = o * np.clip(np.linspace(4.0, 0, m), 0, 1)
    return glue(snap(o) if snappy else o, drive)


def spell(F, rng, name, o, j, add, lay):
    """Your spells leaving you, the fire you leave behind, and two elements meeting on an enemy (step 491). A reaction plays two
    sounds in the same instant: react_* is what met (its character, above 300 Hz), react_burst_* the wave it throws, 45 ms behind."""
    n = len(o)
    punches = lambda **k: pool("punches/", **k)
    pink = lambda m: F.pink(rng, m)
    lean = lambda x, g: x - g * F.lp(x, 170, 2)
    late = lambda ms=9: rng.uniform(0, ms / 1000)
    fade = lambda x: x * np.clip(np.linspace(2.5, 0, n), 0, 1)
    spit = lambda count, t0, t1, g, p=0.8, hp=800: [lay(pool("fw_02", "fw_loop", cen=(1000, 9000), dur=(0.02, 0.4)), g * rng.uniform(0.5, 1),
                                                        rng.uniform(t0, t1), pitch=j(p, 0.25), hp=hp, tau=0.012, length=0.05) for _ in range(count)]

    def rush(length, f0, f1, tau, at=0.0, g=0.7, q=1.0, attack=0.01, kind="band"):
        m = int(length * SR)
        add(o, F.norm(F.svf(pink(m), f1 + (f0 - f1) * np.exp(-F.tt(m) / (length * 0.35)), q, kind) * F.env(m, attack, tau)), at, g)

    def bell_note(f, at, g, tau=0.22, attack=0.004):
        add(o, F.glass(rng, n, f * rng.uniform(0.997, 1.003), tau, 0.5, attack), at, g)

    b = 0.045 if name.startswith("react_burst") else 0.0
    if name == "spell_bolt":
        # Ember Bolt let go: fire catching in the palm, thrown. Short: it is heard every second.
        lay(pool("flare/"), 0.9, late(8), pitch=j(1.15, 0.12), hp=350, length=0.35, tau=0.075)
        lay(pool("Dagger Swing", "Axe Swing"), 0.55, late(8), pitch=j(1.0, 0.1), hp=300, length=0.25, tau=0.08)
        rush(0.4, 900, 3200, 0.08, late(6), 0.7, 0.9, j(0.008, 0.4))
        add(o, F.thump(n, j(240), j(120), 0.05, 0.012, 1.9), 0.0, 0.25)
        spit(3, 0.05, 0.25, 0.25)
    elif name == "spell_flare":
        # Flare Burst: a sheet of fire thrown up out of the ground.
        lay(pool("bang_07", "bang_08", "bang_10", "cannon_02"), 0.8, late(7), pitch=0.82, hp=110, length=0.6, tau=0.12)
        lay(pool("flare/"), 1.0, 0.01, pitch=j(0.72, 0.1), hp=180, length=0.8, tau=0.24)
        rush(0.9, 2600, 420, 0.2, 0.0, 0.8, 0.8, 0.012, "low")
        spit(7, 0.12, 0.8, 0.35, 0.7)
        return glue(peak_mid(lean(fade(o), 0.6), 450, 4.0), 1.8)
    elif name == "spell_mend":
        # Minor Mend: warmth, not a jingle. A breath in, two soft notes of the music's key, a last glint.
        rush(0.9, 500, 1500, 0.28, 0.0, 0.35, 0.8, 0.12)
        for i, (f, g) in enumerate(((587.33, 0.75), (880.0, 0.55), (1174.66, 0.25))):
            add(o, F.tone(n, [(0, f), (1.0, f)], (1, 0.22, 0.06)) * F.env(n, 0.06, 0.34), 0.07 * i * j(1.0, 0.2), g * 0.5)
            bell_note(f * 2, 0.05 + 0.09 * i, 0.12, 0.3, 0.012)
        return glue(fade(o), 1.15)
    elif name == "spell_guard":
        # Guard Up: a plate set in place round you, humming a fifth as it settles.
        lay(pool("shield_blocks/"), 0.8, late(10), pitch=0.72, hp=170, tau=0.1)
        lay(pool("metal_close", "metal_slam", "lock_open", top=16), 0.4, 0.02 + late(20), pitch=0.8, hp=300, length=0.25, tau=0.07)
        for f, at, g in ((293.66, 0.03, 0.5), (440.0, 0.07, 0.4)):
            add(o, F.tone(n, [(0, f), (1.0, f)], (1, 0.3, 0.12, 0.05)) * F.env(n, 0.03, 0.2), at, g * 0.7)
        bell_note(1174.66, 0.09, 0.14)
    elif name == "spell_quick":
        # Quickstep: two light passes of air, the second faster, cloth snapping.
        for i in range(2):
            lay(pool("Dagger Swing", "Seax Swing", "Spear Swing"), 0.8 + 0.2 * i, i * j(0.09, 0.15) + late(5), pitch=1.15 + 0.35 * i, hp=450, length=0.22, tau=0.07)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.25, j(0.1, 0.1), pitch=1.6, hp=900, tau=0.03)
        rush(0.45, 800, 4200, 0.1, 0.02, 0.6, 1.1, 0.03)
        bell_note(1760.0, 0.1, 0.12, 0.14)
    elif name == "spell_snare":
        # Root Snare: the ground knocked, then roots cracking up and lacing tight, one after another.
        lay(pool("wood_slam", "wood_hammer", "wood_hit_08"), 0.8, late(7), pitch=0.62, hp=110, tau=0.09)
        t = 0.05
        for i in range(int(rng.integers(5, 8))):
            lay(pool("wood_cracking", "wood_breaking", "wood_squeak", top=16), rng.uniform(0.35, 0.8), t, pitch=j(0.62 + 0.06 * i, 0.12), hp=220, length=0.2, tau=0.06)
            t += rng.uniform(0.035, 0.1)
        add(o, F.particles(rng, n, 0.02, 0.5, 40, 400, 2600, 0.001, 0.004, front=1.4), 0.0, 0.35)
        lay(pool("Crossbow Set Nut", "wood_close", top=16), 0.4, t, pitch=0.8, hp=250, tau=0.05)
    elif name == "spell_purge":
        # Purge: something washed off you: a sheet of water flung away, two clear notes left behind.
        lay(pool("wet_squish/", "wet_towel/", dur=(0.05, 1), top=14), 0.35, late(8), pitch=1.3, hp=700, length=0.25, tau=0.07)
        rush(0.6, 5200, 900, 0.16, 0.0, 0.7, 0.9, 0.012)
        bell_note(1760.0, 0.05, 0.4, 0.25)
        bell_note(1174.66, 0.15 * j(1.0, 0.1), 0.4, 0.35)
        add(o, F.droplets(rng, n, 0.12, 0.4, 8), 0.0, 0.2)
        return glue(fade(o), 1.2)
    elif name == "spell_frost":
        # Frost Breath: a long cold breath, and the air in it freezing: crackles, then a creak of ice.
        m = int(0.8 * SR)
        gust = 1 + 0.4 * F.norm(F.lp(F.white(rng, m), 18, 1))
        add(o, F.norm((F.svf(pink(m), 2600, 0.8) + 0.5 * F.svf(pink(m), 900, 0.8)) * gust * F.env(m, j(0.04, 0.3), 0.2)), 0.0, 1.0)
        for i in range(int(rng.integers(5, 8))):
            lay(pool("ice_shatter/"), rng.uniform(0.15, 0.4), rng.uniform(0.04, 0.5), pitch=j(1.1, 0.25), hp=1200, length=0.12, tau=0.035)
        lay(pool("ice_shatter/"), 0.35, j(0.4, 0.15), pitch=0.5, hp=300, lp=4000, length=0.35, tau=0.1)
    elif name == "ember_lay":
        # A footprint catching: small, soft, soon gone (one every third of a second).
        lay(pool("flare/"), 0.8, late(8), pitch=j(1.0, 0.18), hp=260, length=0.3, tau=0.06)
        rush(0.35, 1500, 380, 0.07, 0.0, 0.6, 0.8, j(0.015, 0.4), "low")
        spit(3, 0.04, 0.28, 0.35)
    elif name == "ember_burn":
        # That fire biting someone: a dry spit, no weight.
        spit(7, 0.0, 0.22, 0.9, 0.95, 900)
        lay(pool("flare/"), 0.35, pitch=1.5, hp=900, length=0.15, tau=0.04)
    elif name == "react_shatter":
        # Step 565: the first half of one event. The ice locks and tightens: a stick-slip creak climbing, ticks
        # coming faster, gone by 0.095 s. react_burst_shatter answers after a tiny silence.
        t = F.tt(n)
        rise_to = 0.092
        k = np.clip(t / rise_to, 0, 1)
        rate = j(90, 0.15) * (j(520, 0.12) / 90) ** k            # the grip stutters faster and faster
        slip = np.sin(2 * np.pi * np.cumsum(rate) / SR)
        grain = np.maximum(slip, 0.0) ** 12 * (0.6 + 0.4 * F.norm(F.lp(F.white(rng, n), 900, 1)))
        creak = F.svf(grain, j(1700, 0.1) + j(1500, 0.15) * k, 7.0) + 0.6 * F.svf(grain, j(3900, 0.1) + 900 * k, 9.0)
        add(o, F.norm(creak) * k ** 1.3, 0.0, 0.85)
        at = 0.004
        while at < 0.08:
            lay(pool("ice_shatter/", "wood_cracking"), 0.18 + 6.0 * at, at, pitch=j(1.25, 0.3), hp=900, length=0.03, tau=0.008)
            at += rng.uniform(0.008, 0.02) * (1.0 - at * 7.0)
        add(o, F.tone(n, [(0, j(880)), (rise_to, j(1760)), (1.0, 1760)], (1, 0.3)) * k ** 2, 0.0, 0.14)
        return glue(o * np.clip((0.097 - t) / 0.006, 0, 1), 1.3)
    elif name == "react_burst_shatter":
        # ...then the crack: hard and heavy with a low thump under it, the big plates letting go, and glass
        # that goes on falling after the picture is over.
        b = 0.116
        add(o, F.crack(rng, n, 900, 7000, 0.012, 2.6), b, 1.3)
        lay(pool("ice_shatter/"), 1.2, b, pitch=j(0.62, 0.08), hp=190, length=0.55, tau=0.13)
        lay(pool("ice_shatter/"), 0.9, b + late(7), pitch=j(1.05, 0.12), hp=900, length=0.3, tau=0.07)
        lay(pool("wood_breaking", "wood_cracking", top=12), 0.9, b, pitch=j(0.72, 0.1), hp=240, length=0.3, tau=0.08)
        lay(pool("cannon_02", "bang_10", "bang_08"), 0.34, b, pitch=0.72, hp=100, lp=2600, length=0.3, tau=0.06)
        add(o, F.particles(rng, n, b, 0.11, 90, 500, 3200, 0.001, 0.006, front=1.6), 0.0, 0.55)   # the crunch
        add(o, F.thump(n, j(160), j(52), 0.07, 0.018, 1.5), b, 0.42)
        lay(punches(lo=(0.45, 1.0), cen=(200, 2100)), 0.35, b, pitch=0.62, hp=90, tau=0.08)
        # The plates: a few big pieces landing and skating.
        for i in range(int(rng.integers(3, 5))):
            lay(pool("ice_shatter/"), rng.uniform(0.4, 0.55), b + 0.2 + 0.11 * i + late(60), pitch=j(0.82, 0.18), hp=450, length=0.2, tau=0.05)
        rush(0.5, 5200, 1400, 0.12, b + 0.03, 0.22, 0.7, 0.03)
        # The glass rain: a thick shimmer of small shards, single bright drops through it, the last near 1.8 s.
        add(o, F.particles(rng, n, b + 0.05, 1.5, 300, 2600, 9500, 0.002, 0.016, front=1.9), 0.0, 0.34)
        for i in range(52):
            u = (i + rng.uniform(0, 1)) / 52
            at = b + 0.07 + 1.6 * u ** 1.6
            g = (1.0 - 0.75 * u) * rng.uniform(0.35, 1.0)
            if i % 3 == 0:
                lay(pool("ice_shatter/"), 0.55 * g, at, pitch=j(1.9, 0.3), hp=2200, length=0.07, tau=0.02)
            else:
                add(o, F.glass(rng, int(0.3 * SR), rng.uniform(2300, 6800), rng.uniform(0.012, 0.05), 0.8, 0.001), at, 0.32 * g)
        fade_t = F.tt(n)
        return glue(peak_mid(snap(lean(o, 0.45), 0.5), 900, 3.0), 1.7) * np.clip((2.35 - fade_t) / 0.4, 0, 1)
    elif name == "react_conduct":
        # Step 569: the leader feeling its way down: a few dry ticks and a thin sizzle climbing, nothing under it.
        t = F.tt(n)
        k = np.clip(t / 0.08, 0, 1)
        add(o, F.norm(F.svf(F.white(rng, n), 3200 + 5200 * k, 6.0) * F.sputter(rng, n, 140, 0.8)) * k ** 1.5, 0.0, 0.8)
        for i, at in enumerate((0.004, 0.031, 0.05, 0.063, 0.072)):
            add(o, F.click(rng, int(0.02 * SR), 3500, 0.0008), at + late(4), 0.35 + 0.1 * i)
        return glue(o * np.clip((0.084 - t) / 0.006, 0, 1), 1.2)
    elif name == "react_burst_conduct":
        # ...the strike from above: the sharpest crack in the game, the sky splitting, then thunder rolling away and the
        # ground still buzzing.
        b = 0.082
        add(o, F.crack(rng, n, 1800, 11000, 0.006, 3.2), b, 1.4)
        add(o, F.crack(rng, n, 600, 5200, 0.022, 2.4), b + 0.006, 1.0)
        lay(pool("shot_01", "shot_02", "shot_03"), 0.9, b, pitch=1.25, hp=900, length=0.25, tau=0.04)
        lay(pool("bang_07", "bang_02", "cannon_02"), 0.75, b + 0.012, pitch=0.8, hp=80, length=0.8, tau=0.16)
        add(o, F.thump(n, j(150), j(40), 0.2, 0.025, 2.4), b, 0.55)
        m = int(1.9 * SR)
        t = F.tt(m)
        roll = np.clip(1 + 0.9 * F.norm(F.lp(F.white(rng, m), 9, 2)), 0.1, None)
        add(o, F.norm(F.svf(F.pink(rng, m), 120 + 900 * np.exp(-t / 0.35), 0.8, "low") * np.clip(t / 0.07, 0, 1) * np.exp(-t / 0.55) * roll), b + 0.05, 0.75)
        h = int(0.55 * SR)
        th = F.tt(h)
        buzz = np.sign(np.sin(2 * np.pi * j(98, 0.04) * th)) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 47 * th)))
        add(o, F.norm(F.svf(buzz * F.sputter(rng, h, 60, 0.85), 1500, 1.4) * F.env(h, 0.02, 0.17)), b + 0.03, 0.34)
        spit(9, b + 0.02, b + 0.5, 0.35, 1.35, 1500)
        fade_t = F.tt(n)
        return glue(peak_mid(snap(lean(o, 0.4), 0.6), 1400, 3.0), 1.8) * np.clip((2.3 - fade_t) / 0.5, 0, 1)
    elif name == "conduct_zap":
        # The current climbing one more enemy. Played once for each, a step higher every time.
        add(o, F.crack(rng, n, 1500, 8000, 0.005, 2.4), 0.0, 0.8)
        m = int(0.24 * SR)
        add(o, F.zing(rng, m, j(3300, 0.08), j(520, 0.08), 0.045, 0.05), 0.004, 0.75)
        buzz = np.sign(np.sin(2 * np.pi * j(196, 0.04) * F.tt(m)))
        add(o, F.norm(F.svf(buzz * F.sputter(rng, m, 110, 0.9), 2200, 1.6) * F.env(m, 0.004, 0.055)), 0.008, 0.5)
        spit(3, 0.01, 0.12, 0.5, 1.4, 1600)
        lay(punches(lo=(0.4, 0.9), cen=(400, 2100)), 0.25, pitch=1.1, hp=160, tau=0.03)
        return glue(o * np.clip((0.3 - F.tt(n)) / 0.08, 0, 1), 1.6)
    elif name == "react_blight":
        # Step 569: the body swelling: skin creaking tight and wet bubbles climbing, faster and higher, cut off by the pop.
        t = F.tt(n)
        k = np.clip(t / 0.16, 0, 1)
        stretch = np.maximum(np.sin(2 * np.pi * np.cumsum(j(38, 0.1) + j(190, 0.1) * k ** 2) / SR), 0.0) ** 8
        add(o, F.norm(F.svf(stretch * (0.6 + 0.4 * F.norm(F.lp(F.white(rng, n), 600, 1))), 420 + 900 * k, 4.0)) * k ** 0.8, 0.0, 0.9)
        for i in range(11):
            u = (i + rng.uniform(0, 0.8)) / 11
            m = int(0.05 * SR)
            f0 = 240 + 900 * u ** 1.5
            add(o, F.tone(m, [(0, j(f0, 0.1)), (0.05, f0 * 1.9)], (1, 0.25)) * F.env(m, 0.004, 0.014), 0.15 * np.sqrt(u), 0.2 + 0.4 * u)
        lay(pool("wet_squish/", dur=(0.1, 1), top=14), 0.6, 0.0, pitch=0.9, hp=250, length=0.18, tau=0.07)
        return glue(o * np.clip((0.166 - t) / 0.012, 0, 1), 1.3)
    elif name == "react_burst_blight":
        # ...and it goes up: no crack at all, a soft huge "whoomph", a fireball rolling over and over, embers fizzing out.
        b = 0.162
        lay(punches(lo=(0.45, 1.0)), 0.7, b, pitch=0.5, hp=65, tau=0.18)
        lay(pool("wet_squish/", "wet_towel/", dur=(0.1, 1), top=14), 0.55, b, pitch=0.62, hp=160, length=0.45, tau=0.11)
        lay(pool("flare/"), 0.9, b, pitch=j(0.5, 0.06), hp=120, length=1.4, tau=0.4)
        lay(pool("cannon_04", "bang_09", "cannon_01"), 0.4, b + 0.01, pitch=0.6, hp=60, lp=1100, length=0.9, tau=0.22)
        m = int(2.2 * SR)
        t = F.tt(m)
        turn = 1 + 0.55 * np.sin(2 * np.pi * np.cumsum(7.5 * np.exp(-t / 1.4) + 2.0) / SR) * np.clip((t - 0.08) / 0.2, 0, 1)
        add(o, F.norm(F.svf(F.pink(rng, m), 170 + 1500 * np.exp(-t / 0.3), 0.9, "low") * np.clip(t / 0.05, 0, 1) * np.exp(-np.maximum(t - 0.15, 0) / 0.55) * turn), b, 1.0)
        add(o, F.thump(n, j(88), j(36), 0.34, 0.08, 1.8), b, 0.45)
        add(o, F.bubbles(rng, n, b + 0.1, 0.9, 26, 180, 800), 0.0, 0.32)
        for i in range(30):
            u = rng.uniform(0, 1)
            lay(pool("fw_02", "fw_loop", cen=(1000, 9000), dur=(0.02, 0.4)), rng.uniform(0.08, 0.32) * (1.0 - 0.7 * u), b + 0.25 + 1.7 * u,
                pitch=j(0.75, 0.25), hp=1100, tau=0.012, length=0.05)
        fade_t = F.tt(n)
        return glue(peak_mid(lean(o, 0.62), 330, 4.0), 1.8) * np.clip((2.55 - fade_t) / 0.5, 0, 1)
    elif name == "react_sunder":
        # Step 569: the blade falling: a heavy rush of air coming down fast, gone as it lands.
        t = F.tt(n)
        k = np.clip(t / 0.09, 0, 1)
        add(o, F.norm(F.svf(F.pink(rng, n), 2600 * (1.0 - 0.75 * k) + 200, 1.3)) * k ** 2.0, 0.0, 1.0)
        lay(pool("Axe Swing", "Sabre Swing"), 0.8, 0.0, pitch=0.62, hp=160, length=0.16, tau=0.1)
        return glue(o * np.clip((0.096 - t) / 0.008, 0, 1), 1.3)
    elif name == "react_burst_sunder":
        # ...the cleave: iron biting through into rock, the ground grinding open, and armour plates coming down one by one.
        b = 0.092
        add(o, F.crack(rng, n, 500, 4200, 0.014, 2.6), b, 1.0)
        lay(pool("metal_slam", "metal_sheet_0"), 1.0, b, pitch=j(0.55, 0.05), hp=140, length=0.6, tau=0.12)
        lay(pool("shield_blocks/"), 0.7, b, pitch=0.6, hp=150, tau=0.08)
        lay(pool("wood_slam", "cannon_04"), 1.0, b, pitch=0.5, hp=60, length=0.6, tau=0.13)
        lay(punches(lo=(0.45, 1.0), cen=(200, 1700)), 0.7, b, pitch=0.55, hp=70, tau=0.15)
        add(o, F.thump(n, j(130), j(38), 0.22, 0.03, 2.4), b, 0.6)
        m = int(0.6 * SR)
        t = F.tt(m)
        grind = np.clip(1 + 0.8 * F.norm(F.lp(F.white(rng, m), 45, 2)), 0.05, None)
        add(o, F.norm(F.svf(F.pink(rng, m), 260 + 700 * np.exp(-t / 0.15), 1.1) * np.clip(t / 0.02, 0, 1) * np.exp(-t / 0.17) * grind), b + 0.02, 0.85)
        add(o, F.particles(rng, n, b + 0.02, 0.55, 90, 250, 1900, 0.002, 0.01, front=1.6), 0.0, 0.55)
        for i in range(int(rng.integers(3, 5))):
            lay(pool("wood_cracking", "wood_breaking", top=14), rng.uniform(0.3, 0.55), b + 0.03 + 0.07 * i + late(25), pitch=j(0.55, 0.1), hp=130, length=0.22, tau=0.06)
        # The plates landing and bouncing once, not quite in step.
        for i, at in enumerate((0.52, 0.6, 0.71, 0.78, 0.93)):
            at = b + at + late(45)
            f = j(rng.uniform(520, 930), 0.04)
            g = 0.5 - 0.04 * i
            add(o, F.modal(rng, int(0.4 * SR), f, [1.0, 1.51, 2.37, 3.9], [0.07, 0.05, 0.03, 0.015], [1, 0.7, 0.45, 0.25], beat=0.004), at, g * 0.75)
            lay(pool("metal_hit", "metal_falling_01", "metal_sheet_0", top=18), g * 0.7, at, pitch=j(0.9, 0.2), hp=350, length=0.16, tau=0.04)
            add(o, F.click(rng, int(0.02 * SR), 2500, 0.001), at + j(0.16, 0.2), g * 0.35)
        fade_t = F.tt(n)
        return glue(peak_mid(snap(lean(o, 0.55), 0.6), 620, 3.5), 1.9) * np.clip((1.9 - fade_t) / 0.4, 0, 1)
    elif name == "react_arc_bleed":
        # Step 569: the first of three cuts ("ta"), on the picture's beat at 0.06 s.
        b = 0.052
        lay(pool("Katana Swing", "Sabre Swing"), 0.75, max(b - 0.035, 0.0), pitch=1.5, hp=800, length=0.12, tau=0.05)
        lay(blade((3500, 9000)), 0.5, b, pitch=1.2, hp=1800, length=0.2, tau=0.04)
        lay(pool("splatter/", "wet_squish/", dur=(0.05, 1), top=14), 0.75, b, pitch=1.15, hp=400, length=0.16, tau=0.04)
        add(o, F.ring(rng, int(0.3 * SR), j(2093, 0.004), 0.05), b, 0.22)
    elif name == "react_burst_arc_bleed":
        # ...the second ("ta") and the third ("TAH"), 0.17 s and 0.28 s: each lower and heavier, the last ringing.
        for k, (at, f) in enumerate(((0.162, 2349.0), (0.272, 1568.0))):
            last = k == 1
            lay(pool("Katana Swing", "Sabre Swing", "Seax Swing"), 0.9 if last else 0.6, at - 0.04, pitch=1.0 if last else 1.35, hp=500, length=0.16, tau=0.07)
            lay(blade((2500, 9000)), 0.65 if last else 0.45, at, pitch=0.9 if last else 1.25, hp=1400, length=0.35, tau=0.1 if last else 0.04)
            lay(pool("splatter/", "wet_towel/", dur=(0.05, 1), top=14), 1.0 if last else 0.6, at, pitch=0.75 if last else 1.05, hp=220, length=0.3, tau=0.08 if last else 0.04)
            add(o, F.ring(rng, int(0.7 * SR), j(f, 0.004), 0.17 if last else 0.05), at, 0.34 if last else 0.22)
            if last:
                add(o, F.crack(rng, n, 1400, 7000, 0.007, 2.2), at, 0.55)
                lay(punches(lo=(0.4, 0.9), cen=(400, 2100)), 0.9, at, pitch=0.75, hp=90, tau=0.1)
                add(o, F.thump(n, j(190), j(70), 0.07, 0.015, 1.8), at, 0.35)
    elif name == "arc_bleed_leap":
        # A slash landing on the next one: a whistle in, the cut, one clear note. The note climbs a tone each leap (the game
        # pitches it), so the chain is a run you can count.
        lay(pool("Katana Swing", "Sabre Swing", "Seax Swing"), 0.6, 0.0, pitch=1.45, hp=900, length=0.08, tau=0.05)
        lay(blade((3000, 9000)), 0.5, 0.012, pitch=1.15, hp=1600, length=0.18, tau=0.045)
        lay(pool("splatter/", "wet_squish/", dur=(0.05, 1), top=14), 0.8, 0.012, pitch=1.05, hp=350, length=0.14, tau=0.035)
        add(o, F.ring(rng, int(0.35 * SR), j(1760.0, 0.003), 0.08), 0.012, 0.42)
        lay(punches(lo=(0.4, 0.9), cen=(400, 2100)), 0.45, 0.012, pitch=1.0, hp=140, tau=0.04)
        return glue(snap(o * np.clip((0.34 - F.tt(n)) / 0.1, 0, 1), 0.6), 1.5)
    elif name == "react_overload":
        # Step 569: everything dragged inward: a rush of air played backwards and a whine winding up, then nothing.
        t = F.tt(n)
        k = np.clip(t / 0.142, 0, 1)
        add(o, F.norm(F.svf(F.pink(rng, n), 250 + 2600 * k ** 2, 1.1)) * k ** 3, 0.0, 0.8)
        whine = np.sin(2 * np.pi * np.cumsum(j(220, 0.05) + j(1900, 0.08) * k ** 2.2) / SR)
        whine = whine + 0.4 * np.sign(whine) * np.sin(2 * np.pi * 63 * t)
        add(o, F.norm(whine) * k ** 2, 0.0, 0.5)
        for i in range(7):   # bits dragged in, closer and closer together
            at = 0.135 * np.sqrt((i + 1) / 7.5)
            lay(pool("metal_falling_01", "misc_12", "misc_14", top=16), 0.1 + 0.04 * i, at, pitch=j(1.4, 0.2), hp=1500, length=0.03, tau=0.008)
        return glue(o * np.clip((0.146 - t) / 0.006, 0, 1), 1.4)
    elif name == "react_burst_overload":
        # ...and out: a deep blast with a clang of blown iron, then the sparks skipping across the floor, each skip
        # quicker and quieter than the last, like dropped beads.
        b = 0.152
        add(o, F.crack(rng, n, 700, 6000, 0.012, 2.8), b, 0.9)
        lay(pool("cannon_01", "cannon_04", "bang_01", "bang_09"), 1.0, b, pitch=0.68, hp=60, length=1.0, tau=0.2)
        lay(pool("metal_sheet_0", "metal_slam"), 0.55, b + 0.012, pitch=0.62, hp=220, length=0.6, tau=0.14)
        lay(punches(lo=(0.45, 1.0)), 0.7, b, pitch=0.55, hp=70, tau=0.15)
        add(o, F.thump(n, j(140), j(34), 0.3, 0.035, 2.4), b, 0.6)
        add(o, F.zing(rng, int(0.4 * SR), j(2900), j(260), 0.09, 0.09), b, 0.4)
        rush(0.7, 4200, 700, 0.14, b, 0.4, 0.8, 0.008)
        for series in range(int(rng.integers(5, 7))):
            at = b + rng.uniform(0.14, 0.34)
            gap = rng.uniform(0.14, 0.23)
            g = rng.uniform(0.35, 0.6)
            f = rng.uniform(2600, 6200)
            while gap > 0.02 and at < 1.9:
                add(o, F.glass(rng, int(0.12 * SR), f * rng.uniform(0.96, 1.04), 0.012, 0.9, 0.0005), at, g * 0.6)
                add(o, F.click(rng, int(0.02 * SR), 4000, 0.0008), at, g * 0.7)
                at += gap
                gap *= 0.62
                g *= 0.72
        spit(8, b + 0.1, 0.9, 0.25, 1.1, 1500)
        fade_t = F.tt(n)
        return glue(peak_mid(snap(lean(o, 0.6), 0.5), 480, 4.0), 2.0) * np.clip((2.1 - fade_t) / 0.4, 0, 1)
    elif name == "react_cauterize":
        # Step 599: the iron drawn across: a sizzle that catches, climbs and thickens for the whole 0.26 s, spitting fat.
        t = F.tt(n)
        k = np.clip(t / 0.26, 0, 1)
        fry = 0.35 + 0.65 * np.abs(F.norm(F.lp(F.white(rng, n), 90, 1)))
        add(o, F.norm(F.svf(pink(n), 2400 + 2600 * k, 0.8) * fry) * np.clip(t / 0.02, 0, 1) * (0.4 + 0.6 * k), 0.0, 1.0)
        add(o, F.crackles(rng, n, 0.01, 0.24, 11, 0.8, 2200), 0.0, 0.5)
        lay(pool("flare/"), 0.6, 0.0, pitch=j(1.25, 0.08), hp=700, length=0.28, tau=0.2)
        spit(9, 0.0, 0.24, 0.5, 1.3, 1500)
        return glue(o * np.clip((0.266 - t) / 0.01, 0, 1), 1.4)
    elif name == "react_burst_cauterize":
        # ...it clamps: a flat, dry clap of hot iron with no ring in it, then steam letting go in one long falling breath.
        b = 0.26
        lay(pool("metal_slam", "metal_hit"), 0.6, b, pitch=j(0.7, 0.06), hp=180, length=0.2, tau=0.045)
        lay(punches(lo=(0.4, 1.0), cen=(200, 1800)), 0.95, b, pitch=0.72, hp=80, tau=0.09)
        lay(pool("wet_towel/", dur=(0.05, 1), top=14), 0.6, b, pitch=0.8, hp=250, length=0.2, tau=0.05)
        add(o, F.crack(rng, n, 700, 3800, 0.008, 2.2), b, 0.6)
        add(o, F.thump(n, j(150), j(58), 0.1, 0.02, 2.0), b, 0.45)
        m = int(1.6 * SR)
        t = F.tt(m)
        add(o, F.norm(F.svf(pink(m), 1500 + 5200 * np.exp(-t / 0.4), 0.7) * np.clip(t / 0.03, 0, 1) * np.exp(-t / 0.42)
                      * (0.8 + 0.2 * F.norm(F.lp(F.white(rng, m), 14, 1)))), b + 0.02, 0.62)
        add(o, F.crackles(rng, n, b + 0.15, 1.1, 12, 1.5, 2400), 0.0, 0.2)
        return glue(peak_mid(snap(lean(o, 0.5), 0.5), 900, 3.0), 1.7) * np.clip((2.0 - F.tt(n)) / 0.5, 0, 1)
    elif name == "react_septic":
        # Step 599: the wound's two heartbeats, lub and DUB, on the picture's beats (0 and 0.15 s), wet round the edges.
        for i, at in enumerate((0.004, 0.15)):
            g = (0.65, 1.0)[i]
            add(o, F.thump(n, j((300, 240)[i]), j((150, 118)[i]), 0.05, 0.02, 3.2), at, 0.5 * g)
            lay(pool("wet_squish/", dur=(0.05, 1), top=14), 0.85 * g, at, pitch=j((0.95, 0.7)[i], 0.06), hp=240, length=0.16, tau=0.055)
            lay(punches(lo=(0.4, 1.0), cen=(200, 1800)), 0.6 * g, at, pitch=0.7, hp=130, lp=1600, tau=0.05)
        add(o, F.bubbles(rng, n, 0.05, 0.24, 8, 260, 700), 0.0, 0.25)
        return glue(peak_mid(lean(o, 0.7), 480, 4.0) * np.clip((0.33 - F.tt(n)) / 0.03, 0, 1), 1.6)
    elif name == "react_burst_septic":
        # ...it gives way: no crack and no bang, a heavy wet tear that slides down in pitch, two gobs landing at 0.66 s (the
        # picture's lob), then drips slowing to nothing.
        b = 0.32
        lay(pool("wet_towel/", dur=(0.1, 1.5), top=14), 1.0, b, pitch=j(0.55, 0.05), hp=90, length=0.7, tau=0.16)
        lay(pool("splatter/", dur=(0.05, 1.5), top=14), 1.0, b + 0.01, pitch=j(0.62, 0.06), hp=140, length=0.6, tau=0.15)
        lay(pool("wet_squish/", dur=(0.1, 1), top=14), 0.7, b + 0.05, pitch=0.5, hp=120, length=0.5, tau=0.13)
        add(o, F.thump(n, j(112), j(44), 0.15, 0.05, 2.0), b, 0.45)
        m = int(0.6 * SR)
        t = F.tt(m)
        glug = np.clip(1 + 0.9 * np.sin(2 * np.pi * np.cumsum(17 - 12 * np.clip(t / 0.5, 0, 1)) / SR), 0.05, None)
        add(o, F.norm(F.svf(pink(m), 240 + 760 * np.exp(-t / 0.14), 2.2) * glug * np.clip(t / 0.015, 0, 1) * np.exp(-t / 0.2)), b, 0.75)
        for i in range(2):
            at = 0.655 + 0.035 * i + late(8)
            lay(pool("splatter/", "wet_squish/", dur=(0.05, 1), top=14), 0.8 - 0.15 * i, at, pitch=j(0.9, 0.08), hp=220, length=0.22, tau=0.055)
        at, gap = 0.86, 0.09
        while at < 1.75:
            m = int(0.07 * SR)
            f = rng.uniform(380, 900)
            add(o, F.tone(m, [(0, f), (0.07, f * 1.7)], (1, 0.2)) * F.env(m, 0.003, 0.016), at, 0.3 * (1.9 - at))
            at += gap * rng.uniform(0.7, 1.3)
            gap *= 1.28
        return glue(peak_mid(lean(o, 0.55), 480, 3.5), 1.8) * np.clip((2.0 - F.tt(n)) / 0.4, 0, 1)
    elif name == "react_rupture":
        # Step 599: the held breath: air sucked in hard and stopped dead, 0.13 s, then nothing at all until the blow.
        t = F.tt(n)
        k = np.clip(t / 0.125, 0, 1)
        add(o, F.norm(F.svf(pink(n), 500 + 2100 * k ** 1.5, 1.6)) * k ** 2.2, 0.0, 1.0)
        add(o, F.norm(F.svf(pink(n), 1100 + 900 * k, 5.0)) * k ** 3, 0.0, 0.35)
        lay(pool("wood_cracking", top=12), 0.25, 0.03, pitch=1.3, hp=700, length=0.09, tau=0.04)
        return glue(o * np.clip((0.13 - t) / 0.006, 0, 1), 1.3)
    elif name == "react_burst_rupture":
        # ...one deep blow, the heaviest of the bleeds, and the blades fanning out over it: a whirr that spreads and drops, their
        # tips biting the ground together 0.1 s on, then a low hum of steel dying away.
        b = 0.15
        lay(punches(lo=(0.45, 1.0)), 1.0, b, pitch=0.5, hp=62, tau=0.16)
        lay(pool("cannon_04", "wood_slam"), 0.7, b, pitch=j(0.55, 0.05), hp=62, lp=2200, length=0.7, tau=0.15)
        lay(pool("splatter/", dur=(0.05, 1.5), top=14), 0.85, b, pitch=j(0.75, 0.06), hp=200, length=0.4, tau=0.09)
        add(o, F.crack(rng, n, 500, 3600, 0.012, 2.6), b, 0.8)
        add(o, F.thump(n, j(120), j(36), 0.26, 0.035, 2.4), b, 0.6)
        for i in range(5):
            lay(pool("Katana Swing", "Sabre Swing", "Seax Swing"), 0.42, b + 0.006 * i, pitch=j(0.8 + 0.07 * i, 0.03), hp=350, length=0.2, tau=0.08)
        for i in range(5):
            lay(blade((1800, 8000)), 0.34, b + 0.1 + late(16), pitch=j(0.85, 0.12), hp=900, length=0.2, tau=0.045)
        for f, g in ((293.66, 0.3), (440.0, 0.2), (698.46, 0.12)):   # D minor, as everything pitched is
            add(o, F.ring(rng, int(1.2 * SR), j(f, 0.004), 0.32), b + 0.1, g)
        add(o, F.particles(rng, n, b + 0.12, 0.6, 26, 700, 2600, 0.002, 0.008, front=1.5), 0.0, 0.25)
        return glue(peak_mid(snap(lean(o, 0.5), 0.6), 560, 3.0), 1.9) * np.clip((1.8 - F.tt(n)) / 0.5, 0, 1)
    elif name == "react_immolate":
        # Step 600: two sparks struck (0 and 0.07 s, the picture's), then the fuel catching: a short rising hiss, cut off.
        t = F.tt(n)
        for i, at in enumerate((0.003, 0.07)):
            g = (0.7, 1.0)[i]
            add(o, F.click(rng, int(0.03 * SR), 5200, 0.0012), at, 0.7 * g)
            lay(pool("metal_hit", "tools_03", top=12), 0.3 * g, at, pitch=j(1.9, 0.1), hp=1800, length=0.05, tau=0.012)
            spit(3, at, at + 0.03, 0.45 * g, 1.4, 1600)
        k = np.clip((t - 0.06) / 0.08, 0, 1)
        add(o, F.norm(F.svf(pink(n), 700 + 2600 * k, 1.1)) * k ** 1.5, 0.0, 0.8)
        return glue(o * np.clip((0.146 - t) / 0.006, 0, 1), 1.4)
    elif name == "react_burst_immolate":
        # ...the pillar: one deep whoomph, then a roar that climbs in pitch as long as it is fed (0.62 s), fluttering, and
        # thins out upward. Blight Flare's falls and rolls; this only goes up.
        b = 0.14
        lay(pool("cannon_04", "cannon_02"), 0.6, b, pitch=j(0.6, 0.05), hp=70, lp=1800, length=0.5, tau=0.12)
        lay(punches(lo=(0.45, 1.0)), 0.6, b, pitch=0.6, hp=80, tau=0.09)
        lay(pool("flare/"), 1.0, b, pitch=j(0.8, 0.06), hp=200, length=0.9, tau=0.3)
        add(o, F.thump(n, j(130), j(48), 0.16, 0.03, 2.0), b, 0.5)
        m = int(1.5 * SR)
        t = F.tt(m)
        up = np.clip(t / 0.75, 0, 1)
        shape = np.clip(t / 0.03, 0, 1) * np.where(t < 0.6, 1.0, np.exp(-(t - 0.6) / 0.17))
        lick = 0.7 + 0.3 * F.norm(F.lp(F.white(rng, m), 26, 1))
        add(o, F.norm(F.svf(pink(m), 260 + 1900 * up ** 1.4, 1.3) * shape * lick), b, 1.0)
        add(o, F.norm(F.svf(pink(m), 520 + 3600 * up ** 1.4, 3.0) * shape * up), b, 0.35)
        add(o, F.crackles(rng, n, b + 0.1, 1.2, 16, 1.2, 2400), 0.0, 0.32)
        return glue(peak_mid(snap(lean(o, 0.5), 0.4), 700, 2.5), 1.8) * np.clip((1.75 - F.tt(n)) / 0.5, 0, 1)
    elif name == "react_frostbite":
        # Step 600: frost creeping up: slow dry creaks and small ticks that come faster and faster, up to the snap at 0.3 s.
        t = F.tt(n)
        for i, at in enumerate((0.01, 0.12, 0.2, 0.255)):
            lay(pool("wood_cracking", top=12), 0.35 + 0.12 * i, at, pitch=j(1.45 + 0.12 * i, 0.06), hp=600, length=0.12, tau=0.045)
        for i in range(16):
            at = 0.29 * (1 - (1 - (i + rng.uniform(0, 1)) / 16) ** 2)
            lay(pool("ice_shatter/"), 0.3 + 0.25 * at / 0.29, at, pitch=j(1.15, 0.2), hp=900, length=0.05, tau=0.014)
        add(o, F.norm(F.svf(pink(n), 500 + 1000 * np.clip(t / 0.3, 0, 1), 5.0)) * np.clip(t / 0.28, 0, 1) ** 2, 0.0, 0.3)
        return glue(o * np.clip((0.306 - t) / 0.008, 0, 1), 1.5)
    elif name == "react_burst_frostbite":
        # ...shut: one hard, short snap with teeth in it, no glass rain. Then it holds: the ice straining, twice, and still.
        b = 0.3
        add(o, F.crack(rng, n, 700, 5200, 0.009, 2.8), b, 1.2)
        for i in range(3):   # the teeth meeting, not quite together
            lay(pool("ice_shatter/"), 0.95 - 0.15 * i, b + 0.007 * i + late(4), pitch=j(0.75 + 0.12 * i, 0.06), hp=260, length=0.22, tau=0.04)
        lay(pool("wood_slam", "wood_breaking"), 0.8, b, pitch=j(0.8, 0.06), hp=170, length=0.25, tau=0.055)
        lay(punches(lo=(0.4, 1.0), cen=(200, 2000)), 0.7, b, pitch=0.75, hp=100, tau=0.06)
        add(o, F.thump(n, j(170), j(74), 0.07, 0.015, 2.0), b, 0.45)
        for i, at in enumerate((0.3, 0.62)):
            lay(pool("wood_cracking", top=12), 0.4 - 0.12 * i, b + at + late(40), pitch=j(0.8 - 0.1 * i, 0.06), hp=280, length=0.32, tau=0.11)
            for _ in range(3):
                lay(pool("ice_shatter/"), 0.18, b + at + rng.uniform(0, 0.15), pitch=j(1.6, 0.2), hp=1600, length=0.05, tau=0.015)
        return glue(peak_mid(snap(lean(o, 0.5), 0.7), 850, 3.0), 1.8) * np.clip((1.6 - F.tt(n)) / 0.4, 0, 1)
    elif name == "react_exsanguinate":
        # Step 600: a short wet breath drawn in through the teeth, 0.12 s.
        t = F.tt(n)
        k = np.clip(t / 0.115, 0, 1)
        add(o, F.norm(F.svf(pink(n), 2600 - 1500 * k, 2.2)) * np.sin(np.pi * np.clip(k * 0.62, 0, 1)) ** 1.5, 0.0, 1.0)
        lay(pool("wet_squish/", dur=(0.05, 1), top=14), 0.55, 0.045, pitch=j(1.4, 0.08), hp=500, length=0.08, tau=0.03)
        return glue(o * np.clip((0.126 - t) / 0.008, 0, 1), 1.3)
    elif name == "react_burst_exsanguinate":
        # ...pulled free: a wet rip, then the stream, rushing up in pitch toward you, and at 0.44 s it lands soft and warm: a
        # low pulse and a D minor chord that opens instead of ringing.
        b, d = 0.12, 0.44
        lay(pool("wet_towel/", dur=(0.05, 1.5), top=14), 0.85, b, pitch=j(0.95, 0.06), hp=220, length=0.25, tau=0.06)
        lay(pool("splatter/", dur=(0.05, 1.5), top=14), 0.6, b, pitch=j(1.0, 0.06), hp=260, length=0.25, tau=0.06)
        lay(punches(lo=(0.4, 1.0), cen=(200, 1800)), 0.5, b, pitch=0.8, hp=120, tau=0.05)
        m = int(0.42 * SR)
        t = F.tt(m)
        k = np.clip(t / (d - b), 0, 1)
        flow = k ** 0.8 * np.where(t < d - b, 1.0, np.exp(-(t - d + b) / 0.03))
        glug = 1 + 0.55 * np.sin(2 * np.pi * np.cumsum(13 + 20 * k) / SR)
        add(o, F.norm(F.svf(pink(m), 420 + 1700 * k ** 1.6, 2.6) * flow * glug), b, 0.8)
        add(o, F.bubbles(rng, n, b + 0.03, 0.28, 14, 500, 1300), 0.0, 0.3)
        add(o, F.thump(n, j(150), j(82), 0.13, 0.03, 1.6), d, 0.6)
        m = int(1.1 * SR)
        t = F.tt(m)
        for f, g in ((293.66, 0.34), (349.23, 0.24), (440.0, 0.26), (587.33, 0.12)):
            add(o, F.tone(m, [(0, j(f, 0.003)), (1.1, f)], (1, 0.25, 0.08)) * np.clip(t / 0.05, 0, 1) * np.exp(-t / 0.3), d, g)
        return glue(peak_mid(lean(o, 0.5), 600, 2.0), 1.6) * np.clip((1.5 - F.tt(n)) / 0.5, 0, 1)
    elif name == "react_slag":
        # Step 605: metal coming to the boil: thick low bubbles crowding together over a dull sizzle, 0.2 s.
        t = F.tt(n)
        k = np.clip(t / 0.2, 0, 1)
        add(o, F.bubbles(rng, n, 0.0, 0.19, 13, 260, 620), 0.0, 0.9)
        lay(pool("wet_squish/", dur=(0.05, 1), top=14), 0.6, 0.06, pitch=j(0.65, 0.06), hp=180, length=0.14, tau=0.06)
        add(o, F.norm(F.svf(pink(n), 700 + 500 * k, 1.0) * F.sputter(rng, n, 60, 0.7)) * k ** 1.2, 0.0, 0.6)
        return glue(o * np.clip((0.206 - t) / 0.008, 0, 1), 1.5)
    elif name == "react_burst_slag":
        # ...it pours: one heavy, low glop with no crack in it, a thick flow that slows as it creeps out (0.42 s), then the
        # crust ticking as it cools, slower and slower.
        b = 0.2
        lay(pool("wet_squish/", dur=(0.1, 1), top=14), 1.0, b, pitch=j(0.42, 0.05), hp=90, length=0.6, tau=0.14)
        lay(pool("wet_towel/", dur=(0.1, 1.5), top=14), 0.9, b + 0.01, pitch=j(0.45, 0.05), hp=90, length=0.6, tau=0.13)
        lay(punches(lo=(0.45, 1.0)), 0.6, b, pitch=0.5, hp=75, tau=0.09)
        add(o, F.thump(n, j(125), j(50), 0.16, 0.04, 2.0), b, 0.5)
        m = int(1.0 * SR)
        t = F.tt(m)
        glug = np.clip(1 + 0.8 * np.sin(2 * np.pi * np.cumsum(11 - 7 * np.clip(t / 0.7, 0, 1)) / SR), 0.08, None)
        add(o, F.norm(F.svf(pink(m), 300 + 420 * np.exp(-t / 0.3), 1.8) * glug * np.clip(t / 0.03, 0, 1) * np.exp(-t / 0.28)), b, 0.8)
        add(o, F.bubbles(rng, n, b + 0.08, 0.6, 14, 220, 560), 0.0, 0.45)
        at, gap = b + 0.55, 0.05
        while at < 1.75:
            lay(pool("metal_hit", "tools_03", top=12), 0.16, at, pitch=j(1.5, 0.25), hp=1200, length=0.05, tau=0.012)
            at += gap * rng.uniform(0.7, 1.3)
            gap *= 1.3
        return glue(peak_mid(lean(o, 0.55), 430, 3.0), 1.8) * np.clip((1.95 - F.tt(n)) / 0.4, 0, 1)
    elif name == "react_black_ice":
        # Step 605: a slick forming: a thin, tight squeal of ice taking the strain, 0.16 s.
        t = F.tt(n)
        k = np.clip(t / 0.155, 0, 1)
        add(o, F.norm(F.svf(F.white(rng, n), 1500 - 500 * k, 12.0)) * np.sin(np.pi * np.clip(k * 0.7, 0, 1)), 0.0, 0.7)
        for i in range(5):
            lay(pool("ice_shatter/"), 0.4, 0.14 * i / 5 + late(12), pitch=j(0.8, 0.15), hp=500, length=0.05, tau=0.014)
        return glue(o * np.clip((0.166 - t) / 0.008, 0, 1), 1.5)
    elif name == "react_burst_black_ice":
        # ...three seams running off across the floor: a dull crack, then a skitter of small dry clicks falling in pitch as it
        # goes, and a dark glassy knock where each arrives.
        b = 0.16
        lay(pool("ice_shatter/"), 0.9, b, pitch=j(0.5, 0.05), hp=170, lp=4200, length=0.3, tau=0.07)
        lay(pool("wood_slam", "wood_breaking"), 0.6, b, pitch=j(0.65, 0.06), hp=130, length=0.25, tau=0.06)
        add(o, F.crack(rng, n, 400, 2800, 0.009, 2.4), b, 0.7)
        add(o, F.thump(n, j(145), j(62), 0.08, 0.02, 2.0), b, 0.4)
        for run in range(3):
            end = b + 0.17 + 0.075 * run
            for i in range(11):
                u = i / 11
                lay(pool("ice_shatter/"), (0.5 - 0.2 * u) * 0.8, b + 0.02 + (end - b - 0.02) * u + late(8), pitch=j(1.5 - 0.65 * u, 0.12), hp=650, length=0.045, tau=0.012)
            lay(pool("ice_shatter/"), 0.6, end, pitch=j(0.58 - 0.05 * run, 0.04), hp=200, lp=3600, length=0.22, tau=0.05)
            add(o, F.glass(rng, int(0.6 * SR), j((349.23, 293.66, 220.0)[run], 0.004), 0.11, 0.35, 0.002), end, 0.4)
        return glue(peak_mid(snap(lean(o, 0.5), 0.5), 620, 3.0), 1.7) * np.clip((1.3 - F.tt(n)) / 0.4, 0, 1)
    elif name == "react_deep_freeze":
        # Step 605: the air going out of the place: a soft hush that closes downward, 0.18 s.
        t = F.tt(n)
        k = np.clip(t / 0.18, 0, 1)
        add(o, F.norm(F.svf(pink(n), 2800 * (1 - k) ** 1.5 + 380, 0.8)) * np.clip(t / 0.03, 0, 1) * (1 - 0.6 * k), 0.0, 1.0)
        return glue(o * np.clip((0.188 - t) / 0.02, 0, 1), 1.2)
    elif name == "react_burst_deep_freeze":
        # ...and then almost nothing: a soft weight settling, the bank rolling out low, and one glassy D left hanging in the
        # quiet. The softest blow of them all, on purpose.
        b = 0.18
        add(o, F.thump(n, j(120), j(58), 0.18, 0.05, 1.5), b, 0.7)
        lay(punches(lo=(0.45, 1.0)), 0.35, b, pitch=0.5, hp=70, lp=900, tau=0.08)
        m = int(0.8 * SR)
        t = F.tt(m)
        add(o, F.norm(F.svf(pink(m), 260 + 520 * np.exp(-t / 0.16), 0.9) * np.clip(t / 0.05, 0, 1) * np.exp(-t / 0.18)), b, 0.65)
        for f, g, tau in ((293.66, 0.55, 0.55), (587.33, 0.3, 0.4), (880.0, 0.1, 0.25), (146.83, 0.3, 0.5)):
            add(o, F.glass(rng, int(2.0 * SR), j(f, 0.002), tau, 0.3, 0.012), b + 0.05, g)
        add(o, F.particles(rng, n, b + 0.25, 1.0, 16, 2200, 4800, 0.004, 0.012, front=1.2), 0.0, 0.07)
        return glue(peak_mid(lean(o, 0.45), 520, 2.0), 1.3) * np.clip((2.2 - F.tt(n)) / 0.6, 0, 1)
    elif name == "react_brittle":
        # Step 606: one small, clear tink as the line runs across (0.05 s), then the held beat: next to nothing.
        t = F.tt(n)
        add(o, F.glass(rng, n, j(2793.8, 0.01), 0.07, 0.9, 0.001), 0.05, 0.8)
        add(o, F.click(rng, int(0.02 * SR), 6000, 0.0008), 0.05, 0.6)
        lay(pool("ice_shatter/"), 0.35, 0.052, pitch=j(1.9, 0.1), hp=2200, length=0.05, tau=0.014)
        for i in range(3):
            lay(pool("ice_shatter/"), 0.12, 0.12 + 0.03 * i, pitch=j(1.3, 0.1), hp=1200, length=0.03, tau=0.008)
        return glue(o * np.clip((0.226 - t) / 0.01, 0, 1), 1.3)
    elif name == "react_burst_brittle":
        # ...one hard, flat crack, the top half grinding down the cut, and two big plates landing (0.33 and 0.45 s on). Few
        # pieces: Shatter is the one that rains.
        b = 0.22
        add(o, F.crack(rng, n, 900, 6200, 0.008, 3.0), b, 1.2)
        lay(pool("ice_shatter/"), 1.0, b, pitch=j(0.68, 0.05), hp=220, length=0.3, tau=0.06)
        lay(pool("wood_breaking", "wood_cracking", top=12), 0.7, b, pitch=j(0.85, 0.06), hp=240, length=0.25, tau=0.05)
        lay(punches(lo=(0.4, 1.0), cen=(200, 2100)), 0.55, b, pitch=0.75, hp=100, tau=0.06)
        add(o, F.thump(n, j(165), j(64), 0.08, 0.016, 2.0), b, 0.45)
        m = int(0.3 * SR)
        t = F.tt(m)
        add(o, F.norm(F.svf(pink(m), 1900 - 900 * t / 0.3, 2.5) * F.sputter(rng, m, 70, 0.2)) * np.sin(np.pi * t / 0.3), b + 0.05, 0.4)
        for i, at in enumerate((0.33, 0.45)):
            lay(pool("ice_shatter/"), 0.85 - 0.2 * i, b + at + late(12), pitch=j(0.6 + 0.12 * i, 0.06), hp=230, length=0.28, tau=0.06)
            add(o, F.thump(n, j(150), j(80), 0.05, 0.015, 1.8), b + at, 0.25)
        add(o, F.particles(rng, n, b + 0.36, 0.5, 14, 2600, 6800, 0.003, 0.014, front=1.6), 0.0, 0.14)
        return glue(peak_mid(snap(lean(o, 0.5), 0.6), 900, 3.0), 1.8) * np.clip((1.3 - F.tt(n)) / 0.4, 0, 1)
    elif name == "react_neurotoxin":
        # Step 606: the sparks climbing in jerks, on the picture's uneven beats (0, 0.08, 0.12, 0.2 s), each a step higher.
        for i, at in enumerate((0.003, 0.08, 0.12, 0.2)):
            f = (520, 780, 1040, 1560)[i]
            add(o, F.zing(rng, int(0.05 * SR), j(f * 2.4), f, 0.006, 0.012, 95, 2.2), at, 0.45 + 0.12 * i)
            add(o, F.click(rng, int(0.02 * SR), 4200, 0.0009), at, 0.4)
            lay(pool("wet_squish/", dur=(0.05, 1), top=14), 0.3, at, pitch=j(1.6, 0.1), hp=700, length=0.04, tau=0.012)
        return glue(o * np.clip((0.244 - F.tt(n)) / 0.008, 0, 1), 1.4)
    elif name == "react_burst_neurotoxin":
        # ...it fires: a tight zap, three twitches of fine crackle (0, 0.17, 0.27 s: the picture's), each thinner than the
        # last, and a wet fizz under them going out.
        b = 0.24
        lay(punches(lo=(0.4, 1.0), cen=(200, 2000)), 0.6, b, pitch=0.85, hp=110, tau=0.05)
        lay(pool("wet_squish/", dur=(0.05, 1), top=14), 0.7, b, pitch=j(0.9, 0.08), hp=240, length=0.2, tau=0.05)
        add(o, F.crack(rng, n, 900, 5200, 0.007, 2.4), b, 0.7)
        add(o, F.thump(n, j(170), j(78), 0.07, 0.015, 2.0), b, 0.4)
        for i, at in enumerate((0.0, 0.17, 0.27)):
            g = (1.0, 0.7, 0.45)[i]
            m = int(0.13 * SR)
            t = F.tt(m)
            add(o, F.zing(rng, m, j(2600 - 300 * i), j(620 + 90 * i), 0.018, 0.045, 70 + 25 * i, 3.0), b + at, 0.6 * g)
            add(o, F.norm(F.svf(F.white(rng, m), 3000, 2.0) * F.sputter(rng, m, 190, 0.0)) * np.exp(-t / 0.035), b + at, 0.5 * g)
        m = int(0.7 * SR)
        t = F.tt(m)
        add(o, F.norm(F.svf(pink(m), 900 + 700 * np.exp(-t / 0.2), 1.6) * F.sputter(rng, m, 45, 0.15)) * np.exp(-t / 0.2), b + 0.04, 0.4)
        add(o, F.bubbles(rng, n, b + 0.1, 0.5, 10, 480, 1100), 0.0, 0.22)
        return glue(peak_mid(snap(lean(o, 0.5), 0.4), 900, 2.5), 1.7) * np.clip((1.2 - F.tt(n)) / 0.4, 0, 1)
    elif name == "react_short_out":
        # Step 606: two tries that fail: a rough low buzz catching, twice (0 and 0.1 s), the second weaker and lower.
        for i, at in enumerate((0.004, 0.1)):
            m = int((0.06, 0.075)[i] * SR)
            t = F.tt(m)
            f = (118, 98)[i]
            buzz = np.sign(np.sin(2 * np.pi * f * t)) * (0.6 + 0.4 * F.sputter(rng, m, 120, 0.1))
            add(o, F.norm(F.svf(buzz + 0.3 * F.white(rng, m), 1100 - 250 * i, 0.9)) * np.clip(t / 0.003, 0, 1) * np.clip((t[-1] - t) / 0.01, 0, 1), at, 0.9 - 0.25 * i)
            add(o, F.click(rng, int(0.02 * SR), 3800, 0.001), at, 0.4)
        return glue(o * np.clip((0.204 - F.tt(n)) / 0.008, 0, 1), 1.4)
    elif name == "react_burst_short_out":
        # ...the fuse goes: a dry pop, then all of it winding down, one long falling whine that slows to a tick and stops, and
        # a breath of smoke. The only reaction that ends lower and emptier than it began.
        b = 0.2
        lay(pool("bang_08", "bang_10", "shot_01"), 0.6, b, pitch=j(1.1, 0.06), hp=160, lp=5200, length=0.2, tau=0.035)
        lay(punches(lo=(0.45, 1.0)), 0.7, b, pitch=0.7, hp=90, tau=0.07)
        add(o, F.crack(rng, n, 600, 4200, 0.008, 2.4), b, 0.7)
        add(o, F.thump(n, j(140), j(54), 0.1, 0.02, 2.0), b, 0.5)
        m = int(0.85 * SR)
        t = F.tt(m)
        whine = F.tone(m, [(0, j(880, 0.03)), (0.2, 440), (0.5, 160), (0.85, 62)], (1, 0.5, 0.35, 0.2, 0.12), 0.012, 11)
        add(o, whine * np.clip(t / 0.02, 0, 1) * np.exp(-t / 0.34) * np.clip((0.85 - t) / 0.1, 0, 1), b + 0.02, 0.6)
        chug = np.clip(np.sin(2 * np.pi * np.cumsum(30 * np.exp(-t / 0.35) + 3) / SR), 0, 1) ** 2
        add(o, F.norm(F.svf(pink(m), 1300 * np.exp(-t / 0.4) + 260, 1.2) * chug) * np.exp(-t / 0.35), b + 0.02, 0.5)
        add(o, F.crackles(rng, n, b + 0.05, 0.6, 7, 1.5, 2200), 0.0, 0.25)
        m = int(0.8 * SR)
        t = F.tt(m)
        add(o, F.norm(F.svf(pink(m), 2400, 0.7)) * np.clip(t / 0.15, 0, 1) * np.exp(-t / 0.22), b + 0.35, 0.1)
        return glue(peak_mid(snap(lean(o, 0.5), 0.4), 620, 2.5), 1.7) * np.clip((1.6 - F.tt(n)) / 0.4, 0, 1)
    elif name == "react_lightning_rod":
        # Step 608: the rod stands up: a thin rising ring (0.1 s) that holds, charge ticking faster at its tip, then a held breath.
        m = int(0.215 * SR)
        t = F.tt(m)
        rise = F.tone(m, [(0, j(620, 0.03)), (0.1, 1480), (0.215, 1560)], (1, 0.35, 0.3, 0.1), 0.006, 30)
        add(o, rise * np.clip(t / 0.02, 0, 1) * (0.5 + 0.5 * F.sputter(rng, m, 60, 0.3)), 0.0, 0.4)
        lay(pool("shield_blocks/"), 0.3, 0.004, pitch=j(1.9, 0.1), hp=1500, length=0.06, tau=0.015)
        for at in (0.1, 0.13, 0.155, 0.175, 0.19, 0.2):
            add(o, F.click(rng, int(0.012 * SR), 5200, 0.0007), at, 0.5)
        return glue(o * np.clip((0.215 - F.tt(n)) / 0.006, 0, 1), 1.3)
    elif name == "react_burst_lightning_rod":
        # ...the bolt on the tip: a hard crack with the rod ringing under it, then two lighter ones, each lower, coming down
        # on the next two (0.17 and 0.29 s on: the picture's arches). Three strikes walking away; Conduct is one and a crawl.
        b = 0.22
        lay(pool("bang_08", "bang_10", "shot_01"), 0.7, b, pitch=j(1.0, 0.05), hp=140, lp=7000, length=0.25, tau=0.05)
        lay(punches(lo=(0.45, 1.0)), 0.6, b, pitch=0.75, hp=90, tau=0.07)
        add(o, F.crack(rng, n, 1000, 7000, 0.012, 3.0), b, 1.1)
        add(o, F.thump(n, j(150), j(56), 0.1, 0.02, 2.0), b, 0.5)
        lay(pool("shield_blocks/"), 0.35, b + 0.004, pitch=j(1.25, 0.06), hp=500, length=0.5, tau=0.14)
        for i, at in enumerate((0.0, 0.17, 0.29)):
            g = (1.0, 0.7, 0.5)[i]
            m = int(0.2 * SR)
            add(o, F.zing(rng, m, j(4200 - 700 * i), j(840 - 170 * i), 0.02, 0.05, 90, 2.6), b + at, 0.5 * g)
            if i:
                add(o, F.crack(rng, n, 800, 5200, 0.008, 2.6), b + at, 0.75 * g)
                add(o, F.thump(n, j(170 - 20 * i), j(74), 0.06, 0.015, 1.8), b + at, 0.3 * g)
                lay(punches(lo=(0.4, 1.0), cen=(200, 2100)), 0.4 * g, b + at, pitch=0.85, hp=110, tau=0.05)
        add(o, F.crackles(rng, n, b + 0.05, 0.6, 9, 1.4, 2600), 0.0, 0.25)
        m = int(0.9 * SR)
        t = F.tt(m)
        add(o, F.norm(F.svf(pink(m), 700 * np.exp(-t / 0.4) + 160, 0.8)) * np.clip(t / 0.03, 0, 1) * np.exp(-t / 0.26), b + 0.02, 0.4)
        return glue(peak_mid(snap(lean(o, 0.5), 0.6), 900, 2.5), 1.7) * np.clip((1.4 - F.tt(n)) / 0.4, 0, 1)
    elif name == "react_wither":
        # Step 608: three stalks creaking up, one after another, dry and small, each a little higher.
        for i, at in enumerate((0.004, 0.06, 0.12)):
            lay(pool("wood_squeak", top=20), 0.6, at, pitch=j(1.35 + 0.2 * i, 0.08), hp=350, lp=3800, length=0.13, tau=0.06)
            lay(pool("Arrow Fletching"), 0.4, at, pitch=j(0.8, 0.1), hp=500, lp=3800, length=0.12, tau=0.05)
        add(o, F.particles(rng, n, 0.01, 0.22, 16, 1400, 4200, 0.002, 0.007, front=0.8), 0.0, 0.2)
        return glue(o * np.clip((0.258 - F.tt(n)) / 0.03, 0, 1), 1.3)
    elif name == "react_burst_wither":
        # ...and they give: no blow, one long tired creak going down as they bow (0.55 s), three soft heads on the floor, and
        # dry leaves settling. The softest of all but Deep Freeze.
        b = 0.26
        lay(punches(lo=(0.45, 1.0)), 0.35, b, pitch=0.6, hp=80, lp=1400, tau=0.08)
        add(o, F.thump(n, j(120), j(58), 0.12, 0.03, 1.4), b, 0.35)
        lay(pool("wood_squeak", top=20), 0.6, b, pitch=j(0.62, 0.06), hp=170, length=0.55, tau=0.2)
        m = int(0.62 * SR)
        t = F.tt(m)
        sigh = F.tone(m, [(0, j(330, 0.03)), (0.25, 247), (0.62, 147)], (1, 0.6, 0.5, 0.25, 0.15), 0.012, 5)
        add(o, sigh * (0.45 + 0.55 * F.sputter(rng, m, 38, 0.1)) * np.sin(np.pi * np.clip(t / 0.62, 0, 1)) ** 0.7, b + 0.01, 0.4)
        add(o, F.norm(F.svf(pink(m), 1500 * np.exp(-t / 0.4) + 350, 1.0)) * np.sin(np.pi * t / 0.62), b + 0.01, 0.3)
        for i, at in enumerate((0.5, 0.56, 0.64)):
            lay(pool("wet_towel/", dur=(0.1, 1.5)), 0.4 - 0.07 * i, b + at + late(12), pitch=j(0.95 + 0.1 * i, 0.06), hp=180, length=0.14, tau=0.04)
            add(o, F.thump(n, j(180), j(96), 0.04, 0.012, 1.4), b + at, 0.2)
        for i in range(5):
            lay(pool("Arrow Fletching"), 0.2, b + 0.2 + 0.17 * i + late(30), pitch=j(1.2, 0.15), hp=800, length=0.16, tau=0.06)
        add(o, F.particles(rng, n, b + 0.15, 0.95, 46, 1500, 4800, 0.002, 0.009, front=1.1), 0.0, 0.22)
        return glue(peak_mid(lean(o, 0.5), 700, 2.0), 1.5) * np.clip((1.6 - F.tt(n)) / 0.5, 0, 1)
    elif name == "react_blister":
        # Step 608: three skins stretching, one over another (0, 0.07, 0.15 s: the picture's), each a rubbery rise.
        for i, at in enumerate((0.003, 0.07, 0.15)):
            m = int((0.297 - at) * SR)
            t = F.tt(m)
            u = t / t[-1]
            f = (250, 215, 180)[i]
            skin = F.tone(m, [(0, j(f, 0.03)), (t[-1] * 0.7, f * 1.7), (t[-1], f * 2.7)], (1, 0.5, 0.4, 0.2), 0.03, 24)
            add(o, skin * (0.4 + 0.6 * F.sputter(rng, m, 90, 0.2)) * np.clip(t / 0.015, 0, 1) * (0.35 + 0.65 * u), at, 0.3 + 0.08 * i)
            lay(pool("wet_squish/", dur=(0.05, 1), top=14), 0.4, at, pitch=j(1.2 - 0.12 * i, 0.08), hp=300, length=0.1, tau=0.035)
        return glue(o * np.clip((0.297 - F.tt(n)) / 0.006, 0, 1), 1.4)
    elif name == "react_burst_blister":
        # ...one round wet pop, then a run of little ones scattering outward (0.38 to 0.5 s on, thinning after).
        b = 0.3
        lay(pool("splatter/", "wet_squish/", dur=(0.05, 1)), 1.0, b, pitch=j(0.85, 0.06), hp=200, length=0.3, tau=0.08)
        lay(punches(lo=(0.4, 1.0), cen=(200, 2100)), 0.6, b, pitch=0.8, hp=100, tau=0.06)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.55, b + 0.003, pitch=j(1.05, 0.06), hp=300, length=0.2, tau=0.05)
        add(o, F.crack(rng, n, 700, 4200, 0.006, 2.0), b, 0.5)
        m = int(0.09 * SR)
        t = F.tt(m)
        add(o, np.sin(2 * np.pi * np.cumsum(j(260) + 620 * (t / 0.09) ** 0.6) / SR) * np.exp(-t / 0.02), b, 0.7)   # the "op" of the pop
        add(o, F.thump(n, j(155), j(66), 0.08, 0.018, 1.9), b, 0.4)
        for i, at in enumerate((0.37, 0.395, 0.42, 0.44, 0.465, 0.48, 0.505, 0.55, 0.62)):
            f = j(760 + 95 * (i * 5 % 7), 0.04)
            m = int(0.045 * SR)
            t = F.tt(m)
            g = 0.36 * (1.0 if i < 7 else 0.55)
            add(o, np.sin(2 * np.pi * np.cumsum(f * (1 + 1.1 * t / 0.045)) / SR) * np.exp(-t / 0.009) * np.clip(t / 0.001, 0, 1), b + at + late(8), g)
            add(o, F.click(rng, int(0.01 * SR), 3600, 0.0008), b + at, 0.16)
        for i in range(4):
            lay(pool("splatter/", dur=(0.05, 1.5)), 0.3 - 0.04 * i, b + 0.14 + 0.09 * i + late(20), pitch=j(1.3, 0.12), hp=500, length=0.12, tau=0.035)
        add(o, F.bubbles(rng, n, b + 0.25, 0.6, 12, 520, 1300), 0.0, 0.16)
        return glue(peak_mid(snap(lean(o, 0.5), 0.5), 850, 2.5), 1.7) * np.clip((1.35 - F.tt(n)) / 0.4, 0, 1)
    elif name == "plate_off":
        # A robot's plate knocked loose (RobotRules): what react_sunder was before step 569.
        lay(pool("metal_sheet_0", "metal_slam", "metal_hit"), 0.9, late(6), pitch=j(0.85, 0.1), hp=350, length=0.45, tau=0.1)
        lay(pool("shield_blocks/"), 0.7, late(6), pitch=0.8, hp=200, tau=0.06)
        lay(pool("wood_breaking", "wood_cracking", top=12), 0.6, 0.02, pitch=0.7, hp=350, length=0.3, tau=0.08)
        lay(pool("keys_0", "tools_03", "metal_falling_01", top=16), 0.2, j(0.2), pitch=1.3, hp=1800, length=0.12, tau=0.03)
    else:
        raise KeyError(name)
    return glue(snap(fade(o), 0.6), 1.6)


def deep(F, rng, name, o, j, add, lay):
    """The Deep: its lamps, falling stone and iron, the Drowned Gate, the Lode-Warden and the Wickgulper (step 496). Dark and close: the
    blow first, then the cave giving some of it back. The Warden is a throat and iron; the Gulper has no voice, only air and water."""
    n = len(o)
    K = kit(F, rng, o, j, add, lay)
    late, rise, fall, hump, glassy = K.late, K.rise, K.fall, K.hump, K.glassy
    snappy, drive, cave = 0.3, 1.6, 0.0

    def goo(at, g, pitch=0.8, length=0.35, tau=0.1):
        lay(pool("wet_squish/", "wet_towel/", dur=(0.08, 1), top=16), g, at, pitch=pitch, hp=110, length=length, tau=tau)

    def scrape(at, g, pitch=0.5, length=0.4, tau=0.17):
        lay(pool("Seax Sheath Slow", "Katana Sheath Slow", "Dagger Sheath Slow", dur=(0.2, 3)), g, at, pitch=pitch, hp=160, lp=5000, length=length, tau=tau)

    def groan(at, g, pitch=0.45, length=0.5, tau=0.22):
        lay(K.draw(), g, at, pitch=pitch, hp=110, length=length, tau=tau)

    def iron(at, g, pitch=0.6, tau=0.13):
        lay(pool("metal_slam", "metal_sheet_05", "metal_sheet_06", "metal_sheet_03"), g, at, pitch=pitch, hp=95, length=0.8, tau=tau)
        lay(pool("shield_blocks/", "metal_hit_03"), 0.7 * g, at, pitch=pitch * 1.1, hp=120, tau=0.08)

    def scraps(count, t0, t1, g, pitch=0.9):
        for _ in range(count):
            lay(pool("metal_falling_01", "metal_hit_0", "keys_0", "tools_0", top=16), g * rng.uniform(0.4, 1), rng.uniform(t0, t1), pitch=j(pitch, 0.25), hp=500, length=0.18, tau=0.05)

    def step(at, g, pitch=0.6):
        lay(pool("punches/", lo=(0.3, 0.95)), g, at, pitch=pitch, hp=80, tau=0.08)
        lay(K.stone(), 0.6 * g, at + late(8), pitch=pitch, hp=110, tau=0.05)

    def pipe(f, at, length, g, shape):
        m = int(length * SR)
        y = F.tone(m, [(0, f * 0.985), (min(0.15, length / 3), f), (length, f)], (1, 0.55, 0.45, 0.2, 0.16, 0.08), 0.004, 5)
        add(o, (F.norm(y) + 0.25 * F.norm(F.svf(K.pink(m), f * 3, 1.5))) * shape(m), at, g)

    if name == "hush_heart":
        for i in range(2):
            lay(pool("punches/", lo=(0.3, 0.98)), 0.9 - 0.3 * i, 0.01 + 0.2 * i, pitch=0.75 - 0.08 * i, hp=100, lp=900, tau=0.07)
            add(o, F.thump(int(0.3 * SR), 240 - 30 * i, 150 - 15 * i, 0.06, 0.02, 2.0), 0.01 + 0.2 * i, 0.6 - 0.15 * i)
        snappy = 0.0
    elif name == "glim_chirr":
        m = int(0.8 * SR)
        t = F.tt(m)
        k = t / 0.8
        ph = 2 * np.pi * np.cumsum(26 + 14 * k ** 2) / SR
        v = F.norm(F.peak(F.tone(m, [(0, 196), (0.6, 220), (0.8, 293.66)], [1 / h for h in range(1, 12)], 0.01, 6), 620, 9))
        add(o, v * np.clip(np.cos(ph), 0, 1) ** 2 * hump(0.6)(m), 0.0, 0.9)
        for i in range(12):
            lay(pool("wood_hit_0", cen=(400, 3600)), 0.14, 0.03 + 0.72 * i / 12 * j(1, 0.04), pitch=1.7, hp=600, tau=0.01)
        snappy, drive = 0.0, 1.2
    elif name == "glim_flare":
        for i in range(2):
            lay(pool("wood_hit_0", "shield_blocks/", cen=(400, 3000)), 0.6, late(6) + 0.09 * i, pitch=1.1 + 0.1 * i, hp=250, tau=0.04)
        lay(pool("flare/"), 0.6, 0.1, pitch=j(0.75, 0.08), hp=200, lp=5000, length=0.8, tau=0.24)
        K.pad(0.1, 1.2, (293.66, 440.0, 587.33), 0.5, fall(0.08, 0.35))
        for i, f in enumerate((587.33, 880.0, 1174.66)):
            glassy(f, 0.14 + 0.06 * i, 0.35, 0.45, 0.01)
        snappy, drive = 0.1, 1.2
    elif name == "deep_throw":
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.6, late(5), pitch=1.6, hp=500, tau=0.025)
        lay(pool("Spear Swing", "Dagger Swing"), 0.9, late(5), pitch=0.95, hp=250, length=0.3, tau=0.08)
        K.rush(0.0, 0.32, 400, 1300, 0.5, 0.05, 0.09)
    elif name == "seed_wake":
        goo(late(5), 0.6, 1.1, 0.2, 0.05)
        K.air(0.05, 0.9, 500, 1900, 0.3, hump(1.0))
        for i, f in enumerate((587.33, 880.0, 1174.66)):
            glassy(f, 0.12 + 0.13 * i, 0.5, 0.35, 0.012)
        snappy, drive = 0.1, 1.2
    elif name == "cap_fuse":
        lay(pool("metal_hit_03", "shield_blocks/", "metal_slam"), 0.8, late(5), pitch=0.95, hp=180, tau=0.05)
        K.air(0.05, 1.08, 2400, 4600, 0.6, rise(0.9), 1.0)
        for i in range(16):
            t = 0.08 + 1.0 * (i / 16) ** 0.75
            K.spit(1, t, t + 0.03, 0.35 + 0.02 * i, 1.0)
        snappy = 0.1
    elif name == "cap_blast":
        lay(pool("bang_01", "bang_09", "cannon_01", "cannon_04"), 1.0, late(4), pitch=0.8, hp=85, length=1.1, tau=0.2)
        lay(pool("shot_01", "shot_02", "shot_03"), 0.6, 0.0, pitch=0.75, hp=250, length=0.3, tau=0.05)
        for i in range(5):
            K.rock(0.12 + 0.13 * i * j(1, 0.3), 0.45 - 0.06 * i, j(0.6, 0.15))
        K.grit(0.1, 1.1, 90, 0.35)
        snappy, drive, cave = 0.5, 1.9, 0.4
    elif name == "marrow_hum":
        for i, f in enumerate((146.83, 130.81)):
            m = int(0.36 * SR)
            y = F.tone(m, [(0, f * 1.03), (0.08, f), (0.36, f * 0.97)], [1 / h ** 1.1 for h in range(1, 14)], 0.008, 5)
            add(o, F.norm(F.peak(F.peak(y, 290, 8), 950, 4)) * hump(0.6)(m), 0.02 + 0.36 * i, 0.9 - 0.15 * i)
        lay(pool("metal_spring", "wood_squeak"), 0.15, 0.5, pitch=0.7, hp=600, tau=0.05)
        snappy, drive = 0.0, 1.3
    elif name == "lamp_work":
        for i in range(5):
            lay(pool("Crossbow Set Nut", "lock_open", "tools_0", top=14), 0.55, late(5) + 0.085 * i, pitch=1.15, hp=400, tau=0.022)
        lay(pool("metal_close", "metal_open"), 0.8, 0.52, pitch=0.9, hp=220, tau=0.06)
        lay(pool("flare/"), 0.55, 0.68, pitch=0.75, hp=200, lp=4500, length=0.6, tau=0.18)
        for f, at in ((587.33, 0.76), (880.0, 0.84)):
            glassy(f, at, 0.45, 0.4, 0.015)
    elif name == "seam_break":
        lay(K.wood(), 0.9, late(4), pitch=0.75, hp=230, tau=0.05)
        K.rock(0.0, 0.7, 0.7)
        lay(pool("ice_shatter/"), 0.8, 0.005, pitch=0.9, hp=400, length=0.5, tau=0.12)
        add(o, F.modal(rng, n, j(784, 0.02), (1, 1.41, 2.27, 3.1), (0.3, 0.2, 0.12, 0.07), (0.6, 0.4, 0.25, 0.15)), 0.0, 0.4)
        K.shards(6, 0.1, 0.7, 0.35)
        snappy = 0.5
    elif name in ("crystal_groan", "roof_groan", "pipe_groan"):
        d = {"crystal_groan": 1.45, "roof_groan": 1.45, "pipe_groan": 1.25}[name]
        if name == "crystal_groan":
            m = int(d * SR)
            add(o, F.tone(m, [(0, 880), (d * 0.6, 932), (d, 1108)], (1, 0.3, 0.45, 0.12), 0.006, 8) * rise(1.4)(m), 0.0, 0.35)
            for i in range(9):
                t = d * (i / 9) ** 0.7
                lay(pool("ice_shatter/", "wood_cracking"), 0.25 + 0.04 * i, t + late(30), pitch=1.2, hp=900, length=0.08, tau=0.02)
        else:
            for i in range(4):
                groan(0.05 + d * 0.23 * i, 0.4 + 0.13 * i, 0.4 + 0.03 * i)
                scrape(0.02 + d * 0.23 * i, 0.3 + 0.1 * i, 0.42)
            if name == "pipe_groan":
                for i in range(12):
                    t = d * (i / 12) ** 0.7
                    lay(K.stone(), 0.25 + 0.03 * i, t, pitch=0.85 + 0.03 * i, hp=250, tau=0.025)
                pipe(110.0, 0.1, d - 0.1, 0.3, rise(1.4))
            else:
                K.rush(0.0, d, 230, 420, 0.5, 0.9, 0.4, 0.8, "low")
        K.grit(0.1, d - 0.1, 70, 0.4, 700, 4500, 0.6)
        snappy = 0.0
    elif name in ("crystal_crash", "rock_crash", "pipe_slam"):
        lay(K.boom(), 0.8, late(4), pitch=0.7, hp=90, length=0.6, tau=0.12)
        K.rock(0.0, 1.0, 0.5)
        lay(K.wood(), 0.6, 0.0, pitch=0.7, hp=260, tau=0.05)
        if name == "crystal_crash":
            lay(pool("ice_shatter/"), 1.0, 0.01, pitch=0.7, hp=320, length=0.9, tau=0.2)
            K.shards(10, 0.12, 1.0, 0.4, 1.2)
        elif name == "pipe_slam":
            for f in (110.0, 164.81, 220.0):
                pipe(f, 0.02, 0.9, 0.35, fall(0.01, 0.26))
            for i in range(4):
                lay(K.stone(), 0.25, rng.uniform(0.2, 0.8), pitch=j(0.9, 0.2), hp=250, tau=0.03)
        else:
            for i in range(5):
                lay(K.stone(), rng.uniform(0.2, 0.4), rng.uniform(0.1, 0.6), pitch=j(0.7, 0.2), hp=170, tau=0.04)
        K.grit(0.03, 0.7, 50, 0.35)
        snappy, cave = 0.5, 0.25
    elif name == "lamp_burst":
        lay(pool("ice_shatter/"), 1.0, late(4), pitch=0.65, hp=250, length=0.7, tau=0.15)
        lay(pool("bang_08", "bang_10", "cannon_02"), 0.6, 0.0, pitch=0.95, hp=110, tau=0.07)
        lay(pool("flare/"), 0.7, 0.02, pitch=0.7, hp=180, length=0.6, tau=0.15)
        K.shards(8, 0.12, 0.85, 0.35)
        snappy = 0.5
    elif name == "post_fall":
        for i in range(2):
            groan(0.04 + 0.22 * i, 0.6, 0.5 + 0.1 * i, 0.4, 0.16)
        for at, g in ((0.5, 1.0), (0.98, 0.5)):
            iron(at, g, 0.5, 0.17)
            K.rock(at, 0.5 * g, 0.55)
        K.bronze(j(110, 0.03), 0.5, 0.35, 0.5, 1.0, 0.1)
        scraps(5, 0.6, 1.4, 0.3)
        snappy, cave = 0.4, 0.25
    elif name == "iron_fly":
        lay(pool("metal_hit_0", "metal_sheet_04", "metal_sheet_01"), 0.8, late(5), pitch=0.85, hp=300, tau=0.05)
        lay(K.draw(), 0.5, 0.0, pitch=1.6, hp=600, length=0.15, tau=0.06)
        lay(pool("Axe Swing", "Sabre Swing"), 0.8, 0.12, pitch=0.7, hp=180, length=0.4, tau=0.11)
        K.rush(0.1, 0.45, 500, 1500, 0.5, 0.12, 0.12, 1.2)
    elif name == "lode_clang":
        iron(late(5), 1.0, 0.6, 0.1)
        K.rock(0.0, 0.4, 0.5)
        K.bronze(j(196, 0.03), 0.0, 0.4, 0.22, 0.97)
        scraps(2, 0.15, 0.5, 0.25)
        snappy, cave = 0.5, 0.25
    elif name == "lamp_roll":
        for at, g in ((late(4), 1.0), (0.3, 0.6), (0.52, 0.35)):
            lay(pool("metal_hit_0", "shield_blocks/", "metal_slam"), g, at, pitch=0.85, hp=160, tau=0.06)
            glassy(j(1174.66, 0.01), at, 0.25 * g, 0.25)
        m = int(0.7 * SR)
        add(o, F.norm(F.svf(K.pink(m), 700, 1.2)) * (0.5 + 0.5 * np.sin(2 * np.pi * 7 * F.tt(m))) * np.linspace(1, 0, m), 0.58, 0.35)
        for i in range(6):
            lay(pool("tools_0", "metal_hit_0", top=14), 0.2 - 0.025 * i, 0.6 + 0.11 * i, pitch=1.0, hp=500, tau=0.02)
        cave = 0.2
    elif name == "lode_hum":
        d = 5.05
        m = int(d * SR)
        t = F.tt(m)
        beat = 0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(2.0 + 7.0 * (t / d) ** 1.5) / SR)
        for f, g in ((73.42, 0.5), (110.3, 0.7), (147.4, 0.8)):
            y = F.tone(m, [(0, f), (d, f * 1.8)], (0.5, 1, 0.7, 0.4, 0.25, 0.12), 0.004, 3)
            add(o, F.norm(y) * beat * rise(0.9)(m), 0.0, g)
        K.air(0.0, d, 500, 2200, 0.3, rise(1.5), 2.0)
        for i in range(26):
            at = 0.2 + 4.7 * (i / 26) ** 0.75
            lay(pool("tools_0", "metal_hit_0", "keys_0", top=16), 0.1 + 0.012 * i, at + late(40), pitch=j(0.9, 0.2), hp=450, tau=0.025)
        for i in range(5):
            scrape(0.6 + 0.9 * i, 0.12 + 0.04 * i, 0.5)
        snappy = 0.0
    elif name == "organ_draw":
        K.air(0.0, 1.5, 350, 1700, 0.8, rise(1.2))
        pipe(110.0, 0.35, 1.12, 0.6, rise(1.5))
        pipe(164.81, 0.7, 0.78, 0.3, rise(1.6))
        snappy = 0.0
    elif name == "organ_blow":
        blow = lambda m: np.clip(np.linspace(0, 25, m), 0, 1) * np.linspace(1, 0, m) ** 1.1
        for f, g in ((110.0, 0.6), (146.83, 0.6), (220.0, 0.6), (293.66, 0.45), (440.0, 0.25)):
            pipe(f, late(15), 2.4, g, blow)
        K.air(0.0, 2.4, 1500, 420, 0.8, blow, 0.8)
        snappy = 0.0
    elif name == "gate_lock":
        t = late(5)
        for i in range(8):
            lay(pool("lock_open", "Crossbow Set Nut", "metal_close", top=14), 0.8, t, pitch=0.75 + 0.03 * i, hp=180, tau=0.04)
            lay(K.stone(), 0.5, t, pitch=0.7, hp=110, tau=0.045)
            t += 0.21 * 0.88 ** i
        iron(1.32, 1.0, 0.5, 0.16)
        K.bronze(98.0, 1.32, 0.6, 0.5)
        cave = 0.3
    elif name == "gate_open":
        for i in range(12):
            groan(0.1 + 0.27 * i * j(1, 0.06), 0.35 + 0.3 * np.sin(np.pi * i / 12), 0.36 + 0.015 * i, 0.6, 0.25)
            if i % 2:
                scrape(0.1 + 0.27 * i, 0.4, 0.38, 0.5, 0.22)
        K.air(0.2, 3.6, 900, 500, 0.6, hump(0.8), 0.7)
        add(o, F.bubbles(rng, n, 0.3, 3.0, 50, 250, 1400), 0.0, 0.3)
        add(o, F.droplets(rng, n, 1.0, 3.0, 40), 0.0, 0.25)
        K.pad(1.9, 2.6, (146.83, 220.0, 293.66, 440.0), 0.6, hump(0.8))
        iron(3.7, 0.7, 0.45, 0.18)
        K.rock(3.7, 0.6, 0.45)
        snappy, cave = 0.0, 0.2
    elif name in ("flame_take", "flame_gutter", "flame_out"):
        if name == "flame_take":
            lay(pool("flare/"), 0.7, late(6), pitch=0.95, hp=220, lp=6000, length=0.4, tau=0.1)
            K.air(0.0, 0.4, 350, 1300, 0.6, hump(0.8))
            glassy(587.33, 0.1, 0.4, 0.3, 0.02)
            glassy(880.0, 0.2, 0.3, 0.3, 0.02)
        elif name == "flame_gutter":
            for i in range(2):
                lay(pool("flare/", "wet_towel/", dur=(0.1, 1)), 0.8 - 0.2 * i, late(5) + 0.14 * i, pitch=1.0, hp=200, lp=5000, length=0.15, tau=0.045)
                K.rush(0.14 * i, 0.16, 900, 400, 0.6, 0.015, 0.05)
        else:
            K.rush(0.0, 0.5, 1500, 260, 0.9, 0.02, 0.13)
            K.rush(0.08, 0.6, 5200, 3400, 0.5, 0.02, 0.16)
            m = int(0.7 * SR)
            add(o, F.tone(m, [(0, 233), (0.7, 146.83)], (1, 0.5, 0.2)) * F.env(m, 0.03, 0.2), 0.05, 0.45)
        snappy, drive = 0.0, 1.3
    elif name == "lode_roar":
        K.growl(0.0, 0.7, 72, 0.6, 19, (380, 900))
        K.growl(0.4, 1.5, j(98, 0.04), 1.0, 24, (520, 1200))
        goo(0.05, 0.4, 0.55)
        for i in range(4):
            lay(K.stone(), 0.25, rng.uniform(0.6, 1.7), pitch=j(0.7, 0.2), hp=170, tau=0.04)
        K.grit(0.5, 1.3, 60, 0.25)
        snappy, cave = 0.0, 0.35
    elif name == "lode_run":
        for i in range(4):
            step(late(6) + 0.26 * i * j(1, 0.05), 1.0 - 0.08 * i, 0.55)
            lay(K.clank(), 0.35, 0.05 + 0.26 * i, pitch=0.8, hp=250, tau=0.05)
        K.grit(0.0, 1.0, 70, 0.4)
        snappy = 0.4
    elif name == "wick_inhale":
        K.air(0.0, 1.55, 320, 2100, 1.0, rise(1.0), 1.0)
        m = int(1.55 * SR)
        add(o, F.norm(F.svf(K.pink(m), 600, 1.5)) * np.clip(np.sin(2 * np.pi * np.cumsum(np.linspace(9, 24, m)) / SR), 0, 1) * rise(1.2)(m), 0.0, 0.5)
        for i in range(4):
            goo(0.2 + 0.32 * i, 0.25 + 0.05 * i, 0.65)
        snappy = 0.0
    elif name == "wick_crawl":
        for i in range(3):
            lay(pool("wet_towel/", dur=(0.2, 1)), 0.8, late(8) + 0.25 * i, pitch=0.75, hp=100, tau=0.07)
            goo(0.04 + 0.25 * i, 0.4, 0.75)
        scrape(0.1, 0.4, 0.42, 0.7, 0.3)
        snappy = 0.1
    elif name == "wick_gulp":
        lay(pool("wood_slam", "punches/", lo=(0.2, 0.95)), 0.8, late(5), pitch=0.6, hp=90, tau=0.08)
        gulp = ((0.16, 330), (0.38, 262), (0.62, 208))
        for at, f in gulp:
            m = int(0.18 * SR)
            add(o, F.tone(m, [(0, f), (0.18, f * 0.55)], (1, 0.4, 0.15)) * F.env(m, 0.008, 0.06), at, 0.7)
            goo(at, 0.5, 0.65, 0.25, 0.07)
        glassy(880.0, 0.75, 0.25, 0.3)
    elif name == "wick_snap":
        for i in range(9):
            lay(pool("Crossbow Set Nut", "wood_hit_0", "tools_0", cen=(900, 7500)), 0.5, i * 0.006 * j(1, 0.4), pitch=1.25, hp=700, tau=0.014)
        lay(pool("wood_slam", "wood_hammer"), 1.0, 0.012, pitch=0.7, hp=100, tau=0.07)
        lay(pool("punches/", lo=(0.3, 0.95)), 0.6, 0.01, pitch=0.7, hp=90, tau=0.07)
        snappy = 0.6
    elif name == "wick_roar":
        m = int(1.85 * SR)
        k = np.linspace(0, 1, m)
        y = F.tone(m, [(0, 196), (0.4, 220), (1.85, 104)], [1 / h ** 0.9 for h in range(1, 16)], 0.03, 4.5) + 0.8 * F.norm(F.svf(K.pink(m), 500, 1.2))
        y = F.peak(F.peak(y, 420, 9), 820, 6) * (0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(11 - 5 * k) / SR))
        add(o, np.tanh(1.8 * F.norm(F.hp(y, 100, 2))) * hump(0.6)(m), 0.0, 0.9)
        add(o, F.bubbles(rng, n, 0.2, 1.5, 34, 180, 800), 0.0, 0.45)
        goo(0.1, 0.4, 0.55)
        snappy, cave = 0.0, 0.35
    elif name == "lode_skid":
        for i in range(4):
            scrape(late(6) + 0.13 * i, 0.8 - 0.1 * i, 0.5 - 0.03 * i, 0.4, 0.16)
        K.grit(0.0, 0.6, 80, 0.5)
        K.rock(0.6, 0.9, 0.5)
        lay(K.clank(), 0.4, 0.6, pitch=0.7, hp=180, tau=0.07)
    elif name == "lode_rake":
        lay(pool("Axe Swing", "Sabre Swing"), 0.8, late(4), pitch=0.65, hp=150, length=0.35, tau=0.1)
        for i in range(5):
            at = 0.1 + 0.028 * i * j(1, 0.2)
            lay(pool("Dagger Draw Fast", "Sabre Draw Fast", "metal_hit_0"), 0.45, at, pitch=0.75, hp=500, length=0.2, tau=0.05)
            lay(K.stone(), 0.4, at, pitch=0.8, hp=170, tau=0.035)
        K.grit(0.12, 0.35, 40, 0.4)
        snappy = 0.4
    elif name == "lode_slam":
        lay(pool("cannon_01", "cannon_04", "bang_09"), 1.0, late(4), pitch=0.65, hp=75, length=0.9, tau=0.18)
        for i in range(4):
            K.rock(0.015 * i + (0.12 * i if i > 1 else 0), 0.9 - 0.15 * i, 0.46)
        lay(K.wood(), 0.7, 0.0, pitch=0.6, hp=240, tau=0.06)
        lay(K.clank(), 0.4, 0.01, pitch=0.6, hp=150, tau=0.08)
        K.grit(0.05, 0.9, 80, 0.4)
        snappy, drive, cave = 0.5, 1.9, 0.4
    elif name == "lode_dig":
        for i in range(3):
            at = late(8) + 0.31 * i
            lay(pool("wood_misc_07", "misc_06", "wood_slam_04", "wet_towel/", dur=(0.1, 1)), 0.9 - 0.12 * i, at, pitch=0.5, hp=85, tau=0.1)
            scrape(at, 0.6, 0.45, 0.3, 0.12)
            K.grit(at + 0.03, 0.25, 40, 0.5 - 0.1 * i, 400, 3000)
        K.rush(0.75, 0.4, 420, 190, 0.5, 0.05, 0.15, 0.8, "low")
    elif name == "iron_burst":
        lay(K.boom(), 0.7, late(4), pitch=0.9, hp=100, tau=0.09)
        iron(0.0, 1.0, 0.75, 0.12)
        for i in range(12):
            t = 0.03 + 1.1 * (i / 12) ** 1.2
            lay(pool("metal_hit_0", "metal_falling_01", "metal_sheet_0", "tools_0", top=18), 0.55 * (1 - 0.6 * i / 12), t + late(25), pitch=j(0.9, 0.25), hp=350, length=0.25, tau=0.06)
        snappy, cave = 0.5, 0.25
    else:
        raise KeyError(name)
    x = K.lean(K.fade(o), 0.45)
    if cave:
        x = x + cave * F.echo(x, [(0.13, 0.5), (0.24, 0.35), (0.39, 0.22)], 1800)[:n]
    return glue(snap(x, snappy) if snappy else x, drive)


def sky(F, rng, name, o, j, add, lay):
    """Skyreach and the bells (step 495): sun is fire and glass, moon is held notes drawn inward, stars are glass and a whistle down.
    Bells carry a real bell's partials, so the ear hears bronze at any pitch; notes stay in D minor with the music."""
    n = len(o)
    K = kit(F, rng, o, j, add, lay)
    late, rise, fall, hump, glassy = K.late, K.rise, K.fall, K.hump, K.glassy
    snappy, drive = 0.3, 1.5
    if name == "aurora_chime":
        K.pad(0.0, 1.2, (587.33, 880.0, 1174.66), 0.6, hump(0.8), wob=0.012, rate=5)
        K.air(0.0, 1.2, 1800, 5200, 0.35, hump(1.0), 1.4)
        for i, f in enumerate((1174.66, 1760.0, 2349.3)):
            glassy(f, 0.05 + 0.12 * i, 0.25, 0.4)
        snappy, drive = 0.0, 1.15
    elif name == "zenith_drum":
        lay(pool("wood_slam_04", "wood_hammer", "wood_hit_09"), 1.0, late(4), pitch=0.6, hp=85, length=0.5, tau=0.12)
        add(o, F.modal(rng, n, j(147, 0.02), (1, 1.59, 2.14, 2.65, 3.2), (0.18, 0.13, 0.09, 0.06, 0.05), (0.8, 0.7, 0.45, 0.35, 0.25)), 0.0, 0.8)
        lay(pool("shield_blocks/", "metal_slam"), 0.45, 0.0, pitch=0.8, hp=250, tau=0.05)
        K.bronze(587.33, 0.01, 0.3, 0.45)
        snappy = 0.5
    elif name == "zenith_chime":
        K.bronze(587.33, late(4), 0.7, 0.5)
        for i, f in enumerate((1174.66, 1760.0, 2349.3)):
            glassy(f, 0.05 + 0.06 * i, 0.2, 0.25)
        drive = 1.2
    elif name == "star_drain":
        K.rush(0.0, 0.26, 1100, 2900, 0.7, 0.07, 0.1, 3.0)
        lay(pool("wet_squish/", dur=(0.05, 1), top=16), 0.4, late(8), pitch=1.5, hp=600, length=0.15, tau=0.05)
        K.shards(3, 0.02, 0.2, 0.4, 1.4)
        snappy = 0.0
    elif name == "star_flare":
        lay(pool("shot_02", "shot_03", "fw_02"), 0.7, late(5), pitch=1.1, hp=400, length=0.2, tau=0.04)
        lay(pool("flare/"), 0.8, 0.0, pitch=j(1.1, 0.1), hp=300, length=0.45, tau=0.12)
        K.shards(4, 0.02, 0.3, 0.4)
        glassy(1174.66, 0.03, 0.35, 0.3)
    elif name == "comet_whoosh":
        base = swamp(F, rng, "toad_croak", np.zeros(n), j, F.add, lambda *a, **k: None)
        m = int(0.28 * SR)
        add(o, base[:m] * np.linspace(1, 0, m) ** 0.5, 0.0, 0.6)
        K.air(0.08, 0.65, 400, 4200, 0.9, lambda m: np.sin(np.pi * np.linspace(0, 1, m) ** 1.3))
        lay(pool("Arrow Pass", "Bolt Pass", dur=(0.1, 0.7)), 0.5, 0.15, pitch=0.8, hp=400, length=0.45, tau=0.15)
        snappy = 0.0
    elif name in ("comet_impact", "star_crash"):
        star = name == "star_crash"
        lay(K.boom(), 0.9, late(4), pitch=0.75, hp=95, length=0.7, tau=0.13)
        K.rock(0.0, 0.8, 0.55)
        lay(pool("ice_shatter/"), 0.8 if star else 0.4, 0.0, pitch=0.7, hp=350, length=0.7, tau=0.16)
        if star:
            K.shards(9, 0.08, 0.8, 0.35)
            for f, at in ((1174.66, 0.02), (1760.0, 0.06)):
                glassy(f, at, 0.3, 0.4)
        else:
            K.rush(0.03, 0.9, 3400, 1500, 0.4, 0.03, 0.25, 0.8)
            K.spit(7, 0.1, 0.7, 0.35, 0.8)
        K.grit(0.05, 0.6, 40, 0.3)
        snappy = 0.6
    elif name == "moon_hum":
        K.pad(0.0, 1.05, (146.83, 220.0, 293.66), 0.9, rise(1.0), (0.4, 1, 0.3, 0.1), 0.012, 3.5)
        K.air(0.0, 1.05, 3800, 5200, 0.12, rise(1.5), 3.0)
        glassy(1174.66, 0.75, 0.2, 0.25, 0.05)
        snappy, drive = 0.0, 1.2
    elif name == "moon_burst":
        lay(pool("punches/", lo=(0.3, 0.95)), 0.8, late(4), pitch=0.7, hp=95, tau=0.09)
        K.air(0.0, 0.45, 700, 3600, 0.7, fall(0.02, 0.12))
        for i, f in enumerate((587.33, 880.0, 1174.66, 1760.0)):
            glassy(f, 0.01 + 0.045 * i, 0.4, 0.22)
        K.shards(4, 0.03, 0.3, 0.3)
    elif name in ("cloud_shadow", "veil_part"):
        veil = name == "veil_part"
        d = 1.6 if veil else 1.05
        K.air(0.0, d, 260, 1500 if veil else 800, 0.9, hump(0.9) if veil else rise(1.2))
        K.pad(0.0, d, (146.83, 174.61, 220.0), 0.55, hump(0.8) if veil else rise(1.3), wob=0.015, glide=1.5 if veil else 1.33)
        lay(pool("Katana Sheath Slow", "Sabre Sheath Slow", dur=(0.4, 3)), 0.15, 0.1, pitch=0.5, hp=400, length=d * 0.6, tau=0.3)
        if veil:
            for i, f in enumerate((1174.66, 1760.0)):
                glassy(f, 0.95 + 0.16 * i, 0.4, 0.4, 0.02)
        snappy, drive = 0.0, 1.2
    elif name == "cloud_breach":
        lay(pool("cannon_02", "bang_08"), 0.7, late(5), pitch=0.8, hp=100, lp=4000, length=0.5, tau=0.1)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.7, 0.0, pitch=0.7, hp=110, tau=0.1)
        K.rush(0.0, 0.85, 3000, 700, 1.0, 0.012, 0.2, 0.7)
        K.rush(0.2, 0.6, 5200, 3000, 0.25, 0.1, 0.2, 0.8)
    elif name == "shell_reflect":
        lay(pool("metal_hit_0", "shield_blocks/", cen=(1000, 8600)), 0.8, late(3), pitch=1.3, hp=500, tau=0.03)
        m = int(0.5 * SR)
        add(o, F.tone(m, [(0, 1318), (0.06, 1568), (0.5, 1661)], (1, 0.25, 0.4, 0.1)) * F.env(m, 0.002, 0.12), 0.0, 0.5)
        K.shards(2, 0.01, 0.08, 0.35, 1.5)
    elif name == "shell_tear":
        lay(pool("ice_shatter/"), 0.9, late(5), pitch=0.8, hp=300, length=0.5, tau=0.12)
        lay(pool("wood_breaking", "metal_sheet_0"), 0.8, 0.01, pitch=0.7, hp=220, length=0.45, tau=0.1)
        lay(K.draw(), 0.5, 0.02, pitch=1.3, hp=400, length=0.25, tau=0.1)
        lay(K.boom(), 0.4, 0.12, pitch=0.8, hp=100, lp=2000, tau=0.07)
        lay(pool("metal_falling_01", "keys_0", top=16), 0.25, j(0.3), pitch=1.0, hp=700, length=0.15, tau=0.04)
    elif name == "shell_regrow":
        for i, f in enumerate((587.33, 880.0, 1318.5)):
            glassy(f, 0.02 + 0.08 * i, 0.5, 0.18, 0.012)
        lay(pool("lock_open", "Crossbow Set Nut", top=14), 0.6, 0.3, pitch=1.2, hp=500, tau=0.03)
        snappy = 0.0
    elif name == "bell_toll":
        K.bronze(146.83, late(4), 1.0, 1.5)
        lay(pool("wood_hammer", "wood_slam_04"), 0.5, 0.0, pitch=0.6, hp=90, tau=0.06)
        lay(pool("shield_blocks/", "metal_slam"), 0.35, 0.0, pitch=0.7, hp=250, tau=0.05)
        snappy, drive = 0.0, 1.2
    elif name == "bell_hit":
        lay(pool("shield_blocks/", "metal_slam", "metal_hit_03"), 1.0, late(5), pitch=0.7, hp=110, tau=0.08)
        lay(pool("wood_hammer", "wood_hit_08"), 0.7, late(4), pitch=0.7, hp=90, tau=0.06)
        K.bronze(j(220.0, 0.01), 0.0, 0.6, 0.28)
        snappy = 0.5
    elif name == "bell_raise":
        K.pad(0.0, 2.1, (73.42, 146.83, 220.0, 293.66), 0.9, rise(1.4), (0.3, 1, 0.5, 0.3, 0.15), 0.01, 3)
        K.air(0.0, 2.1, 300, 2600, 0.5, rise(1.6), 1.2)
        add(o, F.bubbles(rng, n, 0.2, 1.7, 26, 300, 1300), 0.0, 0.25)
        K.bronze(293.66, 2.02, 0.6, 0.5)
        glassy(1174.66, 2.03, 0.3, 0.3)
        snappy = 0.0
    elif name == "bell_crack":
        lay(pool("wood_cracking", "wood_breaking_02"), 0.9, late(4), pitch=0.7, hp=250, tau=0.05)
        lay(pool("metal_slam", "metal_sheet_05", "metal_sheet_06"), 1.0, 0.0, pitch=0.6, hp=100, length=0.7, tau=0.14)
        lay(K.boom(), 0.5, 0.0, pitch=0.8, hp=95, tau=0.08)
        K.bronze(196.0, 0.0, 0.7, 0.8, 0.9, 0.35)
        for i in range(6):
            lay(pool("metal_falling_01", "metal_hit_0", "keys_0", top=18), rng.uniform(0.12, 0.3), rng.uniform(0.2, 1.3), pitch=j(0.95, 0.25), hp=500, length=0.2, tau=0.05)
        snappy = 0.5
    elif name == "bell_roll":
        turn = j(0.42, 0.06)
        m = int(1.55 * SR)
        t = F.tt(m)
        add(o, F.norm(F.svf(K.pink(m), 260, 0.8, "low") + 0.4 * F.svf(K.pink(m), 1100, 1.0)) * (0.45 + 0.55 * np.sin(np.pi * t / turn) ** 2) * hump(0.4)(m), 0.0, 0.8)
        for i in range(int(1.45 / turn) + 1):
            lay(pool("shield_blocks/", "metal_slam", "metal_hit_03"), 0.75, i * turn + late(25), pitch=0.65, hp=110, tau=0.07)
            K.bronze(j(233.0, 0.02), i * turn + 0.01, 0.35, 0.2)
        K.grit(0.0, 1.4, 90, 0.3, 500, 3500, 1.0)
        snappy = 0.2
    elif name == "moon_well":
        K.pad(0.0, 2.0, (98.0, 146.83, 196.0), 0.9, hump(0.7), (0.3, 1, 0.5, 0.25, 0.1), 0.012, 3, 1.5)
        K.air(0.0, 1.9, 2600, 350, 0.6, rise(1.4), 1.2)
        K.pad(0.2, 1.6, (587.33, 622.25), 0.2, hump(1.2), (1, 0.2), 0.02, 6)
        snappy, drive = 0.0, 1.2
    elif name == "moon_chime":
        for f, at in ((587.33, late(3)), (880.0, 0.17)):
            glassy(f, at, 0.8, 0.35)
            K.bronze(f, at, 0.25, 0.35)
        snappy, drive = 0.0, 1.2
    elif name == "moon_gone":
        K.pad(0.0, 0.85, (587.33, 880.0), 0.6, fall(0.02, 0.28), (1, 0.4, 0.12), 0.01, 5, 0.5)
        K.rush(0.0, 0.85, 2600, 420, 0.7, 0.06, 0.25, 0.9)
        snappy, drive = 0.0, 1.2
    elif name == "moon_tide":
        lay(K.boom(), 0.5, late(4), pitch=0.65, hp=90, lp=1500, length=0.5, tau=0.11)
        K.air(0.0, 1.45, 420, 1700, 1.0, lambda m: np.sin(np.pi * np.linspace(0, 1, m) ** 0.65), 0.7)
        K.pad(0.0, 1.3, (146.83, 220.0), 0.4, hump(0.8))
        add(o, F.droplets(rng, n, 0.5, 0.8, 12), 0.0, 0.2)
        snappy = 0.1
    elif name == "star_fall":
        m = int(1.3 * SR)
        k = np.linspace(0, 1, m)
        add(o, F.tone(m, [(0, 1975), (1.3, 622)], (1, 0.2, 0.08), 0.01, 9) * (0.25 + 0.75 * k) * np.clip((1 - k) / 0.03, 0, 1) * np.clip(k / 0.05, 0, 1), 0.0, 0.45)
        K.air(0.0, 1.3, 4600, 900, 0.8, rise(1.6), 1.0)
        K.spit(6, 0.3, 1.25, 0.25, 0.9)
        snappy = 0.0
    elif name == "star_updraft":
        K.air(0.0, 0.85, 350, 1700, 1.0, hump(0.9))
        K.air(0.1, 0.7, 1800, 5000, 0.25, hump(1.2), 1.2)
        snappy = 0.0
    elif name == "sun_beam":
        lay(pool("flare/"), 0.9, late(4), pitch=j(0.95, 0.08), hp=280, length=0.6, tau=0.17)
        K.zap(0.0, 3600, 900, 0.5, 0.06)
        K.rush(0.0, 0.65, 2400, 1700, 0.6, 0.01, 0.2, 1.3)
        glassy(880.0, 0.01, 0.35, 0.3)
        glassy(1760.0, 0.02, 0.2, 0.25)
        snappy = 0.4
    elif name == "sun_flare_warn":
        K.pad(0.0, 1.0, (293.66, 440.0), 0.6, rise(1.2), (0.6, 1, 0.5, 0.25), 0.01, 6, 1.5)
        K.air(0.0, 1.0, 700, 2800, 0.6, rise(1.6))
        for i in range(8):
            K.spit(1, 0.1 + 0.85 * (i / 8) ** 0.7, 0.14 + 0.85 * (i / 8) ** 0.7, 0.3 + 0.05 * i, 0.9)
        snappy = 0.0
    elif name == "sun_flare":
        lay(pool("flare/"), 1.0, late(4), pitch=j(0.6, 0.08), hp=150, length=1.0, tau=0.26)
        lay(K.boom(), 0.8, 0.0, pitch=0.75, hp=95, length=0.6, tau=0.12)
        K.rush(0.0, 1.0, 2800, 420, 0.8, 0.012, 0.24, 0.8, "low")
        K.spit(7, 0.15, 0.85, 0.35, 0.7)
        snappy = 0.4
    elif name == "glass_burn":
        K.rush(0.0, 0.45, 2600, 4200, 0.6, 0.15, 0.2, 0.9)
        K.spit(9, 0.0, 0.4, 0.4, 1.1)
        lay(pool("ice_shatter/"), 1.0, 0.38, pitch=0.9, hp=400, length=0.6, tau=0.15)
        K.shards(8, 0.4, 0.95, 0.45, 1.3)
        lay(pool("wood_cracking"), 0.5, 0.38, pitch=1.0, hp=500, tau=0.03)
    elif name == "lion_roar":
        K.growl(late(10), 0.95, j(105, 0.05), 1.0, 27)
        lay(pool("punches/", lo=(0.3, 0.95)), 0.3, 0.05, pitch=0.65, hp=80, tau=0.1)
        snappy = 0.1
    elif name == "lion_pounce":
        lay(pool("punches/", lo=(0.3, 0.95)), 0.9, late(4), pitch=0.62, hp=85, tau=0.1)
        lay(K.boom(), 0.5, 0.0, pitch=0.8, hp=100, lp=3000, tau=0.08)
        lay(pool("flare/"), 0.7, 0.01, pitch=0.85, hp=220, length=0.6, tau=0.16)
        K.growl(0.0, 0.25, 125, 0.4, 32)
        K.grit(0.02, 0.45, 40, 0.35)
        snappy = 0.5
    elif name == "glare_hum":
        K.pad(0.0, 0.85, (440.0, 443.5, 659.26), 0.8, rise(1.0), (0.7, 1, 0.3, 0.15), 0.006, 6, 1.12)
        K.air(0.0, 0.85, 2200, 4200, 0.3, rise(1.4), 1.5)
        snappy = 0.0
    elif name == "glare_burn":
        lay(pool("flare/"), 0.8, late(4), pitch=1.3, hp=500, length=0.3, tau=0.08)
        K.spit(8, 0.0, 0.35, 0.7, 1.0)
        glassy(1760.0, 0.0, 0.25, 0.12)
    elif name == "moth_hum":
        m = int(1.05 * SR)
        flutter = 0.55 + 0.45 * np.sin(2 * np.pi * 21 * F.tt(m))
        add(o, F.norm(F.svf(K.pink(m), 420, 1.0)) * flutter * rise(1.0)(m), 0.0, 0.5)
        K.pad(0.0, 1.05, (146.83, 155.56, 220.0), 0.8, rise(1.1), (0.4, 1, 0.4, 0.15), 0.02, 4)
        snappy = 0.0
    elif name == "moth_pulse":
        K.air(0.0, 0.16, 2200, 400, 0.6, rise(1.8))
        lay(pool("punches/", "wet_towel/", lo=(0.2, 0.95), dur=(0.1, 1)), 0.9, 0.14, pitch=0.65, hp=90, tau=0.1)
        K.rush(0.15, 0.5, 700, 3000, 0.5, 0.02, 0.14)
        for i, f in enumerate((587.33, 880.0, 1174.66)):
            glassy(f, 0.16 + 0.03 * i, 0.35, 0.25)
    elif name == "stag_call":
        m = int(0.95 * SR)
        y = F.tone(m, [(0, 392), (0.12, 587.33), (0.6, 587.33), (0.95, 523.25)], (1, 0.55, 0.3, 0.16, 0.08), 0.008, 5.5)
        breath = F.svf(K.pink(m), 1200, 2.0)
        add(o, (F.norm(F.peak(y, 700, 6)) + 0.15 * F.norm(breath)) * hump(0.6)(m), 0.0, 0.9)
        o[:] = o + 0.3 * F.echo(o, [(0.17, 0.5), (0.34, 0.3)], 2500)[:n]
        snappy, drive = 0.0, 1.3
    elif name == "star_node_charge":
        m = int(0.62 * SR)
        add(o, F.tone(m, [(0, 440), (0.62, 1174.66)], (1, 0.4, 0.2, 0.1), 0.012, 14) * rise(1.2)(m), 0.0, 0.6)
        K.air(0.0, 0.62, 1600, 5000, 0.4, rise(1.6), 2.0)
        K.spit(3, 0.2, 0.6, 0.3, 1.3)
        snappy = 0.0
    elif name == "constellation_zap":
        lay(pool("shot_01", "shot_02", "shot_03"), 0.9, late(3), pitch=1.15, hp=450, length=0.2, tau=0.035)
        K.zap(0.0, 4400, 500, 0.8, 0.06)
        K.shards(3, 0.01, 0.15, 0.35, 1.5)
        glassy(1174.66, 0.01, 0.25, 0.15)
        snappy = 0.5
    elif name == "star_node_break":
        lay(pool("ice_shatter/"), 1.0, late(4), pitch=1.05, hp=450, length=0.5, tau=0.11)
        K.shards(6, 0.04, 0.45, 0.4, 1.4)
        for i, f in enumerate((1760.0, 1174.66, 880.0)):
            glassy(f, 0.01 + 0.05 * i, 0.4, 0.25)
        lay(pool("shield_blocks/"), 0.4, 0.0, pitch=1.1, hp=250, tau=0.04)
    else:
        raise KeyError(name)
    x = K.lean(K.fade(o), 0.45)
    return glue(snap(x, snappy) if snappy else x, drive)


def kit(F, rng, o, j, add, lay):
    """The layers the later batches share (steps 494 on), bound to one sound being built: `K.motor(...)` adds a motor to `o`."""
    n = len(o)
    K = types.SimpleNamespace(n=n)
    K.pink = pink = lambda m: F.pink(rng, m)
    K.late = lambda ms=8: rng.uniform(0, ms / 1000)
    K.fade = lambda x: x * np.clip(np.linspace(2.5, 0, n), 0, 1)
    K.lean = lambda x, g: x - g * F.lp(x, 150, 2)
    K.clank = lambda: pool("metal_slam", "metal_sheet_05", "metal_sheet_04", "shield_blocks/", "metal_hit_03")
    K.stone = lambda: pool("wood_hit_0", "wood_slam_04", "wood_hammer", "misc_07", cen=(200, 2400))
    K.boom = lambda: pool("cannon_01", "cannon_02", "cannon_04", "bang_08")
    K.wood = lambda: pool("wood_cracking", "wood_breaking", "wood_hit_02", "wood_hit_03")
    K.draw = lambda: pool("Longbow Draw", "Recurve Draw", dur=(0.15, 0.8))
    K.rise = lambda p=1.3: (lambda m: np.linspace(0.12, 1, m) ** p * np.clip(np.linspace(m / SR / 0.02, 0, m), 0, 1))
    K.fall = lambda a, t: (lambda m: F.env(m, a, t))
    K.hump = lambda p=1.0: (lambda m: np.sin(np.pi * np.linspace(0, 1, m)) ** p)

    def motor(at, dur, f0, f1, shape, g, buzz=0.35, power=1.0):
        """An electric machine: a hum and its harmonics gliding, roughened by its own current."""
        m = int(dur * SR)
        ph = 2 * np.pi * np.cumsum(f0 * (f1 / f0) ** (np.linspace(0, 1, m) ** power)) / SR
        y = sum(a * np.sin(h * ph) for h, a in ((1, 0.6), (2, 1.0), (3, 0.6), (4, 0.5), (6, 0.35), (8, 0.2), (11, 0.12)))
        add(o, F.norm(y * (1 - buzz + buzz * np.sign(np.sin(ph * 0.5))) * shape(m)), at, g)

    def beep(at, f, length, g, f2=None):
        m = int(length * SR)
        y = F.tone(m, [(0, f), (length, f2 or f)], (1, 0.0, 0.32, 0.0, 0.12))
        add(o, y * np.clip(np.linspace(0, length / 0.004, m), 0, 1) * np.clip(np.linspace(length / 0.012, 0, m), 0, 1), at, g)

    def spit(count, t0, t1, g, p=1.1):
        for _ in range(count):
            lay(pool("fw_02", "fw_loop", cen=(1000, 9000), dur=(0.02, 0.4)), g * rng.uniform(0.5, 1), rng.uniform(t0, t1), pitch=j(p, 0.2), hp=900, tau=0.01, length=0.04)

    def rush(at, length, f0, f1, g, attack=0.02, tau=0.12, q=0.9, kind="band"):
        m = int(length * SR)
        add(o, F.norm(F.svf(pink(m), np.geomspace(f0, f1, m), q, kind) * F.env(m, attack, tau)), at, g)

    def air(at, length, f0, f1, g, shape, q=0.9):
        """A breath with its own shape: something drawn in, or passing."""
        m = int(length * SR)
        add(o, F.norm(F.svf(pink(m), np.geomspace(f0, f1, m), q) * shape(m)), at, g)

    def pad(at, length, notes, g, shape, harm=(0.6, 1, 0.4, 0.15), wob=0.008, rate=4.0, glide=1.0):
        """Held notes swelling together: magic with no edge on it. glide: where each ends, as a ratio."""
        m = int(length * SR)
        y = sum(F.tone(m, [(0, f * rng.uniform(0.998, 1.002)), (length, f * glide)], harm, wob, rate + i) for i, f in enumerate(notes))
        add(o, F.norm(y) * shape(m), at, g)

    def zap(at, f0, f1, g, tau=0.07):
        add(o, F.zing(rng, int(0.5 * SR), j(f0), j(f1), 0.06, tau), at, g)

    def grit(t0, length, count, g, lo=600, hi=4500, front=1.4):
        add(o, F.particles(rng, n, t0, length, count, lo, hi, 0.0006, 0.003, front=front), 0.0, g)

    def rock(at, g, pitch=0.5):
        lay(pool("wood_slam", "wood_breaking", "wood_hammer"), g, at, pitch=pitch, hp=75, length=0.5, tau=0.11)
        lay(K.stone(), 0.7 * g, at + K.late(6), pitch=pitch * 1.15, hp=120, tau=0.07)

    def hiss(length, f, g, shape, q=0.7):
        """Sand: a grainy hiss, never a smooth one."""
        m = int(length * SR)
        grain = np.abs(F.lp(F.white(rng, m), 900, 1))
        add(o, F.norm(F.svf(pink(m), f, q) * (0.4 + grain / grain.max()) * shape(m)), 0.0, g)

    def glassy(f, at, g, tau=0.25, attack=0.004):
        add(o, F.glass(rng, n, f, tau, 0.6, attack), at, g)

    def shards(count, t0, t1, g, pitch=1.3):
        for _ in range(count):
            lay(pool("ice_shatter/"), g * rng.uniform(0.4, 1), rng.uniform(t0, t1), pitch=j(pitch, 0.25), hp=1300, length=0.12, tau=0.035)

    def bronze(f, at, g, long, bend=1.0, buzz=0.0):
        """A hung bell struck: hum, prime, minor third, fifth, nominal and the high ones that die first."""
        t = F.tt(n)
        y = np.zeros(n)
        for r, tau, a in ((0.5, 1.0, 0.3), (1.0, 0.8, 0.6), (1.004, 0.75, 0.35), (1.19, 0.6, 0.4), (1.5, 0.35, 0.2), (2.0, 0.5, 0.6), (2.006, 0.45, 0.3),
                          (2.51, 0.25, 0.3), (3.0, 0.25, 0.35), (4.1, 0.15, 0.3), (5.4, 0.08, 0.25), (6.8, 0.05, 0.18)):
            fr = f * r * (1 + (bend - 1) * np.clip(t / (0.6 * long), 0, 1))
            y += a * rng.uniform(0.85, 1.15) * np.sin(2 * np.pi * np.cumsum(fr) / SR + rng.uniform(0, 6.28)) * np.exp(-t / (tau * long))
        if buzz:
            y = (1 - buzz) * y + buzz * np.sign(np.sin(2 * np.pi * f * bend * t)) * np.abs(y)
        add(o, F.norm(y * np.clip(t / 0.0015, 0, 1)), at, g)

    def growl(at, length, f, g, rough=28.0, formants=(480, 1150)):
        """A big throat: a buzzy voice, torn by a slower flutter, through two vowels."""
        m = int(length * SR)
        t = F.tt(m)
        k = t / length
        ph = 2 * np.pi * np.cumsum(f * (0.8 + 0.45 * np.sin(np.pi * k ** 0.7)) * (1 + 0.03 * F.norm(F.lp(F.white(rng, m), 14, 1)))) / SR
        v = sum(np.sin(h * ph) / h ** 0.7 for h in range(1, max(4, int(4000 / f)))) + 0.8 * pink(m)
        v = v * (0.45 + 0.55 * np.clip(np.sin(2 * np.pi * np.cumsum(rough * (1 + 0.15 * F.norm(F.lp(F.white(rng, m), 9, 1)))) / SR), 0, 1))
        y = F.peak(v, formants[0], 9) + 0.6 * F.peak(v, formants[1], 8)
        add(o, np.tanh(2.2 * F.norm(F.hp(y, 100, 2) * F.env(m, 0.06, length * 0.4))), at, g)

    for f in (motor, beep, spit, rush, air, pad, zap, grit, rock, hiss, glassy, shards, bronze, growl):
        setattr(K, f.__name__, f)
    return K


def machine(F, rng, name, o, j, add, lay):
    """The lab's machines, wards and rifts, and the vaults of sand and stone (step 494). A machine is a motor (a hum and its harmonics,
    roughened by its own current) plus real metal; a warning climbs for exactly as long as its danger takes to come."""
    n = len(o)
    K = kit(F, rng, o, j, add, lay)
    pink, late, fade, lean, clank, stone, boom, rise, fall, hump = K.pink, K.late, K.fade, K.lean, K.clank, K.stone, K.boom, K.rise, K.fall, K.hump
    motor, beep, spit, rush, zap, grit, rock, hiss, glassy = K.motor, K.beep, K.spit, K.rush, K.zap, K.grit, K.rock, K.hiss, K.glassy
    snappy, drive = 0.4, 1.6
    if name in ("volt_croak", "volt_flop"):
        # The swamp's own toad, with the charge in it.
        base = np.zeros(n)
        base = swamp(F, rng, name.replace("volt", "toad"), base, j, F.add,
                     lambda ev, gain, at=0.0, **k: F.add(base, take(ev[int(rng.integers(len(ev)))], n, **k), at, gain))
        add(o, base, 0.0, 0.9)
        if name == "volt_croak":
            motor(0.0, 0.75, 220, 520, rise(1.6), 0.3, 0.5)
            spit(8, 0.05, 0.7, 0.55)
        else:
            zap(0.02, 3000, 380, 0.5)
            spit(12, 0.05, 0.7, 0.5)
            rush(0.05, 0.7, 5200, 2600, 0.35, 0.02, 0.2, 1.0)
    elif name == "splice_drain":
        lay(pool("wet_squish/", "wet_towel/", dur=(0.05, 1), top=16), 0.7, late(8), pitch=1.2, hp=300, length=0.22, tau=0.07)
        rush(0.0, 0.25, 500, 1700, 0.5, 0.07, 0.09, 2.2)
        spit(3, 0.02, 0.2, 0.6, 1.2)
        zap(0.12, 1200, 2400, 0.25, 0.04)
        snappy = 0.1
    elif name == "conduit_hum":
        motor(0.0, 1.05, 60, 95, rise(1.0), 0.9, 0.45)
        spit(9, 0.1, 1.0, 0.45)
        rush(0.0, 1.05, 300, 900, 0.3, 0.6, 0.4, 0.9)
        snappy = 0.0
    elif name == "conduit_burst":
        lay(clank(), 1.0, late(5), pitch=0.8, hp=120, length=0.5, tau=0.1)
        lay(pool("punches/", lo=(0.3, 0.95)), 0.7, late(4), pitch=0.7, hp=90, tau=0.09)
        lay(pool("shot_01", "shot_02", "shot_03"), 0.6, 0.0, pitch=0.9, hp=350, length=0.2, tau=0.04)
        zap(0.01, 3400, 400, 0.5)
        spit(10, 0.03, 0.5, 0.5)
        lay(pool("metal_falling_01", "keys_0", top=16), 0.25, j(0.3), pitch=0.9, hp=700, length=0.15, tau=0.04)
    elif name == "cable_snap":
        lay(pool("Crossbow Shoot", "Longbow Shoot"), 1.0, late(4), pitch=1.0, hp=250, length=0.2, tau=0.045)
        lay(pool("metal_spring", "metal_hit_04", "metal_hit_05"), 0.7, 0.002, pitch=0.9, hp=500, length=0.25, tau=0.05)
        add(o, F.modal(rng, n, j(330, 0.05), (1, 2.02, 3.05, 4.1, 5.2), (0.12, 0.09, 0.06, 0.04, 0.03), (0.6, 0.6, 0.4, 0.3, 0.2)), 0.004, 0.45)
        zap(0.02, 3200, 700, 0.35, 0.04)
    elif name == "overseer_order":
        motor(0.0, 0.62, 95, 125, hump(0.5), 0.45, 0.4)
        for i, f in enumerate((440.0, 587.33)):
            beep(0.03 + 0.24 * i, f, 0.2, 0.8)
            add(o, F.tone(int(0.2 * SR), [(0, f / 2), (0.2, f / 2)], (1, 0.8, 0.6, 0.4)) * F.env(int(0.2 * SR), 0.01, 0.12), 0.03 + 0.24 * i, 0.3)
        lay(pool("Crossbow Set Nut", "lock_open", top=14), 0.7, 0.54, pitch=1.0, hp=300, tau=0.03)
        snappy = 0.1
    elif name == "overseer_focus":
        for i, f in enumerate((880.0, 1046.5, 1318.5)):
            beep(late(3) + 0.09 * i, f, 0.06, 0.8)
        motor(0.29, 0.26, 210, 185, fall(0.005, 0.14), 0.8, 0.7)
        spit(2, 0.3, 0.45, 0.35)
        snappy = 0.1
    elif name == "sentry_ping":
        for i, f in enumerate((1174.66, 1568.0)):
            beep(late(3) + 0.1 * i, f, 0.075, 0.9)
            glassy(f, 0.1 * i, 0.25, 0.08)
        lay(pool("tools_09", "Crossbow Set Nut"), 0.3, 0.0, pitch=1.4, hp=1000, tau=0.01)
        snappy = 0.0
    elif name in ("sentry_lock", "prism_charge", "laser_charge"):
        dur, f0, f1, lens = {"sentry_lock": (0.8, 150, 420, False), "prism_charge": (1.02, 146.83, 587.33, True), "laser_charge": (0.98, 62, 175, False)}[name]
        motor(0.0, dur, f0, f1, rise(1.2), 0.45 if lens else 0.8, 0.15 if lens else 0.45, 1.3)
        m = int(dur * SR)
        t = F.tt(m)
        k = t / dur
        flutter = 0.65 + 0.35 * np.sin(2 * np.pi * np.cumsum(6 + 22 * k ** 2) / SR)
        whine = F.svf(pink(m), 700 + (3400 if not lens else 2600) * k ** 1.5, 9.0)
        add(o, F.norm(whine * flutter * k ** 1.2), 0.0, 0.5)
        if lens:
            for f in (587.33, 880.0, 1174.66):
                add(o, F.tone(m, [(0, f / 2), (dur * 0.8, f), (dur, f)], (1, 0.15)) * k ** 2.5 * np.clip((1 - k) / 0.05, 0, 1), 0.0, 0.3)
        else:
            lay(pool("Crossbow Set Nut", "lock_open", top=14), 0.6, dur - 0.03, pitch=1.1, hp=400, tau=0.02)
        snappy = 0.0
    elif name == "sentry_shot":
        lay(pool("shot_01", "shot_02", "shot_03"), 1.0, late(4), pitch=0.85, hp=200, length=0.35, tau=0.05)
        lay(pool("cannon_02", "bang_08", "bang_10"), 0.6, 0.0, pitch=1.0, hp=110, length=0.4, tau=0.07)
        zap(0.0, 4200, 260, 0.8, 0.09)
        rush(0.01, 0.4, 3200, 700, 0.4, 0.003, 0.1, 1.2)
    elif name == "prism_beam":
        zap(late(3), 4600, 900, 0.8, 0.08)
        lay(pool("shot_02", "shot_03", "fw_02"), 0.6, 0.0, pitch=1.2, hp=500, length=0.15, tau=0.03)
        rush(0.0, 0.5, 2600, 1400, 0.6, 0.004, 0.17, 1.5)
        lay(pool("ice_shatter/"), 0.4, 0.01, pitch=1.3, hp=1300, length=0.2, tau=0.06)
        glassy(1174.66, 0.02, 0.45, 0.22)
        glassy(1760.0, 0.05, 0.3, 0.18)
    elif name == "ward_block":
        lay(pool("ice_shatter/"), 0.5, late(4), pitch=1.4, hp=1200, length=0.1, tau=0.025)
        lay(pool("shield_blocks/", "metal_hit_0"), 0.8, late(4), pitch=1.25, hp=300, tau=0.04)
        glassy(j(1318.5, 0.02), 0.002, 0.5, 0.12)
    elif name == "ward_shatter":
        lay(pool("ice_shatter/"), 1.0, late(5), pitch=0.85, hp=300, length=0.8, tau=0.2)
        lay(pool("shield_blocks/", "metal_slam"), 0.7, 0.0, pitch=0.8, hp=120, tau=0.09)
        for i, f in enumerate((1760.0, 1318.5, 880.0, 587.33)):
            glassy(f, 0.04 + 0.075 * i, 0.4, 0.3)
        for i in range(5):
            lay(pool("ice_shatter/"), rng.uniform(0.1, 0.25), rng.uniform(0.15, 0.7), pitch=j(1.4, 0.2), hp=1500, length=0.1, tau=0.03)
    elif name == "mend_pulse":
        m = int(0.7 * SR)
        add(o, F.norm(F.tone(m, [(0, 293.66), (0.7, 293.66)], (0.6, 1, 0.3, 0.1), 0.01, 5)) * hump(1.5)(m), 0.0, 0.6)
        for i, f in enumerate((587.33, 880.0, 1174.66)):
            glassy(f, 0.05 + 0.1 * i, 0.4, 0.3, 0.015)
        rush(0.0, 0.7, 1200, 3200, 0.2, 0.2, 0.2, 0.9)
        snappy, drive = 0.0, 1.15
    elif name == "run_klaxon":
        for i, f in enumerate((349.23, 466.16, 349.23)):
            m = int(0.4 * SR)
            y = F.tone(m, [(0, f * 0.97), (0.03, f), (0.4, f)], [1 / h ** 0.7 for h in range(1, 13)], 0.004, 11)
            y = np.tanh(2.2 * F.norm(F.peak(y, 900, 8) + 0.6 * F.peak(y, 2100, 7)))
            add(o, y * np.clip(np.linspace(0, 40, m), 0, 1) * np.clip(np.linspace(25, 0, m), 0, 1), 0.42 * i, 0.8)
        lay(clank(), 0.4, late(5), pitch=0.9, hp=250, tau=0.05)
        o[:] = o + 0.25 * F.echo(o, [(0.11, 0.5), (0.23, 0.3)], 2500)[:n]
        snappy = 0.0
    elif name == "purge_hum":
        motor(0.0, 0.7, 72, 66, hump(0.7), 1.0, 0.5)
        rush(0.0, 0.7, 2600, 1800, 0.4, 0.2, 0.25, 0.8)
        spit(7, 0.1, 0.6, 0.35)
        snappy = 0.0
    elif name == "power_down":
        lay(clank(), 1.0, late(4), pitch=0.6, hp=90, length=0.6, tau=0.12)
        lay(pool("lock_open", "metal_close", top=14), 0.6, 0.0, pitch=0.7, hp=200, tau=0.05)
        motor(0.05, 1.9, 190, 22, lambda m: np.linspace(1, 0, m) ** 1.2, 0.8, 0.35, 0.8)
        motor(0.05, 1.5, 420, 60, lambda m: np.linspace(1, 0, m) ** 1.8, 0.3, 0.2, 0.8)
        spit(6, 0.9, 1.9, 0.3)
        snappy = 0.3
    elif name == "rift_hum":
        m = int(1.65 * SR)
        t = F.tt(m)
        for f, g in ((73.42, 0.25), (146.2, 0.5), (220.9, 0.6), (293.1, 0.4)):
            add(o, F.tone(m, [(0, f), (1.65, f)], (1, 0.5, 0.25), 0.012, 3) * (0.6 + 0.4 * np.sin(2 * np.pi * 2.4 * t + f)) * hump(0.6)(m), 0.0, g)
        rush(0.0, 1.6, 3800, 4800, 0.22, 0.6, 0.6, 3.0)
        spit(6, 0.2, 1.4, 0.25, 1.3)
        snappy = 0.0
    elif name == "rift_tick":
        glassy(1174.66, 0.0, 0.8, 0.08, 0.002)
        lay(pool("Crossbow Set Nut", "tools_09"), 0.6, late(3), pitch=1.2, hp=700, tau=0.012)
        snappy = 0.0
    elif name == "rift_close":
        m = int(0.65 * SR)
        k = np.linspace(0, 1, m)
        add(o, F.norm(F.svf(pink(m), 400 + 3600 * k ** 2, 1.2) * k ** 2), 0.0, 0.8)
        lay(boom(), 1.0, 0.65, pitch=0.6, hp=70, length=0.9, tau=0.18)
        lay(pool("wood_slam", "metal_slam"), 0.7, 0.65, pitch=0.55, hp=90, tau=0.12)
        zap(0.65, 2600, 180, 0.4, 0.12)
        spit(9, 0.7, 1.6, 0.35)
        snappy = 0.3
    elif name == "siege_offer":
        m = int(0.9 * SR)
        add(o, F.norm(F.tone(m, [(0, 146.83), (0.9, 146.83)], (0.6, 1, 0.5, 0.2), 0.01, 4)) * hump(1.0)(m), 0.0, 0.45)
        for f, at in ((587.33, 0.2), (880.0, 0.5)):
            glassy(f, at, 0.6, 0.45, 0.008)
        snappy, drive = 0.0, 1.15
    elif name == "cache_grow":
        for i in range(4):
            lay(pool("Longbow Draw", "Recurve Draw", dur=(0.15, 0.8)), 0.4 + 0.1 * i, 0.12 * i, pitch=0.6 + 0.08 * i, hp=150, length=0.3, tau=0.12)
        rush(0.0, 0.6, 400, 1500, 0.35, 0.4, 0.2)
        for i, f in enumerate((587.33, 880.0, 1174.66)):
            glassy(f, 0.52 + 0.07 * i, 0.5, 0.35)
        snappy, drive = 0.1, 1.3
    elif name in ("plinth_build", "plinth_upgrade", "plinth_sell"):
        if name == "plinth_build":
            rock(late(5), 0.9, 0.6)
            lay(pool("lock_open", "Crossbow Set Nut", top=14), 0.5, j(0.09), pitch=0.9, hp=300, tau=0.03)
            notes = ((587.33, 0.1), (880.0, 0.13))
        elif name == "plinth_upgrade":
            lay(pool("lock_open", "metal_close", top=14), 0.6, late(5), pitch=0.9, hp=250, tau=0.04)
            lay(stone(), 0.5, 0.0, pitch=0.7, hp=110, tau=0.06)
            notes = ((587.33, 0.04), (783.99, 0.13), (1174.66, 0.22))
        else:
            lay(pool("lock_open", "metal_open", top=14), 0.6, late(5), pitch=1.1, hp=300, tau=0.04)
            notes = ((880.0, 0.02), (587.33, 0.12))
        for f, at in notes:
            glassy(f, at, 0.5, 0.25)
    elif name == "sand_pour":
        hiss(1.75, 2600, 1.0, lambda m: np.clip(np.linspace(0, 12, m), 0, 1) * np.linspace(1, 0, m) ** 0.8)
        rush(0.0, 1.7, 500, 260, 0.5, 0.1, 0.6, 0.7, "low")
        grit(0.0, 1.5, 120, 0.3, 1500, 6000, 1.1)
        snappy = 0.0
    elif name == "sand_heartbeat":
        for i in range(2):
            lay(pool("punches/", lo=(0.3, 0.98)), 1.0 - 0.3 * i, 0.01 + 0.19 * i, pitch=0.75, hp=110, lp=1200, tau=0.07)
            add(o, F.thump(int(0.3 * SR), 260, 165, 0.06, 0.02, 2.4), 0.01 + 0.19 * i, 0.6 - 0.15 * i)
        snappy = 0.0
    elif name == "sand_drag":
        hiss(1.0, 1500, 0.9, lambda m: hump(0.7)(m))
        for i in range(3):
            lay(pool("Seax Sheath Slow", "Katana Sheath Slow", dur=(0.2, 3)), 0.5, 0.05 + 0.25 * i, pitch=0.45, hp=150, lp=3000, length=0.4, tau=0.18)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.6, 0.95, pitch=0.6, hp=90, lp=1600, tau=0.1)
        lay(boom(), 0.7, 1.0, pitch=0.55, hp=70, lp=900, length=0.6, tau=0.14)
        grit(1.0, 0.5, 40, 0.3)
        snappy = 0.1
    elif name == "sand_ripple":
        hiss(1.1, 1900, 0.8, lambda m: np.linspace(0.1, 1, m) ** 1.2 * np.clip(np.linspace(8, 0, m), 0, 1))
        for i in range(3):
            lay(pool("Seax Sheath Slow", "Longbow Draw", dur=(0.2, 3)), 0.25 + 0.12 * i, 0.1 + 0.28 * i, pitch=0.45, hp=130, lp=2500, length=0.35, tau=0.15)
        rush(0.0, 1.05, 180, 420, 0.5, 0.6, 0.3, 0.8, "low")
        snappy = 0.0
    elif name == "vault_rock_warn":
        grit(0.0, 0.85, 60, 0.7, 900, 5000, 1.0)
        for i in range(7):
            lay(pool("wood_hit_0", "wood_falling", top=16), rng.uniform(0.25, 0.6), rng.uniform(0.0, 0.75), pitch=j(0.95, 0.25), hp=350, tau=0.022)
        lay(pool("Longbow Draw", "Recurve Draw", dur=(0.15, 0.8)), 0.5, 0.05, pitch=0.42, hp=120, length=0.6, tau=0.25)
        lay(pool("wood_cracking"), 0.6, j(0.55), pitch=0.6, hp=250, tau=0.04)
        snappy = 0.2
    elif name == "vault_rock_fall":
        rock(late(4), 1.0, 0.48)
        lay(boom(), 0.8, 0.0, pitch=0.75, hp=90, length=0.5, tau=0.1)
        lay(pool("wood_cracking", "wood_breaking_02"), 0.8, 0.0, pitch=0.7, hp=280, tau=0.05)
        for i in range(5):
            lay(stone(), rng.uniform(0.15, 0.35), rng.uniform(0.12, 0.6), pitch=j(0.8, 0.25), hp=220, tau=0.035)
        grit(0.03, 0.6, 50, 0.4)
    elif name == "vault_rumble":
        rush(0.0, 1.75, 240, 170, 1.0, 0.5, 0.5, 0.7, "low")
        for i in range(5):
            lay(pool("wood_slam", "wood_misc_07", "wood_misc_06", "cannon_04"), rng.uniform(0.3, 0.6), 0.1 + 0.3 * i * j(1, 0.2), pitch=0.42, hp=75, lp=1500, length=0.5, tau=0.16)
        for i in range(3):
            lay(pool("Seax Sheath Slow", "Longbow Draw", dur=(0.2, 3)), 0.4, 0.2 + 0.4 * i, pitch=0.4, hp=140, lp=2200, length=0.5, tau=0.2)
        grit(0.1, 1.5, 90, 0.35, 600, 4000, 1.0)
        snappy = 0.0
    elif name == "vault_seal":
        lay(boom(), 1.0, late(5), pitch=0.6, hp=70, length=1.0, tau=0.2)
        t = 0.0
        for i in range(9):
            rock(t, 0.95 - 0.07 * i, j(0.5, 0.15))
            t += j(0.12, 0.35)
        rush(0.0, 2.0, 420, 200, 0.7, 0.05, 0.7, 0.7, "low")
        hiss(2.0, 2200, 0.35, lambda m: np.sin(np.pi * np.linspace(0, 1, m) ** 0.7))
        grit(0.1, 1.8, 130, 0.4, 500, 4500, 1.3)
        snappy = 0.3
    else:
        raise KeyError(name)
    x = lean(fade(o), 0.45)
    return glue(snap(x, snappy) if snappy else x, drive)


def swamp(F, rng, name, o, j, add, lay):
    """Gloamfen: toads, leeches, eggs, roots, mud and the Rot Heart (step 493). A big toad is a pulsed voice at 200-400 Hz with a second band
    at 1-2 kHz; a mud bubble is a skin snapping over a hollow that rings; the wood and the wet are recordings."""
    n = len(o)
    pink = lambda m: F.pink(rng, m)
    late = lambda ms=9: rng.uniform(0, ms / 1000)
    fade = lambda x: x * np.clip(np.linspace(2.5, 0, n), 0, 1)
    lean = lambda x, g: x - g * F.lp(x, 150, 2)
    wood = lambda: pool("wood_cracking", "wood_breaking", "wood_hit_02", "wood_hit_03")

    def goo(at, g, pitch=0.8, length=0.3, tau=0.09, hp=130):
        lay(pool("wet_squish/", "wet_towel/", dur=(0.08, 1), top=16), g, at, pitch=pitch, hp=hp, length=length, tau=tau)

    def gore(at, g, pitch=0.9, hp=250):
        lay(pool("splatter/", "wet_squish/", dur=(0.05, 1), top=14), g, at, pitch=pitch, hp=hp, length=0.25, tau=0.07)

    def plop(at, f, g):
        m = int(0.16 * SR)
        t = F.tt(m)
        ph = 2 * np.pi * np.cumsum(f * (1 + 0.7 * t / 0.16)) / SR
        y = np.sin(ph) * np.exp(-t / 0.028) * np.clip(t / 0.003, 0, 1)
        y[:96] += 0.35 * F.hp(F.white(rng, m), 1500, 1)[:96]
        add(o, y, at, g)

    def bubbling(t0, t1, count, f0, f1, g):
        for k in np.sort(rng.uniform(0, 1, count)):
            plop(t0 + k * (t1 - t0), rng.uniform(f0, f1) * (0.8 + 0.5 * k), g * rng.uniform(0.4, 1))

    def croak(at, length, f, rate, g, gulp=True):
        """Pulses of a buzzy voice through a throat sac; the rate falls as the breath runs out."""
        m = int(length * SR)
        t = F.tt(m)
        k = t / length
        ph = 2 * np.pi * np.cumsum(f * (1 + 0.12 * np.sin(np.pi * k))) / SR
        v = sum(np.sin(h * ph) / h ** 0.8 for h in range(1, max(3, int(3500 / f)))) + 0.4 * pink(m)
        beat = 2 * np.pi * np.cumsum(rate * (1.15 - 0.35 * k)) / SR
        v = v * (0.12 + np.clip(np.cos(beat), 0, 1) ** 1.5) * np.sin(np.pi * k ** 0.7) ** 0.6
        y = F.peak(v, 330 * rng.uniform(0.92, 1.08), 9) + 0.55 * F.peak(v, 1350 * rng.uniform(0.92, 1.08), 9)
        add(o, F.norm(F.hp(y, 110, 2)), at, g)
        if gulp:
            plop(at + length * 0.93, 190, g * 0.6)

    def rush(at, length, f0, f1, g, attack=0.02, tau=0.12, q=0.9, kind="band"):
        m = int(length * SR)
        add(o, F.norm(F.svf(pink(m), np.geomspace(f0, f1, m), q, kind) * F.env(m, attack, tau)), at, g)

    def creak(at, g, pitch=0.6, length=0.35, tau=0.14):
        lay(pool("Longbow Draw", "Recurve Draw", dur=(0.15, 0.8)), g, at, pitch=pitch, hp=130, length=length, tau=tau)

    def cracks(count, t0, t1, g, pitch=0.7):
        for _ in range(count):
            lay(wood(), g * rng.uniform(0.5, 1), rng.uniform(t0, t1), pitch=j(pitch, 0.2), hp=200, length=0.2, tau=0.05)

    def clods(t0, length, g, count=30):
        add(o, F.particles(rng, n, t0, length, count, 250, 2200, 0.0015, 0.006, front=1.3), 0.0, g)
        for _ in range(3):
            lay(pool("wood_hit_0", "wet_towel/", dur=(0.05, 1)), g * 0.6, t0 + rng.uniform(0.05, length), pitch=0.6, hp=120, lp=1800, tau=0.04)

    def squeak(at, f0, f1, length, g):
        m = int(length * SR)
        add(o, F.tone(m, [(0, f0), (length, f1)], (1, 0.35, 0.15), 0.02, 40) * F.env(m, 0.006, length * 0.4), at, g)

    def heave(at, g, tau=0.1, pitch=0.6):
        lay(pool("cannon_02", "bang_08", "wood_slam"), g, at, pitch=pitch, hp=80, lp=3000, length=0.5, tau=tau)

    def swell(length, f0, f1, g, harm=(0.6, 1, 0.5, 0.3, 0.15), power=1.4):
        m = int(length * SR)
        k = np.linspace(0, 1, m)
        add(o, F.norm(F.tone(m, [(0, f0), (length, f1)], harm, 0.03, 7)) * k ** power * np.clip((1 - k) / 0.08, 0, 1), 0.0, g)

    drive, snappy = 1.6, 0.4
    if name == "toad_croak":
        croak(late(10), j(0.62, 0.1), j(98, 0.05), j(24, 0.12), 1.0)
        goo(0.0, 0.2, 0.7)
    elif name == "toad_flop":
        lay(pool("wet_towel/", dur=(0.2, 1)), 1.0, late(6), pitch=0.68, hp=90, length=0.6, tau=0.13)
        lay(pool("punches/", lo=(0.3, 0.95)), 0.6, late(4), pitch=0.65, hp=80, tau=0.1)
        gore(0.03, 0.5, 0.7)
        clods(0.08, 0.45, 0.3, 24)
        bubbling(0.25, 0.6, 3, 200, 420, 0.3)
    elif name == "toad_tongue":
        lay(pool("Dagger Swing", "Sabre Swing"), 0.8, late(4), pitch=1.3, hp=450, length=0.2, tau=0.05)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.9, 0.05 + late(6), pitch=1.45, hp=350, length=0.2, tau=0.04)
        goo(0.12, 0.6, 1.1, 0.35, 0.12, 250)
        rush(0.14, 0.3, 700, 1900, 0.4, 0.06, 0.12, 2.0)
    elif name == "leech_chitter":
        for i in range(int(rng.integers(3, 5))):
            at = late(6) + i * j(0.05, 0.2)
            lay(pool("wet_squish/", "splatter/", dur=(0.03, 1), top=14), 0.6, at, pitch=1.7, hp=900, length=0.05, tau=0.012)
            squeak(at, j(1500, 0.12), j(2100, 0.12), 0.05, 0.35)
        snappy = 0.0
    elif name == "leech_latch":
        rush(0.0, 0.14, 500, 1700, 0.6, 0.09, 0.05, 1.6)
        goo(0.02, 0.6, 1.2, 0.2, 0.06, 250)
        gore(0.1 + late(8), 1.0, 0.95)
        lay(pool("punches/", lo=(0.3, 0.9)), 0.4, 0.1, pitch=0.9, hp=120, tau=0.05)
    elif name == "leech_drain":
        goo(late(10), 0.8, j(1.15, 0.12), 0.25, 0.08, 300)
        rush(0.0, 0.26, 420, 1300, 0.55, 0.08, 0.1, 2.2)
        bubbling(0.04, 0.24, 4, 420, 900, 0.4)
        snappy = 0.1
    elif name == "leech_shake":
        plop(late(6), j(520, 0.1), 0.8)
        squeak(0.01, 900, 1700, 0.09, 0.3)
        gore(0.06 + late(10), 0.6, 1.2, 400)
    elif name == "egg_pulse":
        for i in range(2):
            lay(pool("wet_towel/", "punches/", dur=(0.1, 1), lo=(0.2, 0.95)), 0.7 - 0.2 * i, 0.02 + i * j(0.19, 0.06), pitch=0.62, hp=90, lp=1500, tau=0.07)
            goo(0.04 + i * 0.19, 0.4, 0.7, 0.2, 0.06)
        m = int(0.5 * SR)
        add(o, F.tone(m, [(0, 220), (0.5, 247)], (1, 0.6, 0.3), 0.03, 17) * np.sin(np.pi * np.linspace(0, 1, m)) ** 2, 0.05, 0.25)
        snappy = 0.0
    elif name == "egg_smash":
        lay(wood(), 0.6, late(4), pitch=1.2, hp=500, length=0.12, tau=0.025)
        gore(0.005, 1.0, 0.9)
        goo(0.02, 0.7, 0.85)
        add(o, F.droplets(rng, n, 0.12, 0.4, 7), 0.0, 0.25)
    elif name == "egg_hatch":
        cracks(int(rng.integers(4, 6)), 0.0, 0.3, 0.6, 1.2)
        for i in range(3):
            goo(0.12 + 0.16 * i + late(30), 0.6, j(1.0, 0.15), 0.22, 0.07, 200)
            squeak(0.25 + 0.14 * i + late(40), j(1300, 0.15), j(1900, 0.15), 0.08, 0.22)
        gore(0.3, 0.6, 0.9)
    elif name == "bog_drum":
        for i, (at, g) in enumerate(((late(4), 1.0), (j(0.27, 0.05), 0.65))):
            lay(pool("wood_slam_04", "wood_hit_09", "wood_hammer", "wood_hit_05"), g, at, pitch=0.55 - 0.05 * i, hp=75, length=0.5, tau=0.12)
            add(o, F.modal(rng, n, j(118 - 8 * i, 0.03), (1, 1.59, 2.14, 2.65, 3.2), (0.16, 0.12, 0.08, 0.05, 0.04), (0.8, 0.7, 0.45, 0.3, 0.2)), at, 0.7 * g)
            lay(pool("wet_towel/", dur=(0.2, 1)), 0.5 * g, at, pitch=0.9, hp=200, tau=0.05)
        goo(0.4, 0.3, 0.65)
    elif name in ("spore_pod", "spore_drop"):
        pod = name == "spore_pod"
        if pod:
            lay(wood(), 0.6, late(4), pitch=0.8, hp=250, length=0.15, tau=0.03)
            gore(0.004, 1.0, 0.7)
            lay(pool("wet_towel/", dur=(0.2, 1)), 0.9, 0.0, pitch=0.8, hp=110, tau=0.08)
        else:
            lay(pool("Arrow Fletching"), 0.6, late(8), pitch=0.8, hp=350, length=0.25, tau=0.07)
            lay(pool("wet_towel/", dur=(0.2, 1)), 0.4, 0.01, pitch=1.2, hp=300, tau=0.03)
            squeak(0.08, 700, 380, 0.3, 0.18)
        rush(0.01, 0.6, 2600, 900, 0.8, 0.015, 0.13, 0.8)
        add(o, F.particles(rng, n, 0.05, 0.45, 26, 2500, 7000, 0.0006, 0.002, front=1.5), 0.0, 0.14)
        snappy = 0.4 if pod else 0.0
    elif name == "mud_surge":
        rush(0.0, 1.1, 260, 650, 0.6, 0.35, 0.35, 0.8, "low")
        bubbling(0.05, 0.95, 13, 130, 420, 0.6)
        for i in range(4):
            goo(0.1 + 0.2 * i + late(60), 0.5, 0.6 + 0.05 * i, 0.4, 0.13)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.9, j(1.0, 0.06), pitch=0.55, hp=80, length=0.7, tau=0.14)
        heave(1.0, 0.4)
    elif name == "mud_surface":
        lay(pool("wet_towel/", dur=(0.2, 1)), 1.0, late(6), pitch=0.75, hp=100, length=0.5, tau=0.11)
        goo(0.04, 0.8, 0.85, 0.4, 0.13)
        gore(0.02, 0.5, 0.75)
        rush(0.02, 0.35, 350, 1100, 0.4, 0.08, 0.12, 1.4)
        clods(0.15, 0.45, 0.35)
    elif name == "stalk_creep":
        rush(0.0, 1.25, 180, 420, 0.6, 0.6, 0.5, 0.8, "low")
        for i in range(4):
            creak(0.05 + 0.26 * i * j(1, 0.15), 0.4 + 0.12 * i, 0.5 + 0.05 * i)
        for i in range(8):
            t = (i / 8) ** 0.7
            lay(wood(), 0.2 + 0.4 * t, 0.1 + t + late(40), pitch=j(0.75, 0.2), hp=250, length=0.12, tau=0.03)
        add(o, F.particles(rng, n, 0.2, 1.0, 60, 500, 3000, 0.0008, 0.003, front=0.6), 0.0, 0.25)
    elif name == "stalk_burst":
        # Quick and dry: a run of splinters, tearing soil.
        lay(wood(), 1.0, late(5), pitch=1.0, hp=300, length=0.2, tau=0.05)
        for i in range(8):
            lay(wood(), 0.75 - 0.05 * i, 0.02 + i * j(0.032, 0.3), pitch=j(1.0 + 0.05 * i, 0.15), hp=400, length=0.12, tau=0.03)
        heave(0.0, 0.5, 0.07, 0.8)
        rush(0.0, 0.5, 900, 3200, 0.5, 0.05, 0.12, 0.9)
        clods(0.15, 0.4, 0.35, 40)
        snappy = 0.6
    elif name == "root_burst":
        # Slow and thick: the ground lifts, big wood groans apart.
        heave(late(4), 1.0, 0.15, 0.55)
        lay(pool("wood_breaking", "wood_slam_0"), 1.0, late(6), pitch=0.5, hp=95, length=0.6, tau=0.14)
        creak(0.03, 0.7, 0.42, 0.5, 0.18)
        for i in range(4):
            lay(wood(), 0.55 - 0.07 * i, 0.03 + i * j(0.09, 0.3), pitch=j(0.55, 0.12), hp=160, length=0.25, tau=0.06)
        clods(0.15, 0.7, 0.45, 40)
        snappy = 0.5
    elif name == "bulb_swell":
        swell(0.95, 130, 300, 0.4)
        for i in range(4):
            creak(0.02 + 0.2 * i, 0.3 + 0.13 * i, 0.7 + 0.12 * i, 0.25, 0.1)
        bubbling(0.1, 0.9, 9, 260, 700, 0.35)
        goo(0.3, 0.4, 0.8)
        goo(0.65, 0.55, 1.0)
        snappy = 0.0
    elif name in ("bulb_burst", "rot_burst", "sac_pop"):
        size = {"bulb_burst": 0.8, "rot_burst": 0.68, "sac_pop": 1.15}[name]
        lay(wood(), 0.5, late(4), pitch=size * 1.1, hp=300, length=0.12, tau=0.03)
        gore(0.0, 1.0, size)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.8, 0.004, pitch=size, hp=100, tau=0.08)
        if name != "sac_pop":
            heave(0.0, 0.7, 0.1, 0.75)
            rush(0.02, 0.8, 2200, 600, 0.6, 0.02, 0.18, 0.8)
            bubbling(0.12, 0.65, 7, 250, 700, 0.35)
        else:
            plop(0.0, j(380, 0.1), 0.6)
        add(o, F.droplets(rng, n, 0.1, 0.4, 8), 0.0, 0.25)
        snappy = 0.6
    elif name == "roots_creak":
        for i in range(3):
            creak(late(15) + 0.24 * i * j(1, 0.15), 0.8, j(0.52 + 0.08 * i, 0.06), 0.42, 0.17)
        cracks(4, 0.1, 0.75, 0.4, 0.75)
        rush(0.0, 0.9, 200, 420, 0.3, 0.3, 0.3, 0.9, "low")
        snappy = 0.0
    elif name == "roots_snap":
        lay(pool("wood_slam", "wood_breaking"), 1.0, late(4), pitch=0.75, hp=130, length=0.35, tau=0.07)
        lay(pool("wood_hit_08", "wood_hit_07", "wood_hammer"), 1.0, late(4), pitch=0.75, hp=110, tau=0.07)
        lay(wood(), 0.8, late(6), pitch=0.9, hp=350, length=0.2, tau=0.035)
        cracks(3, 0.05, 0.25, 0.4, 0.8)
        add(o, F.particles(rng, n, 0.04, 0.3, 26, 800, 4000, 0.0008, 0.003, front=1.4), 0.0, 0.25)
        snappy = 0.6
    elif name == "stump_creak":
        for i in range(2):
            creak(late(20) + 0.3 * i, 0.9, 0.45 + 0.1 * i, 0.5, 0.2)
        lay(pool("wood_hit_08", "wood_hit_07", "wood_close"), 0.7, j(0.52, 0.06), pitch=0.6, hp=100, tau=0.07)
        goo(0.58, 0.5, 0.7)
        snappy = 0.1
    elif name == "poison_spit":
        croak(late(6), 0.13, 150, 38, 0.6, False)
        goo(0.05, 0.9, 0.95, 0.3, 0.09, 200)
        rush(0.09, 0.45, 1600, 700, 0.7, 0.02, 0.14, 1.0)
        gore(0.12, 0.6, 0.9)
        add(o, F.particles(rng, n, 0.35, 0.4, 40, 2500, 7000, 0.0005, 0.002, front=1.3), 0.0, 0.18)
    elif name == "toxic_bubble":
        bubbling(late(10), 0.6, 11, 170, 560, 0.9)
        goo(0.05, 0.4, 0.7, 0.4, 0.14)
        goo(0.35, 0.35, 0.85, 0.3, 0.1)
        snappy = 0.1
    elif name == "rot_tell":
        swell(0.95, 98, 196, 0.8)
        rush(0.0, 0.95, 350, 1500, 0.6, 0.7, 0.4, 1.3)
        for i in range(3):
            goo(0.1 + 0.27 * i, 0.3 + 0.12 * i, 0.6 + 0.12 * i)
        creak(0.4, 0.4, 0.5)
        snappy = 0.0
    elif name == "rot_lash":
        lay(pool("Sabre Swing", "Katana Swing", "Axe Swing"), 0.9, late(5), pitch=0.85, hp=220, length=0.28, tau=0.08)
        rush(0.0, 0.25, 600, 2200, 0.5, 0.08, 0.06, 1.2)
        lay(wood(), 1.2, 0.16 + late(8), pitch=0.8, hp=250, length=0.25, tau=0.05)
        lay(pool("wood_slam_0"), 0.8, 0.16, pitch=0.7, hp=120, tau=0.07)
        clods(0.2, 0.3, 0.25, 18)
    elif name == "heart_open":
        # Laid bare: hide tears, a long breath falls out of it, and one clear note says strike now.
        gore(late(6), 0.8, 0.7, 160)
        goo(0.03, 0.8, 0.6, 0.5, 0.18)
        creak(0.02, 0.5, 0.5)
        m = int(0.8 * SR)
        add(o, F.norm(F.tone(m, [(0, 220), (0.8, 110)], (0.6, 1, 0.6, 0.35, 0.2), 0.04, 9)) * F.env(m, 0.05, 0.28), 0.03, 0.5)
        rush(0.05, 0.9, 1300, 350, 0.6, 0.06, 0.25, 0.9)
        add(o, F.glass(rng, n, 1174.66, 0.45, 0.8), 0.3, 0.4)
        add(o, F.glass(rng, n, 1760.0, 0.35, 0.6), 0.33, 0.2)
        snappy, drive = 0.2, 1.3
    elif name == "heart_rise":
        rush(0.0, 2.0, 170, 520, 0.7, 1.3, 0.5, 0.8, "low")
        for i in range(7):
            t = i / 7
            creak(0.1 + 1.4 * t + late(60), 0.25 + 0.4 * t, 0.42 + 0.03 * i, 0.5, 0.2)
        cracks(8, 0.5, 1.7, 0.5, 0.65)
        add(o, F.particles(rng, n, 0.2, 1.7, 90, 300, 2500, 0.001, 0.005, front=0.6), 0.0, 0.3)
        heave(1.72, 1.0, 0.16, 0.6)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.9, 1.72, pitch=0.55, hp=90, length=0.7, tau=0.14)
        clods(1.8, 0.5, 0.35)
    else:
        raise KeyError(name)
    x = lean(fade(o), 0.5)
    return glue(snap(x, snappy) if snappy else x, drive)


def puzzle(F, rng, name, o, j, add, lay):
    """Switches, answers and things that wake or break, shared by every region's puzzles (step 492). Answers are notes in D minor, the
    music's key: right climbs, a reset falls the same way, wrong rubs. Grinding is real friction: bows drawn and blades sheathed, slowed."""
    n = len(o)
    pink = lambda m: F.pink(rng, m)
    late = lambda ms=9: rng.uniform(0, ms / 1000)
    fade = lambda x: x * np.clip(np.linspace(2.5, 0, n), 0, 1)
    draw = lambda: pool("Longbow Draw", "Recurve Draw", dur=(0.12, 0.8))
    grit = lambda at, length, g, count=24: add(o, F.particles(rng, n, at, length, count, 500, 3800, 0.0008, 0.004, front=1.4), 0.0, g)

    def note(f, at, g, tau=0.3, knock=True):
        add(o, F.glass(rng, n, f, tau, 0.5, 0.004), at, g)
        add(o, F.tone(n, [(0, f / 2), (1.0, f / 2)], (1, 0.3, 0.1)) * F.env(n, 0.012, tau * 0.8), at, g * 0.45)
        if knock:
            lay(pool("wood_hit_0", "wood_hammer", cen=(400, 3600)), g * 0.3, at, pitch=1.3, hp=400, tau=0.02)

    def bronze(f, at, g, long, dull=1.0):
        """A hung bell: hum, prime, minor third, fifth, nominal; the high ones die first, a wooden clapper starts it."""
        t = F.tt(n)
        y = np.zeros(n)
        for r, tau, a in ((0.5, 1.0, 0.32), (1.0, 0.75, 0.6), (1.003, 0.7, 0.3), (1.19, 0.55, 0.34), (1.5, 0.3, 0.16), (2.0, 0.42, 0.5), (2.51, 0.2, 0.24), (3.0, 0.2, 0.3), (4.1, 0.12, 0.24), (5.4, 0.06, 0.18)):
            y += a * (dull if r > 1.6 else 1) * rng.uniform(0.85, 1.15) * np.sin(2 * np.pi * f * r * t + rng.uniform(0, 6.28)) * np.exp(-t / (tau * long))
        add(o, F.norm(y * np.clip(t / 0.0015, 0, 1)), at, g)
        lay(pool("wood_hammer", "wood_hit_08", "wood_hit_07"), 0.4 * g, at, pitch=1.2, hp=250, tau=0.025)
        lay(pool("shield_blocks/"), 0.22 * g, at, pitch=1.5, hp=900, tau=0.03)

    if name == "valve_turn":
        # A wheel that hasn't moved in years: it sticks, gives, grinds round, and drops home.
        t = late(12)
        lay(pool("lock_open", "metal_close", "tools_05", top=14), 0.5, t, pitch=0.7, hp=200, length=0.2, tau=0.05)
        for i in range(int(rng.integers(3, 5))):
            lay(draw(), rng.uniform(0.55, 0.9), t + 0.04, pitch=j(0.75 - 0.05 * i, 0.08), hp=160, length=0.24, tau=0.09)
            lay(pool("Seax Sheath Slow", "Dagger Sheath Slow", dur=(0.2, 3)), 0.35, t + 0.03, pitch=0.5, hp=250, lp=3500, length=0.2, tau=0.08)
            t += j(0.14, 0.2)
        lay(pool("metal_slam", "wood_slam_04"), 0.9, t + 0.05, pitch=0.62, hp=90, length=0.45, tau=0.09)
        lay(pool("metal_hit_03", "metal_sheet_05", "shield_blocks/"), 0.4, t + 0.05, pitch=0.75, hp=300, length=0.4, tau=0.08)
        return glue(fade(o), 1.7)
    if name == "plate_step":
        # A stone plate taking your weight: a knock, a short grind down, a seat.
        lay(pool("wood_hit_08", "wood_hit_07", "wood_close", "wood_hammer_02"), 0.8, late(8), pitch=0.6, hp=90, tau=0.06)
        lay(pool("Seax Sheath Fast", "Longbow Set Arrow", "Recurve Set Arrow"), 0.45, 0.02 + late(8), pitch=0.55, hp=200, lp=3000, length=0.18, tau=0.06)
        lay(pool("wood_misc_07", "misc_06", "wood_hit_09"), 0.6, j(0.12, 0.15), pitch=0.7, hp=90, tau=0.05)
        grit(0.03, 0.2, 0.2, 14)
    elif name == "plate_solved":
        # Solved: a bolt draws back, four notes climb, the last one opens.
        lay(pool("lock_open", "metal_open", top=14), 0.45, late(8), pitch=0.75, hp=180, length=0.25, tau=0.06)
        lay(pool("wood_slam_04", "metal_slam"), 0.4, late(8), pitch=0.6, hp=90, tau=0.07)
        step = j(0.095, 0.06)
        for i, f in enumerate((587.33, 783.99, 880.0, 1174.66)):
            note(f, 0.05 + step * i, 0.5 + 0.08 * i, 0.22 if i < 3 else 0.5)
        add(o, F.particles(rng, n, 0.36, 0.5, 12, 3000, 8000, 0.002, 0.01, front=1.4), 0.0, 0.08)
        return glue(fade(o), 1.2)
    elif name == "plate_reset":
        # The same notes coming back down, duller, and everything lifting again.
        step = j(0.1, 0.08)
        for i, f in enumerate((783.99, 698.46, 587.33)):
            note(f / 2, 0.01 + step * i, 0.6, 0.16, False)
        lay(pool("wood_falling", "wood_misc_0", top=14), 0.55, late(8), pitch=0.7, hp=150, length=0.35, tau=0.08)
        lay(pool("wood_close", "wood_hit_08"), 0.6, step * 3, pitch=0.6, hp=90, tau=0.07)
        grit(0.0, 0.35, 0.25)
        return glue(fade(o), 1.4)
    elif name == "mirror_notch":
        # Bronze on a stone pivot, one notch: friction, a click, the glass answering.
        lay(draw(), 0.7, late(8), pitch=0.8, hp=200, length=0.2, tau=0.09)
        lay(pool("Seax Sheath Fast", "Dagger Sheath Slow"), 0.4, late(8), pitch=0.6, hp=250, lp=4000, length=0.2, tau=0.08)
        at = j(0.17, 0.12)
        lay(pool("Crossbow Set Nut", "lock_open", "metal_close", top=14), 0.9, at, pitch=0.9, hp=250, length=0.2, tau=0.035)
        lay(pool("shield_blocks/"), 0.35, at, pitch=0.9, hp=200, tau=0.04)
        add(o, F.glass(rng, n, 2349.3, 0.2, 0.4), at + 0.01, 0.16)
    elif name == "lens_hum":
        # One breath of light held in glass; the game lays them end over end, so it swells and leaves nothing sharp.
        m = int(0.9 * SR)
        breath = np.sin(np.pi * np.linspace(0, 1, m)) ** 1.5
        y = F.tone(m, [(0, 293.66), (1, 293.66)], (0.5, 1, 0.35, 0.18, 0.08), 0.004, 5.0) + 0.5 * F.tone(m, [(0, 440.6), (1, 440.6)], (0.6, 0.8, 0.2, 0.1), 0.004, 4.3)
        air = F.svf(pink(m), 5200, 1.2)
        add(o, F.norm(y) * breath, 0.0, 0.8)
        add(o, F.norm(air) * breath, 0.0, 0.1)
        return o
    elif name == "peal_bell":
        bronze(392.0, late(3), 0.9, 1.0)
        return fade(o)
    elif name == "peal_wrong":
        # Two bells that don't belong together, and a hand laid on the bronze.
        bronze(311.13 * rng.uniform(0.995, 1.005), 0.0, 0.7, 0.3, 0.8)
        bronze(329.63 * rng.uniform(0.995, 1.005), j(0.03, 0.3), 0.7, 0.28, 0.8)
        lay(pool("metal_slam", "metal_sheet_06", "metal_sheet_03"), 0.5, late(6), pitch=0.6, hp=120, length=0.5, tau=0.1)
        return glue(fade(o), 1.7)
    elif name == "lamp_catch":
        # A wick taking: a tick, the flame's gulp of air, a small warm note off the glass.
        lay(pool("Crossbow Set Nut", "tools_09", "metal_spring"), 0.3, late(8), pitch=1.3, hp=900, tau=0.012)
        lay(pool("flare/"), 0.8, 0.025 + late(12), pitch=j(0.8, 0.1), hp=200, lp=6000, length=0.5, tau=0.13)
        m = int(0.5 * SR)
        add(o, F.norm(F.svf(pink(m), 250 + 900 * np.exp(-F.tt(m) / 0.1), 0.9, "low") * F.env(m, 0.03, 0.12)), 0.02, 0.6)
        add(o, F.glass(rng, n, 880.0, 0.35, 0.4, 0.01), 0.12, 0.3)
        add(o, F.glass(rng, n, 1174.66, 0.3, 0.3, 0.01), 0.16, 0.16)
        return glue(fade(o), 1.3)
    elif name == "slab_crack":
        # A slab goes: the crack, the weight letting go under it, pieces and grit.
        lay(pool("wood_cracking", "wood_breaking_02", "wood_hit_02"), 0.8, late(4), pitch=0.8, hp=300, length=0.25, tau=0.04)
        lay(pool("cannon_02", "bang_08", "bang_10"), 0.5, late(4), pitch=0.9, hp=130, lp=5000, length=0.35, tau=0.06)
        lay(pool("wood_breaking", "wood_slam_0"), 0.8, 0.01 + late(8), pitch=0.5, hp=100, length=0.4, tau=0.1)
        for i in range(int(rng.integers(3, 6))):
            lay(pool("wood_hit_0", "wood_falling", top=14), rng.uniform(0.12, 0.3), rng.uniform(0.1, 0.45), pitch=j(0.65, 0.25), hp=200, tau=0.03)
        grit(0.02, 0.5, 0.4, 50)
    elif name == "bulwark_clank":
        # Heavy plate slamming home; played down to 0.4x for the biggest, so the middle has to carry it.
        lay(pool("metal_slam", "metal_sheet_05", "metal_hit_03"), 1.0, late(5), pitch=0.8, hp=110, length=0.6, tau=0.12)
        lay(pool("shield_blocks/"), 0.8, late(5), pitch=0.7, hp=110, tau=0.09)
        lay(pool("metal_sheet_0", "metal_hit_0", cen=(1800, 6500)), 0.5, 0.004, pitch=0.7, hp=400, length=0.5, tau=0.1)
        lay(pool("wood_slam_04", "wood_hammer"), 0.5, 0.0, pitch=0.55, hp=70, tau=0.09)
        add(o, F.modal(rng, n, j(262, 0.05), (1, 2.31, 3.7, 5.9), (0.3, 0.2, 0.12, 0.06), (0.5, 0.35, 0.22, 0.12), 0.004), 0.0, 0.4)
        for i in range(int(rng.integers(2, 4))):
            lay(pool("metal_falling_01", "keys_0", top=16), rng.uniform(0.08, 0.18), rng.uniform(0.1, 0.4), pitch=j(0.8, 0.2), hp=700, length=0.12, tau=0.03)
    elif name == "vine_rot":
        # A wall of vine giving up: it sags, fibres part one by one, wet mulch comes down.
        m = int(1.2 * SR)
        add(o, F.norm(F.svf(pink(m), np.geomspace(1800, 350, m), 0.8) * np.sin(np.pi * np.linspace(0, 1, m) ** 0.6) ** 1.5), 0.0, 0.45)
        for i in range(int(rng.integers(6, 9))):
            lay(pool("wood_cracking", "wood_squeak", "wood_breaking"), rng.uniform(0.25, 0.6), rng.uniform(0.0, 0.85), pitch=j(0.6, 0.2), hp=250, lp=5000, length=0.18, tau=0.05)
        for i in range(3):
            lay(draw(), 0.4, 0.05 + 0.25 * i * j(1.0, 0.2), pitch=0.55, hp=140, length=0.3, tau=0.12)
        for i in range(4):
            lay(pool("wet_towel/", "wet_squish/", dur=(0.05, 1), top=16), rng.uniform(0.3, 0.55), 0.35 + rng.uniform(0, 0.7), pitch=0.8, hp=140, length=0.25, tau=0.07)
        return glue(fade(o), 1.5)
    elif name == "hook_throw":
        # The line thrown: a whip of air, the cord running out after it.
        lay(pool("Dagger Swing", "Sabre Swing", "Spear Swing"), 0.9, late(5), pitch=1.4, hp=500, length=0.22, tau=0.06)
        lay(pool("Arrow Pass", "Bolt Pass", dur=(0.1, 0.7)), 0.7, 0.01 + late(8), pitch=1.4, hp=700, length=0.3, tau=0.08)
        lay(pool("Arrow Fletching"), 0.3, 0.02, pitch=1.5, hp=1200, length=0.3, tau=0.1)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.25, late(4), pitch=1.7, hp=700, tau=0.02)
        add(o, F.tone(n, [(0, 1174), (0.16, 2349)], (1, 0.15)) * F.env(n, 0.02, 0.06), 0.0, 0.1)
    elif name == "hook_latch":
        # The bite: a hard clink, the line pulled taut, one clear note (each link of a chain is a semitone up).
        lay(pool("metal_hit_04", "metal_hit_05", "metal_hit_01", "hammer_04"), 0.9, late(3), pitch=1.0, hp=500, length=0.25, tau=0.04)
        lay(pool("shield_blocks/"), 0.5, 0.0, pitch=1.1, hp=250, tau=0.04)
        lay(pool("Longbow Shoot", "Recurve Shoot"), 0.5, 0.012 + late(6), pitch=1.0, hp=300, length=0.25, tau=0.06)
        add(o, F.glass(rng, n, 1174.66, 0.22, 0.6), 0.004, 0.4)
        return glue(fade(o), 1.4)
    return glue(snap(fade(o), 0.5), 1.6)


def finisher(F, rng, name, o, j, add, lay):
    """What a finisher adds to its own blow (step 489)."""
    n = len(o)
    punches = lambda **k: pool("punches/", **k)
    pink = lambda m: F.pink(rng, m)
    lean = lambda x, g: x - g * F.lp(x, 170, 2)      # weight a small speaker can still play: less under 150 Hz, not none
    late = lambda ms=9: rng.uniform(0, ms / 1000)    # which layer speaks first changes, so repeats don't start alike
    if name == "finish_quake":
        # 0.12 s after the hammer lands: the ground answers. Stone splits, the slab heaves, rubble rolls and patters out.
        lay(pool("wood_breaking", "wood_cracking", top=14), 0.9, pitch=0.42, hp=170, tau=0.2, at=late())
        lay(pool("cannon_01", "cannon_04", "bang_09"), 0.6, late(14), pitch=0.62, hp=65, lp=2200, length=0.9, tau=0.2)
        lay(pool("ice_shatter/"), 0.7, late(16), pitch=0.36, hp=300, lp=4200, length=0.6, tau=0.16)
        for i in range(int(rng.integers(4, 7))):        # blocks knocking as they settle, fewer and softer
            lay(pool("wood_hit_0", "wood_falling", "wood_misc_07"), rng.uniform(0.25, 0.5) * 0.8 ** i, 0.09 + 0.085 * i * rng.uniform(0.75, 1.25),
                pitch=j(0.5, 0.2), hp=160, lp=3000, length=0.16, tau=0.05)
        add(o, F.particles(rng, n, 0.05, 1.0, 90, 350, 3200, 0.001, 0.005, front=1.7), 0.0, 0.5)
        add(o, F.thump(n, j(130), j(50), 0.16, 0.022, 2.6), 0.0, 0.25)
        o *= np.clip(np.linspace(2.4, 0, n), 0, 1)
        return glue(peak_mid(lean(snap(o, 0.5), 0.72), 420, 6.0), 2.0)
    elif name == "finish_wave":
        # The edge lets go of the air: a blade's ring thrown forward, a rush opening behind it and thinning away.
        lay(blade((2500, 7000)), 0.55, pitch=j(0.82, 0.05), hp=900, length=0.5, tau=0.16)
        lay(pool("Katana Swing", "Sabre Swing"), 0.8, 0.0, pitch=0.8, hp=350, length=0.3, tau=0.14)
        m = int(0.62 * SR)
        k = F.tt(m) / 0.62
        rush = F.svf(pink(m), 700 + 3600 * np.clip(k / 0.3, 0, 1) ** 0.7 * (1 - 0.6 * np.clip((k - 0.3) / 0.7, 0, 1)), 1.1)
        add(o, F.norm(rush * F.env(m, j(0.028, 0.3), 0.15)), 0.0, 0.95)
        add(o, F.norm(F.svf(pink(m), 480, 0.8) * F.env(m, 0.02, 0.1)), 0.0, 0.4)
        add(o, F.glass(rng, n, j(1174.66, 0.004), 0.2, 0.6, 0.004), 0.02, 0.16)
        return glue(o, 1.4)
    elif name == "finish_spike":
        # A bolt let off the point: a dry snap, a thin tear of air going away. No whistle.
        lay(pool("Crossbow Shoot", top=12), 0.9, pitch=j(0.95, 0.08), hp=260, tau=0.06, at=late(7))
        lay(pool("Heavy Arrow Pass", "Bolt Passby", dur=(0.15, 1), top=12), 0.7, 0.012, pitch=j(1.15, 0.1), hp=500, length=0.35, tau=0.12)
        add(o, F.sweep_band(rng, n, j(5200), j(1300), 1.5, F.env(n, j(0.005, 0.5), 0.09), src=F.pink(rng, n)), late(6), 0.6)
        lay(pool("ice_shatter/"), 0.22, 0.004, pitch=1.2, hp=2200, length=0.18, tau=0.05)
        add(o, F.thump(n, j(280), j(150), 0.04, 0.01, 2.0), late(6), 0.2)
    elif name == "finish_palm":
        # Air pushed off an open hand: a round, chesty "whumph", cloth snapping in it, dust carried off.
        lay(punches(lo=(0.4, 0.9), cen=(300, 1500)), 0.8, pitch=0.72, hp=110, lp=3200, tau=0.11, at=late())
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.4, 0.004, pitch=0.8, hp=400, lp=4500, tau=0.06)
        m = int(0.6 * SR)
        k = F.tt(m)
        add(o, F.norm(F.svf(pink(m), 260 + 1700 * np.exp(-((k - 0.06) / 0.07) ** 2) + 300 * np.exp(-k / 0.2), 0.8, "low") * F.env(m, j(0.014, 0.3), 0.13)), 0.0, 1.0)
        add(o, F.particles(rng, n, 0.06, 0.4, 22, 500, 2600, 0.001, 0.004, front=1.5), 0.0, 0.16)
        add(o, F.thump(n, j(180), j(80), 0.09, 0.02, 2.0), 0.0, 0.22)
        return glue(peak_mid(lean(o, 0.7), 420, 5.0), 1.6)
    elif name == "finish_ricochet":
        # A round glancing off: a hard spang of struck plate, then the bent slug tumbling away, its flutter slowing as it falls in pitch.
        lay(pool("metal_hit", "hammer_0", "Dagger Axe Blade on Haft", top=14), 0.9, pitch=j(1.35, 0.12), hp=900, length=0.2, tau=0.035, at=late(7))
        lay(pool("shield_blocks/"), 0.35, late(7), pitch=1.3, hp=500, tau=0.025)
        m = int(0.42 * SR)
        k = F.tt(m)
        f = j(2100, 0.12) * np.exp(-k / j(0.5, 0.2)) + 500
        flutter = 0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(j(62, 0.2) * np.exp(-k / 0.45)) / SR)
        whine = F.svf(pink(m), f, 9.0) + 0.5 * F.svf(pink(m), f * 1.52, 9.0)     # breath on a pitch, not a tone
        add(o, F.norm(whine * flutter * F.env(m, 0.02, 0.12)), 0.006, 0.6)
        return glue(o, 1.4)
    elif name == "finish_pierce":
        # Over the rifle's own report: the round breaking the air, armour giving, a long rip of sky behind it.
        lay(pool("M_21P", "D_32P", top=7), 0.7, pitch=1.25, hp=600, length=0.3, tau=0.05, at=late(8))
        lay(pool("shot_01", "shot_02", "shot_03"), 0.7, late(8), pitch=1.15, hp=700, length=0.2, tau=0.035)
        lay(pool("metal_sheet_0", "metal_slam"), 0.45, 0.01, pitch=0.9, hp=350, length=0.4, tau=0.09)
        m = int(0.7 * SR)
        add(o, F.norm(F.svf(pink(m), 700 + 4200 * np.exp(-F.tt(m) / 0.16), 1.3) * F.env(m, 0.006, 0.17)), 0.008, 0.6)
        return glue(peak_mid(o, 900, 3.0), 1.9)
    elif name == "finish_scatter":
        # Both barrels: the second charge right on the first one's heels, brass and shot raining after.
        gun = pool("N_30P", "O_21P", "K_22P", top=7)
        lay(gun, 0.75, pitch=0.7, hp=75, length=0.5, tau=0.13)
        lay(gun, 1.0, j(0.052, 0.15), pitch=0.64, hp=75, length=0.7, tau=0.2)
        lay(pool("N_26P", "K_17P", top=7), 0.4, 0.06, pitch=0.7, hp=140, length=0.9, tau=0.25)
        for i in range(int(rng.integers(5, 8))):
            lay(pool("metal_falling_01", "tools_03", "keys_0", top=18), rng.uniform(0.06, 0.13), rng.uniform(0.22, 0.75), pitch=j(1.5, 0.2), hp=1800, length=0.07, tau=0.02)
        add(o, F.thump(n, j(150), j(60), 0.09, 0.018, 2.6), 0.05, 0.2)
        return glue(peak_mid(lean(o, 0.8), 520, 7.0), 2.0)
    elif name == "finish_cluster":
        # Bomblets: a tumble of separate cracks, near and far, none of them the big one.
        t = 0.0
        for i in range(int(rng.integers(6, 9))):
            far = rng.uniform(0, 1)
            lay(pool("bang_07", "bang_08", "bang_10", "bang_02", "shot_01", "shot_02", "fw_0", dur=(0.03, 1.2), top=14), 1.0 - 0.55 * far, t, pitch=j(1.25, 0.2), hp=130,
                lp=9000 - 6000 * far, length=0.35, tau=0.05 + 0.05 * far)
            t += rng.uniform(0.025, 0.1)
        add(o, F.particles(rng, n, 0.1, 0.7, 40, 700, 4500, 0.0008, 0.003, front=1.5), 0.0, 0.18)
        return glue(peak_mid(o, 500, 3.0), 1.8)
    elif name == "finish_afterburst":
        # The brew that was left goes up: a breath in, a hollow boom that opens wide, glass and drops coming down.
        m = int(0.07 * SR)
        add(o, F.norm(F.svf(pink(m), np.linspace(500, 2400, m), 1.4)) * np.linspace(0, 1, m) ** 2, 0.0, 0.35)
        at = 0.06
        lay(pool("cannon_01", "cannon_04", "bang_01", "bang_04"), 1.0, at, pitch=0.66, hp=70, length=1.1, tau=0.24)
        lay(pool("flare/"), 0.45, at, pitch=j(0.6, 0.1), hp=200, length=0.8, tau=0.24)
        add(o, F.hollow(rng, n, j(150), 5.0, 0.16), at, 0.45)
        lay(pool("ice_shatter/"), 0.3, at + 0.05, pitch=0.85, hp=1400, length=0.6, tau=0.2)
        add(o, F.droplets(rng, n, 0.3, 0.8, 16), 0.0, 0.2)
        add(o, F.thump(n, j(125), j(48), 0.18, 0.03, 2.6), at, 0.25)
        o *= np.clip(np.linspace(2.6, 0, n), 0, 1)
        return glue(peak_mid(lean(o, 0.78), 360, 6.0), 2.0)
    elif name == "finish_fire":
        # The burning ground breathing up again: a soft "fwuff", then it spits.
        lay(pool("flare/"), 0.9, pitch=j(0.7, 0.15), hp=170, length=0.6, tau=0.15, at=late(12))
        m = int(0.6 * SR)
        flick = 1 + 0.35 * F.norm(F.lp(F.white(rng, m), 14, 1))
        add(o, F.norm(F.svf(pink(m), 240 + 1500 * np.exp(-((F.tt(m) - 0.07) / 0.09) ** 2), 0.8, "low") * flick * F.env(m, j(0.03, 0.3), 0.13)), 0.0, 0.8)
        for i in range(int(rng.integers(5, 9))):
            lay(pool("fw_02", "fw_loop", cen=(1200, 9000), dur=(0.02, 0.4)), rng.uniform(0.15, 0.4), rng.uniform(0.08, 0.6), pitch=j(0.7, 0.25), hp=700, tau=0.012, length=0.05)
        return glue(o, 1.5)
    o = o * np.clip(np.linspace(2.5, 0, n), 0, 1)
    return glue(snap(o), 1.7)


def strike(F, rng, name, o, j, add, lay):
    """Enemy slams, struck objects and spells landing."""
    n = len(o)
    punches = lambda **k: pool("punches/", **k)
    if name == "slam_heavy":
        # A body's whole weight into the ground: a slap of the first contact, the drop, stone cracking, earth coming down.
        lay(pool("wood_slam", "metal_slam", "wood_close"), 0.9, pitch=0.58, hp=70, tau=0.2)
        lay(punches(lo=(0.45, 0.9), cen=(300, 2100)), 1.0, pitch=0.62, hp=75, tau=0.2)
        lay(pool("wood_breaking", "wood_cracking", top=14), 0.65, 0.01, pitch=0.5, hp=300, tau=0.14)
        lay(pool("cannon_01", "cannon_04", "bang_09"), 0.5, pitch=0.6, hp=60, lp=900, length=0.8, tau=0.22)
        add(o, F.particles(rng, n, 0.06, 0.6, 50, 350, 2600, 0.001, 0.005, front=1.6), 0.0, 0.4)
        add(o, F.thump(n, j(120), j(46), 0.2, 0.02, 2.4), 0.0, 0.45)
    elif name == "slam_light":
        # A limb, not a body: a quick thud with a scrape of claw and thrown dirt.
        lay(punches(lo=(0.4, 0.9), cen=(300, 2100)), 1.0, pitch=0.82, hp=95, tau=0.11)
        lay(pool("wood_hammer", "wood_hit_08", "wood_misc_07"), 0.7, pitch=0.8, hp=120, tau=0.08)
        m = int(0.22 * SR)
        add(o, F.norm(F.svf(F.pink(rng, m), np.linspace(1500, 500, m), 1.2) * F.env(m, 0.03, 0.07)), 0.03, 0.4)
        add(o, F.particles(rng, n, 0.02, 0.22, 18, 400, 1800, 0.0008, 0.004, front=1.5), 0.0, 0.28)
    elif name == "slam_water":
        # A mass of water thrown down: a flat slap, the sheet spreading, drops falling back.
        lay(pool("wet_towel/", dur=(0.2, 1)), 1.0, pitch=0.7, hp=90, tau=0.18)
        lay(pool("wet_squish/", dur=(0.1, 1), top=14), 0.55, 0.01, pitch=0.8, hp=350, length=0.4, tau=0.16)
        m = int(0.7 * SR)
        add(o, F.norm(F.svf(F.pink(rng, m), 3200 * np.exp(-F.tt(m) / 0.2) + 500, 0.8, "low") * F.env(m, 0.012, 0.18)), 0.0, 0.6)
        add(o, F.droplets(rng, n, 0.15, 0.55, 14), 0.0, 0.3)
        add(o, F.thump(n, j(140), j(62), 0.1, 0.015, 2.0), 0.0, 0.3)
    elif name == "beast_roar":
        # The Thornwarden: bark and lung. A groan of splitting timber inside a rough, falling bellow.
        m = int(1.1 * SR)
        t = F.tt(m)
        f = j(118, 0.05) * (1 + 0.35 * np.exp(-((t - 0.18) / 0.16) ** 2)) * (1 - 0.25 * np.clip((t - 0.4) / 0.7, 0, 1))
        f = f * (1 + 0.03 * F.norm(F.lp(F.white(rng, m), 28, 1)))
        voice = signal.sawtooth(2 * np.pi * np.cumsum(f) / SR) * (0.65 + 0.35 * np.sin(2 * np.pi * np.cumsum(f / 3) / SR))
        shape = np.clip(t / 0.07, 0, 1) * np.exp(-np.maximum(t - 0.45, 0) / 0.2)
        mouth = 0.5 * F.norm(F.svf(voice, 420 + 500 * np.exp(-((t - 0.25) / 0.2) ** 2), 3.0)) + 0.35 * F.norm(F.svf(voice, 1250, 4.0)) + 0.4 * F.norm(F.lp(voice, 380))
        add(o, F.norm(F.sat(mouth, 1.8) * shape), 0.0, 1.0)
        add(o, F.norm(F.svf(F.pink(rng, m), 900, 1.0) * shape), 0.0, 0.4)
        for i in range(3):
            lay(pool("wood_breaking", "wood_squeak", "wood_cracking", top=16), 0.3, 0.05 + i * j(0.17), pitch=0.42, hp=150, length=0.35, tau=0.16)
        return glue(o, 1.5)
    elif name == "jaw_snap":
        # Huge jaws: a hard clop of bone, teeth grating, spray off the lips.
        lay(pool("wood_hit_07", "wood_hit_08", "wood_hammer", "wood_close"), 1.0, pitch=0.62, hp=110, tau=0.09)
        lay(pool("shield_blocks/"), 0.6, 0.006, pitch=0.55, hp=200, tau=0.08)
        lay(pool("wood_cracking", top=14), 0.55, 0.012, pitch=0.6, hp=700, tau=0.07)
        lay(pool("wet_squish/", dur=(0.1, 1), top=14), 0.4, 0.03, pitch=0.75, hp=400, length=0.3, tau=0.12)
        add(o, F.thump(n, j(150), j(64), 0.09, 0.012, 2.2), 0.0, 0.35)
    elif name == "strike_metal":
        # A post or a module taking your blow: a real plate, clanking and buzzing in its frame.
        lay(pool("metal_hit", "metal_sheet_05", "metal_sheet_04", "hammer_0"), 0.9, pitch=j(0.8, 0.1), hp=300, length=0.4, tau=0.11)
        lay(pool("shield_blocks/"), 0.7, pitch=0.8, hp=180, tau=0.06)
        lay(punches(cen=(500, 2100)), 0.45, pitch=1.0, hp=130, tau=0.06)
        lay(pool("metal_falling_01", "tools_03", top=16), 0.2, j(0.08), hp=1200, length=0.15, tau=0.05)
    elif name == "strike_wood":
        # A pole, a pot, an old beast's part: a hollow knock and splinters.
        lay(pool("wood_hit_0", "wood_hammer", "wood_misc_08"), 1.0, pitch=j(0.95, 0.08), hp=160, tau=0.08)
        lay(pool("Axe Spear Blade on haft", "Spear Spear Haft on Haft", top=12), 0.6, pitch=0.85, hp=250, tau=0.06)
        lay(pool("wood_cracking", top=14), 0.45, 0.01, pitch=1.0, hp=900, length=0.15, tau=0.05)
    elif name == "hit_blunt":
        # A plain blunt blow (a parry's counter, thorned armour giving it back): short, hard, dry.
        lay(punches(lo=(0.3, 0.8), cen=(500, 2100)), 1.0, pitch=0.95, hp=110, tau=0.08)
        lay(pool("wood_hammer", "wood_hit_08", "wood_hit_05"), 0.65, pitch=0.95, hp=150, tau=0.06)
        lay(pool("shield_blocks/"), 0.3, pitch=1.1, hp=600, tau=0.03)
    elif name == "hit_shot":
        # A bolt with no element: a clean "pmf" of force, a short glassy edge.
        lay(punches(cen=(700, 2100)), 0.9, pitch=1.2, hp=160, tau=0.05)
        add(o, F.sweep_band(rng, n, 2800, 500, 1.4, F.env(n, 0.002, 0.06), src=F.pink(rng, n)), 0.0, 0.7)
        add(o, F.glass(rng, n, 1174.66, 0.07, 0.6, 0.002), 0.0, 0.25)
    elif name == "hit_spell_fire":
        # A burst of flame on a body: "fwoomp", a lick of fire, embers.
        lay(punches(lo=(0.3, 0.9), cen=(400, 2100)), 0.7, pitch=0.85, hp=100, tau=0.08)
        lay(pool("flare/"), 0.95, pitch=j(0.85, 0.12), hp=280, length=0.5, tau=0.16)
        m = int(0.5 * SR)
        add(o, F.norm(F.svf(F.pink(rng, m), 300 + 2600 * np.exp(-F.tt(m) / 0.07), 0.9, "low") * F.env(m, 0.006, 0.11)), 0.0, 0.8)
        for i in range(int(rng.integers(3, 6))):
            lay(pool("fw_02", "fw_loop", cen=(1200, 9000), dur=(0.02, 0.4)), rng.uniform(0.2, 0.4), rng.uniform(0.08, 0.4), pitch=j(0.75, 0.2), hp=800, tau=0.012, length=0.05)
    elif name == "hit_spell_water":
        # A slug of water breaking on it: slap, spray, drips.
        lay(pool("wet_towel/", dur=(0.2, 1)), 1.0, pitch=1.05, hp=160, tau=0.09)
        lay(pool("wet_squish/", dur=(0.05, 1), top=14), 0.5, 0.005, pitch=1.1, hp=600, length=0.25, tau=0.09)
        add(o, F.sweep_band(rng, n, 4200, 1100, 1.0, F.env(n, 0.004, 0.09), src=F.pink(rng, n)), 0.0, 0.55)
        add(o, F.droplets(rng, n, 0.08, 0.32, 9), 0.0, 0.4)
    elif name == "hit_spell_thunder":
        # Lightning grounding through it: a whip crack, a short rip of current, a little thunder.
        lay(pool("shot_01", "shot_02", "shot_03"), 1.0, pitch=1.05, hp=300, length=0.25, tau=0.045)
        add(o, F.zing(rng, n, j(3400), j(300), 0.07, 0.09), 0.0, 0.55)
        for i in range(int(rng.integers(5, 8))):
            lay(pool("fw_02", "fw_loop", cen=(1000, 9000), dur=(0.02, 0.4)), rng.uniform(0.35, 0.7), rng.uniform(0.03, 0.26), pitch=j(1.2, 0.25), hp=1200, tau=0.01, length=0.04)
        lay(pool("bang_07", "bang_02", "cannon_02"), 0.4, 0.015, pitch=0.8, hp=110, lp=900, length=0.6, tau=0.16)
    elif name == "hit_spell_dark":
        # The void biting: air sucked backwards into it, a hollow knock, a low sour note.
        m = int(0.075 * SR)
        add(o, F.norm(F.svf(F.pink(rng, m), np.linspace(700, 2600, m), 1.6)) * np.linspace(0, 1, m) ** 2.2, 0.0, 0.7)
        at = 0.07
        lay(punches(lo=(0.5, 0.95)), 0.9, at, pitch=0.7, hp=80, tau=0.13)
        add(o, F.hollow(rng, n, j(205), 7.0, 0.09), at, 0.6)
        for f, g in ((j(233.1, 0.01), 0.45), (j(329.6, 0.01), 0.3)):   # a tritone: wrong on purpose
            add(o, F.tone(n, [(0, f), (0.4, f * 0.86)], (1, 0.3, 0.12)) * F.env(n, 0.01, 0.13), at, g)
        lay(pool("ice_shatter/"), 0.16, at, pitch=0.35, hp=500, lp=3500, length=0.3, tau=0.1)
    elif name == "hit_spell_ground":
        # A thrown boulder: rock on a body, breaking up, gravel running off.
        lay(pool("wood_slam", "wood_hammer", "wood_hit_08"), 0.9, pitch=0.72, hp=110, tau=0.1)
        lay(punches(lo=(0.4, 0.9), cen=(300, 2100)), 0.9, pitch=0.8, hp=90, tau=0.11)
        lay(pool("ice_shatter/"), 0.95, 0.006, pitch=0.5, hp=500, lp=6500, length=0.4, tau=0.12)
        add(o, F.particles(rng, n, 0.05, 0.5, 44, 900, 5000, 0.001, 0.004, front=1.2), 0.0, 0.6)
    o = o * np.clip(np.linspace(2.5, 0, n), 0, 1)
    return glue(snap(o), 3.0 if name == "slam_heavy" else 1.7)


def status(F, rng, name, o, j, add, lay):
    """A status taking hold: a real material leads, a tuned gesture says which. Each keeps its own band and rhythm."""
    n = len(o)          # `o` is combat()'s buffer: lay() adds into it too

    def glide(f0, f1, dur, tau, harm=(1.0,), attack=0.008):
        m = int(dur * SR)
        return F.tone(m, [(0, f0), (dur * 0.8, f1)], harm) * F.env(m, attack, tau)

    if name == "status_burn":
        # Fire takes: a real flare catching, a low "whuff" of air sucked in, sap spitting.
        lay(pool("flare/"), 1.0, pitch=j(0.95, 0.15), hp=350, length=0.45, tau=0.15)
        m = int(0.4 * SR)
        t = F.tt(m)
        add(o, F.norm(F.svf(F.pink(rng, m), 300 + 1500 * np.exp(-((t - 0.05) / 0.05) ** 2), 1.0, "low") * F.env(m, 0.02, 0.09)), 0.0, 0.7)
        for i in range(int(rng.integers(3, 6))):
            lay(pool("fw_02", "fw_loop", cen=(1200, 9000), dur=(0.02, 0.4)), rng.uniform(0.25, 0.5), rng.uniform(0.06, 0.36), pitch=j(0.8, 0.2), hp=900, tau=0.012, length=0.05)
    elif name == "status_bleed":
        # A cut that stays open: a wet rip, then heavy drops.
        lay(pool("splatter/", cen=(1500, 9000), top=12), 0.9, pitch=j(0.95), hp=700, length=0.16, tau=0.06)
        lay(pool("wet_squish/", dur=(0.1, 1), top=12), 0.8, 0.012, pitch=j(0.9), hp=300, length=0.25, tau=0.09)
        at = j(0.17, 0.15)
        for _ in range(int(rng.integers(2, 4))):
            m = int(0.09 * SR)
            f = j(480, 0.2)
            add(o, F.tone(m, [(0, f), (0.03, f * 1.9)]) * F.env(m, 0.002, 0.016), at, rng.uniform(0.4, 0.6))
            lay(pool("wet_squish/", dur=(0.02, 1), top=16), 0.25, at, pitch=1.5, hp=900, length=0.05, tau=0.02)
            at += j(0.1, 0.3)
    elif name == "status_poison":
        # Sick and wet: a slurp dragged down, fat bubbles climbing out of it.
        lay(pool("wet_squish/", dur=(0.1, 1), top=14), 1.0, pitch=j(0.62), hp=180, lp=3500, length=0.4, tau=0.16)
        add(o, F.bubbles(rng, n, 0.05, 0.36, int(j(10, 0.25)), 260, 900), 0.0, 0.85)
        add(o, glide(j(330), j(200), 0.2, 0.06, (1, 0.4)), 0.0, 0.35)
    elif name == "status_chill":
        # Frost biting: real ice cracking in small plates, faster and higher, over one thin cold note.
        at, gap = 0.0, j(0.075, 0.15)
        for i in range(6):
            lay(pool("ice_shatter/"), 1.0 - 0.1 * i, at, pitch=0.8 + 0.09 * i, hp=1100, length=0.09, tau=0.028)
            at += gap * rng.uniform(0.7, 1.3)
            gap *= 0.8
        add(o, F.modal(rng, n, j(2637, 0.01), [1.0, 1.51, 2.37], [0.26, 0.17, 0.1], [1, .5, .3]), 0.0, 0.32)
    elif name == "status_spark":
        # One arc: a snap, dry real crackle, a buzz falling away.
        lay(pool("shot_02", "fw_02", dur=(0.03, 0.5)), 1.0, pitch=j(1.25), hp=1000, length=0.1, tau=0.02)
        for i in range(int(rng.integers(4, 7))):
            lay(pool("fw_02", "fw_loop", cen=(1000, 9000), dur=(0.02, 0.4)), rng.uniform(0.4, 0.8), 0.02 + 0.24 * rng.uniform(0, 1) ** 1.3, pitch=j(1.3, 0.25), hp=1300, tau=0.01, length=0.04)
        add(o, F.zing(rng, n, j(2900), j(520), 0.05, 0.06), 0.002, 0.55)
        add(o, F.norm(F.fm(n, j(420), j(110), 2.2)) * F.env(n, 0.002, 0.06), 0.0, 0.5)
    elif name == "jolt":
        # Three sparks at once: a hard double crack, the body seizing, arcs crawling off.
        for at in (0.0, j(0.05, 0.25)):
            lay(pool("shot_01", "shot_02", "shot_03"), 1.0, at, pitch=j(1.0), hp=350, length=0.2, tau=0.04)
        t = F.tt(n)
        jerk = F.norm(F.sat(F.fm(n, j(185), j(92), 3.2), 1.8)) * F.env(n, 0.002, 0.04, 0.13) * (0.75 + 0.25 * np.sign(np.sin(2 * np.pi * j(31) * t)))
        add(o, F.hp(jerk, 140), 0.0, 0.8)
        add(o, F.zing(rng, n, j(2400), 260, 0.11, 0.11), 0.0, 0.45)
        lay(pool("punches/", cen=(500, 2100)), 0.6, pitch=0.9, hp=110, tau=0.09)
        for i in range(int(rng.integers(6, 9))):
            lay(pool("fw_02", "fw_loop", cen=(1000, 9000), dur=(0.02, 0.4)), rng.uniform(0.35, 0.7), rng.uniform(0.1, 0.45), pitch=j(1.1, 0.25), hp=1000, tau=0.012, length=0.05)
    elif name == "status_exposed":
        # Guard splitting: plate cracks, runs, and chips drop.
        lay(pool("shield_blocks/"), 0.8, pitch=j(1.1), hp=400, tau=0.05)
        lay(pool("wood_cracking", "wood_breaking", top=12), 1.0, pitch=j(0.95), hp=600, length=0.2, tau=0.07)
        lay(pool("wood_cracking", "splatter/", top=12), 0.7, j(0.07, 0.25), pitch=j(1.15), hp=900, length=0.15, tau=0.04)
        for i in range(int(rng.integers(3, 5))):
            lay(pool("metal_falling_01", "misc_12", "misc_14", top=16), rng.uniform(0.2, 0.4), rng.uniform(0.13, 0.36), pitch=j(1.0, 0.2), hp=1400, length=0.08, tau=0.025)
    elif name == "status_on":
        # Any other debuff (Blind, Hush): the old sour two-note drop, in a muffling cloth.
        f = j(620, 0.04)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.7, pitch=0.8, hp=200, lp=2200, tau=0.08)
        add(o, F.ring(rng, n, f, 0.09), 0.0, 0.7)
        add(o, F.ring(rng, n, f * 0.84, 0.17), j(0.075, 0.1), 0.85)
        add(o, F.sweep_band(rng, n, 2600, 900, 1.2, F.env(n, 0.03, 0.09), src=F.pink(rng, n)), 0.0, 0.25)
    elif name == "status_numb":
        # The old one's shape kept: a muffled swell sagging in pitch. Now with a body going slack under it.
        add(o, glide(j(240, 0.04), j(130, 0.04), 0.6, 0.2, (1, 0.45, 0.2), 0.02), 0.0, 1.0)
        add(o, F.norm(F.svf(F.pink(rng, n), 600 * np.exp(-F.tt(n) / 0.2) + 200, 1.3, "low") * F.env(n, 0.01, 0.17)), 0.0, 0.5)
        lay(pool("wet_towel/", dur=(0.2, 1)), 0.6, pitch=0.6, hp=110, lp=1200, tau=0.14)
        lay(pool("ice_shatter/"), 0.14, pitch=0.5, hp=700, lp=3500, length=0.2, tau=0.05)
    elif name == "status_weaken":
        # The old falling tone and its fifth, kept; the sigh is real air now.
        add(o, glide(j(520, 0.04), j(210, 0.04), 0.5, 0.18, (1, 0.2), 0.015), 0.0, 0.9)
        add(o, glide(j(780, 0.04), j(330, 0.04), 0.45, 0.15, (1,), 0.015), 0.0, 0.42)
        lay(pool("Heavy Arrow Passby", "Bolt Passby", dur=(0.12, 1), top=12), 0.5, 0.02, pitch=j(0.6), hp=350, lp=4000, length=0.4, tau=0.17)
    elif name == "guard_up":
        # The old airy rise, kept, with a shield's frame snapping firm at the top of it.
        m = int(0.3 * SR)
        add(o, F.sweep_band(rng, m, j(500), j(2200), 1.2, F.bell(m, 0.5, 2.0), src=F.pink(rng, m)), 0.0, 0.8)
        add(o, glide(j(320, 0.04), j(760, 0.04), 0.26, 0.1, (1, 0.25), 0.02), 0.0, 0.5)
        lay(pool("shield_blocks/", "wood_hit_05", "wood_hit_08"), 0.4, 0.015, pitch=j(1.15), hp=250, lp=3500, tau=0.035)
        add(o, F.thump(n, 110, 140, 0.06, 0.02, 1.0), 0.0, 0.2)
    o = o * np.clip(np.linspace(2.5, 0, n), 0, 1)
    return glue(o, 1.3)


def swing_take(pick, src, pitch, length, peak):
    """A recorded swing: the takes are mostly wind rumble, so cut below 250 Hz and find the pass itself."""
    ev = []
    for p in sorted({e["p"] for e in catalogue() if any(s in e["p"] for s in src)}):
        x, _ = _load(p)
        y = _f("high", x, 250)
        h = int(0.01 * SR)
        e = 20 * np.log10(np.sqrt((y[:len(y) // h * h].reshape(-1, h) ** 2).mean(1)) + 1e-7)
        for k in signal.find_peaks(e, height=e.max() - 12, distance=30, prominence=8)[0]:
            ev.append((p, k * h))
    p, c = pick(ev)
    y = _f("high", _load(p)[0], 250)
    a0 = c - int(peak * pitch * SR)
    s = y[max(0, a0):c + int((length - peak) * pitch * SR) + 480]
    s = np.pad(s, (max(0, -a0), 0))
    s = np.interp(np.arange(0, len(s) - 1, pitch), np.arange(len(s)), s)
    m = int(length * SR)
    s = np.pad(s, (0, max(0, m - len(s))))[:m]
    t = np.arange(m) / SR
    s *= np.where(t < peak, (t / peak) ** 1.6, np.cos(0.5 * np.pi * np.clip((t - peak) / (length - peak), 0, 1)) ** 1.5)
    return s / (np.abs(s).max() + 1e-9)
