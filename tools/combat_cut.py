#!/usr/bin/env python3
"""Cuts the COMBAT trailer (step 594): how a fight works, eight kinds of weapon, seven grades, six pairs of statuses.

The same cutter, music and finish as the gameplay trailer (tools/trailer_cut.py), with tables of its own. Its fights are recorded by
tools/sh/trailer_combat.sh (tools/trailer_combat.gd: a pilot that moves as a player does) and blended by tools/sh/trailer_blur.sh.
Every fact in the words is checked against docs/gdd/04 and Tuning. Usage: python3 tools/combat_cut.py <clip dir> <out.mp4>
"""
import trailer_cut as t

# The quiet bar is shorter than in the other trailer: the drop comes on beat 8, the silent break on 84-88, the last bar line on 128.
t.MUSIC_PARTS = [(24, 88), (136, 184), (200, 228)]
t.OPENING = []
t.TITLE_CLIP = "c_last@1"
# (take, beats, start in seconds after its REC mark, level of its own sound). Each start is an event from the take's log minus whole
# beats, so parries, kills and reactions land on the music.
t.CUT = [
    ("c_read@1", 8, 0.24, -30),        # circle, the red ring, out of it, back in on the drop
    ("c_read@4", 4, 4.76, -31),
    ("c_parry@3", 8, 0.70, -30),       # three parries, the third a Counterburst
    ("c_charge@1", 4, 1.15, -31),
    ("c_rifle@2", 4, 1.10, -32),
    ("c_twin@1", 4, 2.94, -32),
    ("c_spear@2", 4, 0.71, -32),
    ("c_axe@1", 4, 2.92, -32),
    ("c_hammer@3", 4, 1.62, -32),
    ("c_shot@6", 4, 1.71, -32),
    ("c_lob@1", 4, -0.05, -32),
    ("c_talons@2", 4, 2.23, -32),
    ("c_staff@1", 4, 0.40, -32),
    ("c_row", 8, 0.80, -38),           # one Lance, seven grades, in a row
    ("c_tiers@1", 4, 0.01, -31),       # the grade changes on every second beat; Gamma from another take, where it comes on time
    ("c_tiers@8", 2, 2.05, -31),
    ("c_tiers@1", 10, 3.09, -31),
    ("c_shatter@4", 8, 0.04, -31),     # frost in the silent break, Shatter on the drop
    ("c_conduct@1", 4, 0.89, -31),
    ("c_blight@1", 4, 0.78, -31),
    ("c_sunder@1", 4, 0.71, -31),
    ("c_arc@2", 4, 0.71, -31),
    ("c_overload@1", 4, 1.13, -31),
    ("c_mob@5", 4, -0.30, -30),
    ("c_last@2", 4, 2.17, -30),
    ("c_twin@2", 4, 2.72, -30),
    ("c_star@2", 4, 0.20, -30),
    ("title", 12, 0.00, -99),
]
t.CAPTIONS = [
    (1, 8, "READ THE WARNING"),
    (8, 12, "THEN MAKE IT PAY"),
    (12, 20, "PARRY AT THE LAST MOMENT", "Three in a row: a Counterburst staggers the crowd"),
    (20, 24, "HOLD FOR A CHARGED BLOW"),
    (24, 28, "NEVER STAND STILL"),
    (28, 32, "SLASH", "Longblade  ·  Twinblades  ·  Greatblade  ·  Thin Axe"),
    (32, 36, "PIERCE", "Spear  ·  Rapier  ·  Lance"),
    (36, 40, "BLUNT", "Double-Head Axe  ·  Honed Axe"),
    (40, 44, "CRUSH", "Warhammer  ·  Mace  ·  Flail"),
    (44, 48, "SHOT", "Handcannon  ·  Rifle  ·  Scattergun"),
    (48, 52, "BLAST", "Launcher  ·  Lobber  ·  Burner"),
    (52, 56, "FORCE", "Gauntlets  ·  Talons  ·  Breakers"),
    (56, 60, "CAST", "Staff  ·  Wand"),
    (60, 68, "EVERY WEAPON HAS SEVEN GRADES"),
    (68, 70, "ALPHA"), (70, 72, "BETA"), (72, 74, "GAMMA"), (74, 76, "DELTA"), (76, 78, "EPSILON"), (78, 80, "ZETA"),
    (80, 84, "OMEGA", "21 times the base attack of Alpha"),
    (84, 88, "LEAVE A STATUS. ADD ANOTHER.", "Burn  ·  Poison  ·  Chill  ·  Shock  ·  Bleed  ·  Weaken  ·  Exposed"),
    (88, 92, "SHATTER", "Chill + Burn"),
    (92, 96, "CONDUCT", "Shock + Chill"),
    (96, 100, "BLIGHT FLARE", "Poison + Burn"),
    (100, 104, "SUNDER", "Weaken + Exposed"),
    (104, 108, "ARC BLEED", "Shock + Bleed"),
    (108, 112, "OVERLOAD", "Shock + Burn"),
    (116, 128, "FIND YOUR FIGHT"),
]
t.HITS = {8: 0.6, 28: 0.35, 60: 0.35, 80: 0.45, 88: 0.55, 112: 0.5, 128: 0.7}
t.RISERS = {8: 0.45, 88: 0.4, 112: 0.35}

if __name__ == "__main__":
    t.main()
