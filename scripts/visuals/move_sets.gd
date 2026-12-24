class_name MoveSets
extends RefCounted
## Each weapon family's own moves (docs/art/README.md §7, Weapon move sets): which keyed action
## every hit of its combo plays, its finisher, the wind-up held while charging, the charged
## release, and how long each takes. The poses use CreatureModel's channels (see
## CreatureModel.KEYS) plus these, added for weapons:
##   off_yaw (other arm sweep, + = toward the right, across the body), blade (the held weapon's
##   pitch in the hand; blade = arm + lean holds it level: the lean tips the whole arm down, so a
##   thrust that leans in tips the weapon back up by as much),
##   edge (the weapon's roll in the hand, so the cutting edge leads: swords cut with +-X, axes and hammers
##   with -Y; about +-1.57 for a sweep with an axe or a downright cut with a sword; mirrored in the off hand),
##   spin (the whole body turns about its feet, + = to the left; a full turn ends at TAU),
##   air (m: the whole body leaves the ground, feet and all).
## The feel of each family comes from its timing as much as its shapes: light weapons snap
## (short anticipation, contact early), heavy ones load up (long, deep anticipation, contact
## late, a big squash on landing and a long recovery).
## A swing is keyed cocked → CONTACT → follow-through: "in" to a contact pose straight ahead at arm's
## length, "out" past it, so the blow lands at full speed in front (thrusts: at full stretch). `arm` may pass
## PI to go right round (fl_over). Check paths with tools/swing_trace.gd (tests/unit/test_swing_paths.gd).
## One-handed families swing with one arm: `off` stays low or goes back as a counterweight, and never
## follows the weapon arm overhead (tests/unit/test_one_hand_swing.gd).

## family → {combo: actions for the hits before the last (repeating), finisher, windup (held
## while charging), charge (the charged release), shot (guns), dual (a blade in each hand), spell (how it
## casts, for a weapon you cast with)}.
const FAMILIES := {
	"Longblade": {"combo": ["lb_cut", "lb_back", "lb_thrust"], "finisher": "lb_rise",
		"windup": "lb_windup", "charge": "lb_charge"},
	"Twinblades": {"combo": ["tw_r", "tw_l", "tw_r2", "tw_l2", "tw_spin"], "finisher": "tw_cross",
		"windup": "tw_windup", "charge": "tw_whirl", "dual": true},
	"Greatblade": {"combo": ["gb_sweep", "gb_back"], "finisher": "gb_slam",
		"windup": "gb_windup", "charge": "gb_slam"},
	"Double-Head Axe": {"combo": ["da_chop", "da_upper"], "finisher": "da_spin",
		"windup": "da_windup", "charge": "da_spin"},
	"Honed Axe": {"combo": ["ha_chop", "ha_chop2"], "finisher": "ha_leap",
		"windup": "ha_windup", "charge": "ha_leap"},
	"Thin Axe": {"combo": ["ta_reach", "ta_reach2", "ta_low"], "finisher": "ta_lunge",
		"windup": "ta_windup", "charge": "ta_lunge"},
	"Handcannon": {"shot": "hc_shot", "windup": "gun_windup"},
	"Rifle": {"shot": "rf_shot", "windup": "gun_windup"},
	"Scattergun": {"shot": "sg_shot", "windup": "gun_windup"},
	"Spear": {"combo": ["sp_thrust", "sp_high", "sp_sweep"], "finisher": "sp_drive",
		"windup": "sp_windup", "charge": "sp_drive"},
	"Rapier": {"combo": ["rp_jab", "rp_lunge", "rp_jab", "rp_stab"], "finisher": "rp_fleche",
		"windup": "rp_windup", "charge": "rp_fleche"},
	"Lance": {"combo": ["ln_thrust", "ln_drive"], "finisher": "ln_charge",
		"windup": "ln_windup", "charge": "ln_charge"},
	"Warhammer": {"combo": ["wh_side", "wh_over"], "finisher": "wh_quake",
		"windup": "wh_windup", "charge": "wh_quake"},
	"Mace": {"combo": ["mc_down", "mc_back", "mc_up"], "finisher": "mc_crash",
		"windup": "mc_windup", "charge": "mc_crash"},
	"Flail": {"combo": ["fl_whirl", "fl_back", "fl_over"], "finisher": "fl_orbit",
		"windup": "fl_windup", "charge": "fl_orbit"},
	"Launcher": {"shot": "la_shot", "windup": "blast_windup"},
	"Lobber": {"shot": "lo_shot", "windup": "blast_windup"},
	"Burner": {"shot": "bn_shot", "windup": "blast_windup"},
	"Gauntlets": {"combo": ["gt_jab", "gt_cross", "gt_hook", "gt_upper"], "finisher": "gt_smash",
		"windup": "gt_windup", "charge": "gt_burst", "dual": true},
	"Talons": {"combo": ["tl_r", "tl_l", "tl_r", "tl_l", "tl_low", "tl_rise"], "finisher": "tl_pounce",
		"windup": "tl_windup", "charge": "tl_pounce", "dual": true},
	"Staff": {"combo": ["st_sweep", "st_back"], "finisher": "st_plant",
		"windup": "st_windup", "charge": "st_plant", "spell": "st_cast"},
	"Wand": {"combo": ["wd_flick", "wd_back"], "finisher": "wd_star",
		"windup": "wd_windup", "charge": "wd_volley", "spell": "wd_cast"},
	"Breakers": {"combo": ["br_hammer", "br_drive"], "finisher": "br_pound",
		"windup": "br_windup", "charge": "br_pound", "dual": true},
}
## Anything else (a weapon without its own set, enemies): the shared swings.
const DEFAULT := {"combo": ["attack", "attack2"], "finisher": "charge", "windup": "windup",
	"charge": "charge", "shot": "shoot", "spell": "cast"}

const KEYS := {
	# --- Longblade: a cut down from the right shoulder, a level backhand, a straight thrust, and a
	# rising slash finisher that lifts the body onto its toes.
	"lb_thrust": [
		[0.18, {"arm": 0.4, "blade": 0.35, "lunge": -0.12, "twist": -0.5, "sq": -0.1, "lean": -0.05, "stance": 0.2, "off": 0.4}, "io"],
		[0.3, {"arm": -1.3, "blade": -1.0, "lunge": 0.55, "twist": 0.35, "lean": 0.3, "sq": 0.12, "stance": 0.45, "off": 0.5}, "out"],
		[0.6, {"arm": -1.25, "blade": -0.99, "lunge": 0.6, "twist": 0.3, "lean": 0.26, "stance": 0.45, "off": 0.45}, "out"],
		[1.0, {}, "io"]],
	"lb_cut": [
		[0.16, {"arm": -2.2, "blade": -0.9, "edge": 0.8, "arm_yaw": -0.9, "twist": -0.4, "sq": -0.08, "lunge": -0.05, "lean": -0.06, "stance": 0.12, "off": 0.3}, "io"],
		[0.32, {"arm": -1.2, "blade": -1.1, "edge": 0.8, "arm_yaw": 0.05, "twist": 0.1, "sq": 0.1, "lunge": 0.25, "lean": 0.18, "stance": 0.3, "off": -0.2}, "in"],
		[0.62, {"arm": -0.4, "blade": -0.6, "edge": 0.8, "arm_yaw": 1.2, "twist": 0.5, "lunge": 0.34, "lean": 0.2, "stance": 0.3, "off": -0.5}, "out"],
		[1.0, {}, "io"]],
	"lb_back": [
		[0.16, {"arm": -1.1, "blade": -1.2, "arm_yaw": 1.4, "twist": 0.45, "sq": -0.08, "lunge": -0.04, "lean": -0.05, "stance": 0.12, "off": -0.4}, "io"],
		[0.32, {"arm": -1.25, "blade": -1.15, "arm_yaw": -0.05, "twist": -0.1, "sq": 0.1, "lunge": 0.25, "lean": 0.12, "stance": 0.3, "off": 0.2}, "in"],
		[0.62, {"arm": -1.35, "blade": -1.15, "arm_yaw": -1.4, "twist": -0.55, "lunge": 0.34, "lean": 0.12, "stance": 0.3, "off": 0.5}, "out"],
		[1.0, {}, "io"]],
	"lb_rise": [
		[0.24, {"arm": 0.2, "blade": 0.0, "edge": -0.8, "arm_yaw": -1.0, "twist": -0.5, "lean": 0.12, "sq": -0.16, "rise": -0.05, "stance": 0.3, "head": 0.1, "off": 0.3}, "io"],
		[0.38, {"arm": -1.2, "blade": -0.95, "edge": -0.8, "arm_yaw": 0.0, "twist": 0.1, "lean": 0.05, "sq": 0.14, "rise": 0.04, "air": 0.05, "lunge": 0.3, "stance": 0.25, "head": -0.1, "off": 0.1}, "in"],
		[0.68, {"arm": -2.5, "blade": -0.9, "edge": -0.8, "arm_yaw": 0.8, "twist": 0.5, "lean": -0.12, "sq": 0.08, "rise": 0.04, "air": 0.08, "lunge": 0.32, "stance": 0.2, "head": -0.25, "off": 0.5}, "out"],
		[1.0, {}, "io"]],

	# The shared wind-up and overhead slam, one-handed: the free arm stays low and back.
	"lb_windup": [
		[0.35, {"arm": -2.5, "blade": -0.3, "edge": 1.57, "arm_yaw": -0.3, "off": 0.35, "lean": -0.22, "sq": -0.14, "lunge": -0.12, "twist": -0.3, "head": 0.1, "stance": 0.25}, "io"],
		[1.0, {"arm": -2.6, "blade": -0.3, "edge": 1.57, "arm_yaw": -0.35, "off": 0.4, "lean": -0.26, "sq": -0.17, "lunge": -0.14, "twist": -0.34, "head": 0.12, "stance": 0.28}, "io"]],
	"lb_charge": [
		[0.24, {"arm": -2.9, "blade": -0.3, "edge": 1.57, "off": 0.2, "lean": -0.28, "sq": -0.13, "rise": -0.04, "lunge": -0.08, "head": -0.2, "stance": 0.2}, "io"],
		[0.42, {"arm": -1.2, "blade": -1.15, "edge": 1.57, "off": 0.4, "lean": 0.25, "sq": 0.12, "lunge": 0.4, "stance": 0.35}, "in"],
		[0.62, {"arm": -0.6, "blade": -0.85, "edge": 1.57, "off": 0.7, "lean": 0.4, "sq": -0.12, "rise": -0.05, "lunge": 0.48, "head": 0.15, "stance": 0.4}, "out"],
		[0.78, {"arm": -0.6, "blade": -0.85, "edge": 1.57, "off": 0.6, "lean": 0.36, "sq": -0.05, "lunge": 0.46, "head": 0.1, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],

	# --- Twinblades: a figure of eight: each hand cuts down and in, then back up and out, a whirl with
	# both arms out, and a cross slash (both blades come down in an X).
	"tw_r": [
		[0.14, {"arm": -1.9, "blade": -1.0, "edge": 0.8, "arm_yaw": -0.8, "twist": -0.3, "sq": -0.05, "off": -0.7, "off_yaw": -0.3, "stance": 0.15}, "io"],
		[0.3, {"arm": -1.2, "blade": -1.1, "edge": 0.8, "arm_yaw": 0.1, "twist": 0.1, "lunge": 0.18, "lean": 0.14, "sq": 0.06, "off": -0.6, "off_yaw": -0.3, "stance": 0.25}, "in"],
		[0.6, {"arm": -0.7, "blade": -0.8, "edge": 0.8, "arm_yaw": 1.0, "twist": 0.4, "lunge": 0.22, "lean": 0.12, "off": -0.6, "off_yaw": -0.3, "stance": 0.25}, "out"],
		[1.0, {}, "io"]],
	"tw_l": [
		[0.14, {"off": -1.9, "blade": -1.0, "edge": 0.8, "off_yaw": -0.8, "twist": 0.3, "sq": -0.05, "arm": -0.7, "arm_yaw": -0.3, "stance": 0.15}, "io"],
		[0.3, {"off": -1.2, "blade": -1.1, "edge": 0.8, "off_yaw": 0.1, "twist": -0.1, "lunge": 0.18, "lean": 0.14, "sq": 0.06, "arm": -0.6, "arm_yaw": -0.3, "stance": 0.25}, "in"],
		[0.6, {"off": -0.7, "blade": -0.8, "edge": 0.8, "off_yaw": 1.0, "twist": -0.4, "lunge": 0.22, "lean": 0.12, "arm": -0.6, "arm_yaw": -0.3, "stance": 0.25}, "out"],
		[1.0, {}, "io"]],
	"tw_r2": [
		[0.14, {"arm": -0.6, "blade": -0.8, "edge": 0.8, "arm_yaw": 1.1, "twist": 0.3, "sq": -0.06, "off": -0.7, "off_yaw": -0.3, "stance": 0.2}, "io"],
		[0.3, {"arm": -1.2, "blade": -1.0, "edge": 0.8, "arm_yaw": 0.0, "twist": -0.05, "lunge": 0.2, "lean": 0.1, "sq": 0.08, "off": -0.7, "off_yaw": -0.3, "stance": 0.25}, "in"],
		[0.6, {"arm": -1.8, "blade": -1.0, "edge": 0.8, "arm_yaw": -1.0, "twist": -0.4, "lunge": 0.22, "lean": 0.04, "off": -0.6, "off_yaw": -0.3, "stance": 0.25}, "out"],
		[1.0, {}, "io"]],
	"tw_l2": [
		[0.14, {"off": -0.6, "blade": -0.8, "edge": 0.8, "off_yaw": 1.1, "twist": -0.3, "sq": -0.06, "arm": -0.7, "arm_yaw": -0.3, "stance": 0.2}, "io"],
		[0.3, {"off": -1.2, "blade": -1.0, "edge": 0.8, "off_yaw": 0.0, "twist": 0.05, "lunge": 0.2, "lean": 0.1, "sq": 0.08, "arm": -0.7, "arm_yaw": -0.3, "stance": 0.25}, "in"],
		[0.6, {"off": -1.8, "blade": -1.0, "edge": 0.8, "off_yaw": -1.0, "twist": 0.4, "lunge": 0.22, "lean": 0.04, "arm": -0.6, "arm_yaw": -0.3, "stance": 0.25}, "out"],
		[1.0, {}, "io"]],
	"tw_spin": [
		[0.14, {"arm": -1.4, "blade": -1.4, "arm_yaw": -1.4, "off": -1.4, "off_yaw": -1.4, "twist": -0.3, "spin": -0.35, "sq": -0.1}, "io"],
		[0.62, {"arm": -1.4, "blade": -1.4, "arm_yaw": -1.4, "off": -1.4, "off_yaw": -1.4, "spin": TAU, "air": 0.1, "sq": 0.08}, "io"],
		[1.0, {"spin": TAU}, "io"]],
	"tw_cross": [
		[0.25, {"arm": -2.6, "blade": -0.8, "edge": 0.8, "arm_yaw": -0.6, "off": -2.6, "off_yaw": -0.6, "lean": -0.2, "sq": -0.12, "lunge": -0.06, "head": -0.2, "stance": 0.2}, "io"],
		[0.4, {"arm": -1.2, "blade": -1.1, "edge": 0.8, "arm_yaw": 0.2, "off": -1.2, "off_yaw": 0.2, "lean": 0.22, "sq": 0.06, "lunge": 0.42, "head": 0.1, "stance": 0.4}, "in"],
		[0.7, {"arm": -0.6, "blade": -0.8, "edge": 0.8, "arm_yaw": 0.9, "off": -0.6, "off_yaw": 0.9, "lean": 0.3, "sq": -0.1, "lunge": 0.5, "head": 0.1, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],
	"tw_windup": [
		[0.35, {"arm": -1.6, "arm_yaw": 0.6, "off": -1.6, "off_yaw": 0.6, "sq": -0.14, "lean": 0.1, "lunge": -0.1, "stance": 0.3, "twist": -0.2}, "io"],
		[1.0, {"arm": -1.7, "arm_yaw": 0.65, "off": -1.7, "off_yaw": 0.65, "sq": -0.17, "lean": 0.12, "lunge": -0.12, "stance": 0.32, "twist": -0.24}, "io"]],
	"tw_whirl": [
		[0.1, {"arm": -1.4, "blade": -1.4, "arm_yaw": -1.4, "off": -1.4, "off_yaw": -1.4, "sq": 0.1, "spin": -0.2}, "out"],
		[0.72, {"arm": -1.4, "blade": -1.4, "arm_yaw": -1.4, "off": -1.4, "off_yaw": -1.4, "spin": 2.0 * TAU, "air": 0.3, "sq": 0.12}, "io"],
		[1.0, {"spin": 2.0 * TAU}, "io"]],

	# --- Greatblade: two-handed. Deep, slow wind-ups and wide sweeps that drag the body round,
	# then an overhead slam that crushes the body into the ground.
	"gb_sweep": [
		[0.3, {"arm": -1.9, "blade": -1.0, "edge": 0.35, "arm_yaw": -1.5, "off": -0.9, "off_yaw": 1.2, "twist": -0.8, "lean": -0.12, "sq": -0.12, "lunge": -0.12, "stance": 0.35, "head": 0.05}, "io"],
		[0.44, {"arm": -1.2, "blade": -1.15, "edge": 0.25, "arm_yaw": 0.0, "off": -0.9, "off_yaw": 0.2, "twist": 0.1, "lean": 0.18, "sq": 0.08, "lunge": 0.38, "stance": 0.5}, "in"],
		[0.76, {"arm": -1.3, "blade": -1.15, "edge": 0.1, "arm_yaw": 1.5, "off": -0.7, "off_yaw": -1.0, "twist": 0.85, "lean": 0.2, "sq": -0.05, "lunge": 0.5, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"gb_back": [
		[0.28, {"arm": -0.9, "blade": -1.05, "edge": 0.3, "arm_yaw": 1.5, "off": -0.6, "off_yaw": -1.2, "twist": 0.8, "lean": -0.05, "sq": -0.12, "lunge": -0.05, "stance": 0.35}, "io"],
		[0.42, {"arm": -1.25, "blade": -1.1, "edge": 0.3, "arm_yaw": 0.0, "off": -1.0, "off_yaw": 0.2, "twist": -0.05, "lean": 0.15, "sq": 0.1, "lunge": 0.38, "stance": 0.5}, "in"],
		[0.74, {"arm": -1.9, "blade": -1.1, "edge": 0.4, "arm_yaw": -1.4, "off": -1.1, "off_yaw": 1.2, "twist": -0.85, "lean": 0.05, "lunge": 0.45, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"gb_slam": [
		[0.34, {"arm": -2.9, "blade": -0.3, "edge": 1.57, "off": -2.9, "lean": -0.3, "sq": 0.12, "rise": 0.08, "lunge": -0.1, "head": -0.3, "stance": 0.25}, "io"],
		[0.46, {"arm": -0.95, "blade": -1.0, "edge": 1.57, "off": -0.95, "lean": 0.36, "sq": -0.12, "rise": -0.04, "lunge": 0.55, "head": 0.2, "stance": 0.5}, "in"],
		[0.52, {"arm": -0.95, "blade": -0.98, "edge": 1.57, "off": -0.95, "lean": 0.38, "sq": -0.2, "rise": -0.06, "lunge": 0.55, "head": 0.25, "stance": 0.5}, "out"],
		[0.8, {"arm": -0.95, "blade": -1.0, "edge": 1.57, "off": -0.95, "lean": 0.34, "sq": -0.08, "lunge": 0.55, "head": 0.2, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"gb_windup": [
		[0.35, {"arm": -2.6, "blade": -0.4, "edge": 1.57, "arm_yaw": -0.4, "off": -2.4, "off_yaw": 0.6, "twist": -0.5, "lean": -0.15, "sq": -0.12, "lunge": -0.1, "stance": 0.35}, "io"],
		[1.0, {"arm": -2.7, "blade": -0.4, "edge": 1.57, "arm_yaw": -0.45, "off": -2.5, "off_yaw": 0.65, "twist": -0.56, "lean": -0.18, "sq": -0.15, "lunge": -0.12, "stance": 0.38}, "io"]],

	# --- Double-Head Axe: a diagonal chop, then straight back up the same line with the other bit, and
	# a full spin with the axe held out (it hits all round, so it looks it).
	"da_chop": [
		[0.28, {"arm": -2.5, "blade": -0.6, "edge": -0.75, "arm_yaw": -0.8, "off": 0.3, "twist": -0.45, "lean": -0.2, "sq": -0.12, "lunge": -0.08, "stance": 0.3}, "io"],
		[0.42, {"arm": -1.15, "blade": -1.1, "edge": -0.75, "arm_yaw": 0.05, "off": 0.5, "twist": 0.1, "lean": 0.22, "sq": -0.04, "lunge": 0.36, "stance": 0.45, "head": 0.1}, "in"],
		[0.72, {"arm": -0.3, "blade": -0.55, "edge": -0.75, "arm_yaw": 1.1, "off": 0.5, "twist": 0.5, "lean": 0.28, "sq": -0.12, "lunge": 0.42, "stance": 0.45, "head": 0.1}, "out"],
		[1.0, {}, "io"]],
	"da_upper": [
		[0.26, {"arm": -0.2, "blade": -0.4, "edge": -0.75, "arm_yaw": 1.1, "off": -0.4, "twist": 0.5, "lean": 0.2, "sq": -0.14, "stance": 0.35}, "io"],
		[0.4, {"arm": -1.2, "blade": -1.0, "edge": -0.75, "arm_yaw": 0.0, "off": 0.2, "twist": 0.0, "lean": 0.08, "sq": 0.1, "rise": 0.04, "lunge": 0.28, "stance": 0.35, "head": -0.1}, "in"],
		[0.7, {"arm": -2.4, "blade": -0.8, "edge": -0.75, "arm_yaw": -0.9, "off": 0.45, "twist": -0.5, "lean": -0.12, "sq": 0.08, "rise": 0.05, "lunge": 0.32, "stance": 0.3, "head": -0.18}, "out"],
		[1.0, {}, "io"]],
	"da_spin": [
		[0.22, {"arm": -1.35, "blade": -1.35, "edge": -1.57, "arm_yaw": -1.5, "off": 0.5, "twist": -0.6, "spin": -0.5, "sq": -0.12, "lean": 0.05, "stance": 0.4}, "io"],
		[0.7, {"arm": -1.35, "blade": -1.35, "edge": -1.57, "arm_yaw": -1.5, "off": 0.5, "twist": 0.2, "spin": TAU + 0.3, "sq": 0.05, "lean": 0.05, "lunge": 0.2, "stance": 0.45}, "io"],
		[1.0, {"spin": TAU}, "io"]],
	"da_windup": [
		[0.35, {"arm": -1.2, "blade": -1.2, "edge": -1.57, "arm_yaw": -1.6, "off": 0.4, "twist": -0.8, "spin": -0.6, "sq": -0.14, "lean": 0.1, "lunge": -0.05, "stance": 0.4}, "io"],
		[1.0, {"arm": -1.25, "blade": -1.25, "edge": -1.57, "arm_yaw": -1.7, "off": 0.45, "twist": -0.86, "spin": -0.68, "sq": -0.17, "lean": 0.12, "lunge": -0.06, "stance": 0.42}, "io"]],

	# --- Honed Axe: overhead chops straight into the ground, then a leap that comes down axe
	# first.
	"ha_chop": [
		[0.28, {"arm": -2.9, "blade": -0.3, "off": 0.3, "lean": -0.25, "sq": -0.1, "rise": 0.02, "lunge": -0.08, "head": -0.2, "stance": 0.25}, "io"],
		[0.4, {"arm": -1.05, "blade": -1.15, "off": 0.6, "lean": 0.3, "sq": -0.08, "lunge": 0.35, "head": 0.15, "stance": 0.4}, "in"],
		[0.52, {"arm": -0.6, "blade": -1.0, "off": 0.6, "lean": 0.42, "sq": -0.16, "lunge": 0.38, "head": 0.2, "stance": 0.42}, "out"],
		[0.74, {"arm": -0.6, "blade": -1.0, "off": 0.55, "lean": 0.38, "sq": -0.06, "lunge": 0.37, "head": 0.15, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],
	"ha_chop2": [
		[0.26, {"arm": -2.4, "blade": -0.6, "edge": 0.75, "arm_yaw": 0.9, "off": 0.3, "twist": 0.45, "lean": -0.2, "sq": -0.1, "stance": 0.25}, "io"],
		[0.38, {"arm": -1.15, "blade": -1.1, "edge": 0.75, "arm_yaw": 0.0, "off": 0.5, "twist": -0.05, "lean": 0.25, "sq": -0.04, "lunge": 0.32, "head": 0.1, "stance": 0.4}, "in"],
		[0.68, {"arm": -0.3, "blade": -0.65, "edge": 0.75, "arm_yaw": -0.9, "off": 0.55, "twist": -0.45, "lean": 0.3, "sq": -0.1, "lunge": 0.36, "head": 0.1, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],
	"ha_leap": [
		[0.2, {"arm": -1.0, "blade": -0.6, "off": 0.4, "sq": -0.22, "lean": 0.25, "rise": -0.06, "head": 0.1, "stance": 0.3}, "io"],
		[0.42, {"arm": -3.0, "blade": -0.3, "off": -0.4, "sq": 0.18, "lean": -0.25, "air": 0.5, "lunge": 0.45, "head": -0.25, "stance": 0.1}, "out"],
		[0.52, {"arm": -0.8, "blade": -1.15, "off": 0.8, "sq": -0.2, "lean": 0.4, "air": 0.0, "lunge": 0.8, "head": 0.25, "stance": 0.5}, "in"],
		[0.82, {"arm": -0.75, "blade": -1.1, "off": 0.7, "sq": -0.1, "lean": 0.36, "lunge": 0.8, "head": 0.2, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"ha_windup": [
		[0.35, {"arm": -2.9, "blade": -0.3, "off": 0.4, "sq": -0.2, "lean": -0.1, "rise": -0.06, "head": -0.15, "stance": 0.35}, "io"],
		[1.0, {"arm": -3.0, "blade": -0.3, "off": 0.45, "sq": -0.23, "lean": -0.12, "rise": -0.07, "head": -0.17, "stance": 0.38}, "io"]],

	# --- Thin Axe: mowed like a scythe: long arcs that dip through the target and rise again, a crouched
	# one at the legs, and a lunge that stretches the whole body out.
	"ta_reach": [
		[0.22, {"arm": -1.8, "blade": -1.4, "edge": -1.57, "arm_yaw": -1.6, "twist": -0.6, "sq": -0.08, "lunge": -0.05, "stance": 0.3, "off": 0.4}, "io"],
		[0.38, {"arm": -1.2, "blade": -1.2, "edge": -1.57, "arm_yaw": -0.05, "twist": 0.1, "lean": 0.25, "sq": 0.08, "lunge": 0.42, "stance": 0.45, "off": 0.5}, "in"],
		[0.68, {"arm": -1.6, "blade": -1.4, "edge": -1.57, "arm_yaw": 1.5, "twist": 0.7, "lean": 0.15, "lunge": 0.48, "stance": 0.45, "off": 0.45}, "out"],
		[1.0, {}, "io"]],
	"ta_reach2": [
		[0.22, {"arm": -1.6, "blade": -1.4, "edge": 1.57, "arm_yaw": 1.5, "twist": 0.6, "sq": -0.08, "lunge": -0.05, "stance": 0.3, "off": 0.4}, "io"],
		[0.38, {"arm": -1.2, "blade": -1.2, "edge": 1.57, "arm_yaw": 0.0, "twist": -0.05, "lean": 0.25, "sq": 0.08, "lunge": 0.42, "stance": 0.45, "off": 0.5}, "in"],
		[0.68, {"arm": -1.8, "blade": -1.4, "edge": 1.57, "arm_yaw": -1.5, "twist": -0.7, "lean": 0.15, "lunge": 0.48, "stance": 0.45, "off": 0.45}, "out"],
		[1.0, {}, "io"]],
	"ta_low": [
		[0.22, {"arm": -0.5, "blade": -0.7, "edge": -1.57, "arm_yaw": -1.5, "twist": -0.5, "sq": -0.2, "lean": 0.2, "rise": -0.08, "stance": 0.45, "head": 0.1, "off": 0.2}, "io"],
		[0.38, {"arm": -0.8, "blade": -0.9, "edge": -1.57, "arm_yaw": -0.05, "twist": 0.1, "sq": -0.22, "lean": 0.3, "rise": -0.1, "lunge": 0.35, "stance": 0.55, "head": 0.15, "off": 0.3}, "in"],
		[0.68, {"arm": -0.6, "blade": -0.8, "edge": -1.57, "arm_yaw": 1.5, "twist": 0.7, "sq": -0.15, "lean": 0.2, "rise": -0.08, "lunge": 0.38, "stance": 0.55, "head": 0.1, "off": 0.3}, "out"],
		[1.0, {}, "io"]],
	"ta_lunge": [
		[0.3, {"arm": 0.3, "blade": 0.15, "lunge": -0.3, "lean": -0.15, "sq": -0.12, "twist": -0.5, "stance": 0.35, "off": -0.6, "head": 0.05}, "io"],
		[0.42, {"arm": -1.35, "blade": -0.9, "lunge": 0.9, "lean": 0.45, "sq": 0.16, "twist": 0.25, "stance": 0.6, "off": 0.6, "head": 0.1}, "out"],
		[0.75, {"arm": -1.3, "blade": -0.9, "lunge": 0.92, "lean": 0.4, "sq": 0.04, "twist": 0.2, "stance": 0.6, "off": 0.5}, "out"],
		[1.0, {}, "io"]],
	"ta_windup": [
		[0.35, {"arm": 0.4, "blade": 0.4, "lunge": -0.3, "lean": -0.18, "sq": -0.14, "twist": -0.55, "stance": 0.4, "off": -0.7}, "io"],
		[1.0, {"arm": 0.45, "blade": 0.45, "lunge": -0.33, "lean": -0.2, "sq": -0.17, "twist": -0.6, "stance": 0.42, "off": -0.75}, "io"]],

	# --- Guns: raised level to fire (arm + blade = 0), then the recoil kicks the muzzle up and
	# the body back, sized to the gun.
	"hc_shot": [
		[0.1, {"arm": -1.4, "blade": -1.4, "off": -0.3, "twist": 0.15, "lean": 0.05, "sq": -0.04}, "out"],
		[0.26, {"arm": -2.0, "blade": -1.4, "off": -0.2, "twist": 0.2, "lean": -0.12, "lunge": -0.08, "sq": 0.05, "head": -0.1}, "out"],
		[0.55, {"arm": -1.45, "blade": -1.4, "off": -0.25, "twist": 0.15, "lean": 0.0}, "io"],
		[1.0, {}, "io"]],
	"rf_shot": [
		[0.12, {"arm": -1.45, "blade": -1.45, "off": -1.35, "off_yaw": 0.45, "head": 0.12, "stance": 0.3, "twist": 0.1, "lean": 0.05}, "out"],
		[0.3, {"arm": -1.6, "blade": -1.45, "off": -1.45, "off_yaw": 0.45, "lunge": -0.18, "lean": -0.15, "twist": -0.12, "sq": 0.04, "stance": 0.3}, "out"],
		[0.65, {"arm": -1.45, "blade": -1.45, "off": -1.35, "off_yaw": 0.45, "head": 0.1, "stance": 0.3, "twist": 0.1}, "io"],
		[1.0, {}, "io"]],
	"sg_shot": [
		[0.1, {"arm": -0.9, "blade": -0.9, "off": -0.8, "off_yaw": 0.5, "stance": 0.35, "sq": -0.06, "lean": 0.1}, "out"],
		[0.3, {"arm": -1.8, "blade": -0.9, "off": -1.5, "off_yaw": 0.5, "lunge": -0.3, "lean": -0.25, "sq": 0.06, "rise": 0.03, "head": -0.15, "stance": 0.4}, "out"],
		[0.6, {"arm": -1.0, "blade": -0.9, "off": -0.85, "off_yaw": 0.5, "lunge": -0.1, "lean": 0.0, "stance": 0.35}, "io"],
		[1.0, {}, "io"]],
	"gun_windup": [
		[0.35, {"arm": -1.45, "blade": -1.45, "off": -1.3, "off_yaw": 0.45, "stance": 0.35, "sq": -0.08, "head": 0.1, "lean": 0.08}, "io"],
		[1.0, {"arm": -1.45, "blade": -1.45, "off": -1.3, "off_yaw": 0.45, "stance": 0.38, "sq": -0.1, "head": 0.12, "lean": 0.1}, "io"]],

	# --- Spear (Pierce): held in both hands, level. Straight thrusts (low, then high and down),
	# a sweep with the haft, and a twirl that drives the point home.
	"sp_thrust": [
		[0.2, {"arm": 0.3, "blade": 0.3, "off": -0.9, "off_yaw": 0.4, "lunge": -0.18, "twist": -0.45, "sq": -0.1, "stance": 0.35}, "io"],
		[0.32, {"arm": -1.45, "blade": -1.15, "off": -1.3, "off_yaw": 0.4, "lunge": 0.62, "twist": 0.3, "lean": 0.3, "sq": 0.12, "stance": 0.5}, "out"],
		[0.62, {"arm": -1.4, "blade": -1.14, "off": -1.25, "off_yaw": 0.4, "lunge": 0.6, "twist": 0.25, "lean": 0.26, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"sp_high": [
		[0.2, {"arm": -2.7, "blade": -2.7, "off": -2.2, "off_yaw": 0.4, "lunge": -0.15, "rise": 0.05, "twist": -0.35, "lean": -0.1, "sq": 0.06, "stance": 0.3}, "io"],
		[0.32, {"arm": -1.9, "blade": -1.8, "off": -1.7, "off_yaw": 0.4, "lunge": 0.58, "twist": 0.3, "lean": 0.3, "sq": -0.06, "stance": 0.5, "head": 0.15}, "out"],
		[0.62, {"arm": -1.85, "blade": -1.78, "off": -1.65, "off_yaw": 0.4, "lunge": 0.58, "twist": 0.25, "lean": 0.27, "stance": 0.5, "head": 0.1}, "out"],
		[1.0, {}, "io"]],
	"sp_sweep": [
		[0.22, {"arm": -1.0, "blade": -1.1, "arm_yaw": -1.4, "off": -1.0, "off_yaw": 1.1, "twist": -0.7, "sq": -0.12, "rise": -0.04, "stance": 0.4}, "io"],
		[0.36, {"arm": -1.1, "blade": -1.2, "arm_yaw": 0.0, "off": -1.0, "off_yaw": 0.1, "twist": 0.1, "lean": 0.12, "lunge": 0.3, "sq": 0.06, "stance": 0.5}, "in"],
		[0.66, {"arm": -1.0, "blade": -1.05, "arm_yaw": 1.4, "off": -0.85, "off_yaw": -1.0, "twist": 0.75, "lean": 0.1, "lunge": 0.38, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"sp_drive": [
		[0.16, {"arm": -1.3, "blade": -1.3, "arm_yaw": -1.2, "off": -1.0, "twist": -0.4, "spin": -0.4, "sq": -0.14, "stance": 0.35}, "io"],
		[0.34, {"arm": -1.3, "blade": -1.3, "arm_yaw": -1.2, "off": -1.0, "spin": TAU - 0.3, "sq": 0.05, "lunge": 0.2, "stance": 0.4}, "io"],
		[0.44, {"arm": -1.45, "blade": -1.03, "off": -1.3, "off_yaw": 0.4, "spin": TAU, "lunge": 0.85, "lean": 0.42, "sq": 0.15, "twist": 0.3, "stance": 0.62}, "out"],
		[0.76, {"arm": -1.4, "blade": -1.04, "off": -1.25, "off_yaw": 0.4, "spin": TAU, "lunge": 0.88, "lean": 0.36, "twist": 0.25, "stance": 0.62}, "out"],
		[1.0, {"spin": TAU}, "io"]],
	"sp_windup": [
		[0.35, {"arm": 0.5, "blade": 0.35, "off": -0.9, "off_yaw": 0.4, "lunge": -0.3, "twist": -0.6, "lean": -0.15, "sq": -0.15, "stance": 0.45}, "io"],
		[1.0, {"arm": 0.55, "blade": 0.38, "off": -0.95, "off_yaw": 0.42, "lunge": -0.33, "twist": -0.66, "lean": -0.17, "sq": -0.18, "stance": 0.48}, "io"]],

	# --- Rapier (Pierce): one hand, the other held up behind. Every blow a thrust: quick jabs and lunges that
	# snap out and back along one line, and a running fleche.
	"rp_jab": [
		[0.12, {"arm": -1.0, "blade": -1.0, "off": 0.6, "twist": -0.2, "sq": -0.05, "stance": 0.3}, "io"],
		[0.28, {"arm": -1.55, "blade": -1.4, "off": 0.9, "lunge": 0.35, "lean": 0.15, "twist": 0.3, "sq": 0.06, "stance": 0.45}, "out"],
		[0.55, {"arm": -1.5, "blade": -1.38, "off": 0.85, "lunge": 0.32, "lean": 0.12, "twist": 0.25, "stance": 0.45}, "out"],
		[1.0, {}, "io"]],
	"rp_lunge": [
		[0.14, {"arm": -0.9, "blade": -0.9, "off": 0.6, "lunge": -0.1, "sq": -0.1, "twist": -0.25, "stance": 0.35}, "io"],
		[0.3, {"arm": -1.55, "blade": -1.25, "off": 1.2, "lunge": 0.75, "lean": 0.3, "sq": -0.1, "twist": 0.35, "stance": 0.7}, "out"],
		[0.58, {"arm": -1.5, "blade": -1.24, "off": 1.15, "lunge": 0.72, "lean": 0.26, "sq": -0.06, "twist": 0.3, "stance": 0.7}, "out"],
		[1.0, {}, "io"]],
	"rp_stab": [
		[0.12, {"arm": -0.9, "blade": -0.7, "off": 0.7, "twist": -0.3, "lean": -0.05, "sq": -0.12, "rise": -0.04, "stance": 0.3}, "io"],
		[0.28, {"arm": -1.9, "blade": -1.4, "off": 1.0, "lunge": 0.45, "lean": 0.15, "twist": 0.3, "sq": 0.1, "stance": 0.5}, "out"],
		[0.55, {"arm": -1.85, "blade": -1.38, "off": 0.95, "lunge": 0.42, "lean": 0.12, "twist": 0.26, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"rp_fleche": [
		[0.2, {"arm": -1.0, "blade": -0.8, "off": 0.7, "lunge": -0.15, "lean": 0.2, "sq": -0.2, "rise": -0.04, "stance": 0.4}, "io"],
		[0.36, {"arm": -1.55, "blade": -1.05, "off": 1.3, "lunge": 1.1, "air": 0.08, "lean": 0.5, "sq": 0.14, "twist": 0.35, "stance": 0.75}, "out"],
		[0.7, {"arm": -1.5, "blade": -1.1, "off": 1.2, "lunge": 1.15, "lean": 0.4, "twist": 0.3, "stance": 0.7}, "out"],
		[1.0, {}, "io"]],
	"rp_windup": [
		[0.35, {"arm": -1.2, "blade": -1.1, "off": 1.0, "lunge": -0.15, "twist": -0.35, "lean": 0.1, "sq": -0.18, "stance": 0.55, "head": 0.05}, "io"],
		[1.0, {"arm": -1.25, "blade": -1.13, "off": 1.05, "lunge": -0.17, "twist": -0.38, "lean": 0.12, "sq": -0.2, "stance": 0.58, "head": 0.06}, "io"]],

	# --- Lance (Pierce): couched under the arm. Slow, deep-loaded thrusts, the second one driven with the whole body,
	# and a charge that carries the whole body through.
	"ln_thrust": [
		[0.26, {"arm": -0.8, "blade": -0.9, "off": -0.5, "lunge": -0.28, "twist": -0.45, "lean": -0.1, "sq": -0.16, "stance": 0.45}, "io"],
		[0.36, {"arm": -1.45, "blade": -1.03, "off": 0.7, "lunge": 0.8, "twist": 0.3, "lean": 0.42, "sq": 0.12, "stance": 0.62}, "out"],
		[0.8, {"arm": -1.4, "blade": -1.04, "off": 0.65, "lunge": 0.82, "twist": 0.25, "lean": 0.36, "sq": -0.04, "stance": 0.62}, "out"],
		[1.0, {}, "io"]],
	"ln_drive": [   # the heavy second thrust: couched deeper, then the whole body drives the point in
		[0.26, {"arm": -0.7, "blade": -0.8, "off": -0.5, "lunge": -0.38, "twist": -0.55, "lean": -0.18, "sq": -0.22, "stance": 0.5}, "io"],
		[0.36, {"arm": -1.5, "blade": -1.05, "off": 0.8, "lunge": 1.0, "twist": 0.35, "lean": 0.5, "sq": 0.14, "stance": 0.7}, "out"],
		[0.78, {"arm": -1.45, "blade": -1.06, "off": 0.75, "lunge": 1.02, "twist": 0.3, "lean": 0.44, "sq": -0.05, "stance": 0.7}, "out"],
		[1.0, {}, "io"]],
	"ln_charge": [
		[0.3, {"arm": -1.2, "blade": -0.85, "off": -0.5, "lunge": -0.35, "lean": 0.35, "sq": -0.24, "rise": -0.06, "stance": 0.55}, "io"],
		[0.46, {"arm": -1.45, "blade": -0.9, "off": 0.9, "lunge": 1.35, "lean": 0.55, "sq": 0.16, "twist": 0.2, "stance": 0.75}, "out"],
		[0.82, {"arm": -1.4, "blade": -0.95, "off": 0.8, "lunge": 1.35, "lean": 0.45, "sq": -0.06, "twist": 0.15, "stance": 0.72}, "out"],
		[1.0, {}, "io"]],
	"ln_windup": [
		[0.35, {"arm": -1.2, "blade": -0.85, "off": -0.5, "lunge": -0.38, "lean": 0.35, "sq": -0.24, "rise": -0.06, "stance": 0.55}, "io"],
		[1.0, {"arm": -1.22, "blade": -0.84, "off": -0.55, "lunge": -0.42, "lean": 0.38, "sq": -0.27, "rise": -0.07, "stance": 0.58}, "io"]],

	# --- Warhammer (Crush): two hands, huge loads. Dragged up from low behind like a mallet, an overhead
	# that lands the head on the ground, and a spinning leap that comes down on it.
	"wh_side": [
		[0.34, {"arm": -0.4, "blade": -0.5, "edge": -1.8, "arm_yaw": -1.8, "off": -0.5, "off_yaw": 1.4, "twist": -0.9, "lean": -0.05, "sq": -0.16, "lunge": -0.14, "stance": 0.45}, "io"],
		[0.46, {"arm": -1.05, "blade": -1.0, "edge": -1.8, "arm_yaw": 0.0, "off": -0.8, "off_yaw": 0.1, "twist": 0.1, "lean": 0.2, "sq": 0.04, "lunge": 0.38, "stance": 0.55, "head": 0.1}, "in"],
		[0.8, {"arm": -2.0, "blade": -1.0, "edge": -1.8, "arm_yaw": 1.2, "off": -1.4, "off_yaw": -0.8, "twist": 0.9, "lean": 0.05, "lunge": 0.45, "stance": 0.55}, "out"],
		[1.0, {}, "io"]],
	"wh_over": [
		[0.36, {"arm": -3.1, "blade": 0.0, "off": -3.0, "lean": -0.42, "sq": 0.16, "rise": 0.1, "lunge": -0.12, "head": -0.3, "stance": 0.3}, "io"],
		[0.46, {"arm": -0.85, "blade": -1.0, "edge": 0.3, "off": -0.85, "lean": 0.42, "sq": -0.2, "rise": -0.06, "lunge": 0.55, "head": 0.25, "stance": 0.55}, "in"],
		[0.56, {"arm": -0.95, "blade": -0.95, "edge": 0.3, "off": -0.95, "lean": 0.42, "sq": -0.24, "rise": -0.08, "lunge": 0.55, "head": 0.28, "stance": 0.55}, "out"],
		[0.84, {"arm": -0.85, "blade": -0.95, "edge": 0.3, "off": -0.85, "lean": 0.38, "sq": -0.12, "rise": -0.04, "lunge": 0.55, "head": 0.22, "stance": 0.55}, "out"],
		[1.0, {}, "io"]],
	"wh_quake": [
		[0.2, {"arm": -1.2, "blade": -0.6, "off": -1.2, "sq": -0.26, "lean": 0.25, "rise": -0.06, "stance": 0.4}, "io"],
		[0.42, {"arm": -3.1, "blade": -0.2, "off": -3.0, "sq": 0.2, "lean": -0.3, "air": 0.55, "spin": TAU - 0.4, "lunge": 0.3, "head": -0.25, "stance": 0.15}, "out"],
		[0.5, {"arm": -0.85, "blade": -1.0, "edge": 0.3, "off": -0.85, "sq": -0.28, "lean": 0.44, "air": 0.0, "spin": TAU, "lunge": 0.6, "head": 0.3, "stance": 0.6}, "in"],
		[0.86, {"arm": -0.85, "blade": -0.95, "edge": 0.3, "off": -0.85, "sq": -0.14, "lean": 0.38, "spin": TAU, "lunge": 0.6, "head": 0.22, "stance": 0.6}, "out"],
		[1.0, {"spin": TAU}, "io"]],
	"wh_windup": [
		[0.35, {"arm": -3.3, "off": -3.2, "lean": -0.32, "sq": -0.2, "rise": -0.04, "lunge": -0.15, "head": -0.2, "stance": 0.48}, "io"],
		[1.0, {"arm": -3.35, "off": -3.25, "lean": -0.35, "sq": -0.23, "rise": -0.05, "lunge": -0.17, "head": -0.22, "stance": 0.5}, "io"]],

	# --- Staff (Cast, step 528): two hands, a rising sweep from low right to high left, back down the same line, and
	# the staff heaved upright and its foot driven into the ground (a burst goes off round you: FinisherFx.aether_burst).
	# Held: upright before the chest, crouched over it. Casting tips the ring over at the target.
	"st_sweep": [
		[0.28, {"arm": -0.55, "blade": -0.75, "arm_yaw": -1.6, "off": -0.6, "off_yaw": 1.2, "twist": -0.8, "lean": 0.02, "sq": -0.16, "lunge": -0.1, "rise": -0.03, "stance": 0.42}, "io"],
		[0.42, {"arm": -1.15, "blade": -1.1, "arm_yaw": 0.0, "off": -0.9, "off_yaw": 0.1, "twist": 0.1, "lean": 0.14, "sq": 0.06, "lunge": 0.34, "stance": 0.5}, "in"],
		[0.74, {"arm": -1.75, "blade": -1.2, "arm_yaw": 1.5, "off": -1.4, "off_yaw": -0.9, "twist": 0.85, "lean": -0.04, "sq": 0.05, "lunge": 0.4, "stance": 0.5, "head": -0.1}, "out"],
		[1.0, {}, "io"]],
	"st_back": [
		[0.28, {"arm": -1.85, "blade": -1.3, "arm_yaw": 1.45, "off": -1.4, "off_yaw": -1.0, "twist": 0.8, "lean": -0.1, "sq": 0.06, "lunge": -0.05, "stance": 0.38, "head": -0.1}, "io"],
		[0.42, {"arm": -1.2, "blade": -1.1, "arm_yaw": 0.0, "off": -0.9, "off_yaw": 0.1, "twist": -0.05, "lean": 0.18, "sq": -0.02, "lunge": 0.34, "stance": 0.5}, "in"],
		[0.74, {"arm": -0.6, "blade": -0.75, "arm_yaw": -1.5, "off": -0.7, "off_yaw": 1.1, "twist": -0.85, "lean": 0.12, "sq": -0.1, "lunge": 0.4, "stance": 0.52}, "out"],
		[1.0, {}, "io"]],
	"st_plant": [
		[0.32, {"arm": -2.45, "blade": -0.75, "off": -2.3, "lean": -0.18, "sq": 0.16, "rise": 0.09, "air": 0.06, "lunge": 0.02, "head": -0.3, "stance": 0.15}, "io"],
		[0.44, {"arm": -0.88, "blade": 0.62, "off": -0.9, "lean": 0.1, "sq": -0.26, "rise": -0.08, "lunge": 0.12, "head": 0.18, "stance": 0.5}, "in"],
		[0.54, {"arm": -0.86, "blade": 0.64, "off": -0.88, "lean": 0.12, "sq": -0.3, "rise": -0.1, "lunge": 0.12, "head": 0.22, "stance": 0.52}, "out"],
		[0.82, {"arm": -0.95, "blade": 0.62, "off": -0.95, "lean": 0.06, "sq": -0.12, "rise": -0.04, "lunge": 0.12, "head": 0.05, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"st_windup": [
		[0.35, {"arm": -1.55, "blade": 0.0, "arm_yaw": 0.25, "off": -1.4, "off_yaw": 0.4, "lean": 0.06, "sq": -0.16, "lunge": -0.1, "head": -0.1, "stance": 0.45}, "io"],
		[1.0, {"arm": -1.7, "blade": -0.12, "arm_yaw": 0.27, "off": -1.55, "off_yaw": 0.42, "lean": 0.04, "sq": -0.2, "lunge": -0.13, "head": -0.16, "stance": 0.48}, "io"]],
	"st_cast": [
		[0.26, {"arm": -2.2, "blade": -0.3, "off": -2.0, "twist": -0.25, "lean": -0.2, "sq": 0.08, "rise": 0.04, "lunge": -0.1, "head": -0.2, "stance": 0.3}, "io"],
		[0.44, {"arm": -1.35, "blade": -1.05, "off": -1.2, "twist": 0.1, "lean": 0.2, "sq": -0.06, "lunge": 0.36, "head": 0.05, "stance": 0.5}, "in"],
		[0.76, {"arm": -1.42, "blade": -1.05, "off": -1.25, "twist": 0.08, "lean": 0.12, "sq": 0.0, "lunge": 0.3, "stance": 0.48}, "out"],
		[1.0, {}, "io"]],

	# --- Wand (Cast, step 535): one hand, all wrist. A flick in from the right, one back from the left, each ending pointed at
	# the target (a bolt leaves the star there); the last is drawn back over the shoulder and thrown with a step.
	# Held: raised high, the free hand low in front. The volley sweeps down across the front. Casting is a slower, fuller point.
	"wd_flick": [
		[0.16, {"arm": -1.5, "blade": -0.6, "arm_yaw": -0.75, "off": 0.25, "twist": -0.3, "lean": -0.03, "sq": -0.05, "stance": 0.2}, "io"],
		[0.3, {"arm": -1.4, "blade": -1.3, "arm_yaw": 0.05, "off": 0.4, "twist": 0.18, "lean": 0.1, "lunge": 0.12, "sq": 0.05, "stance": 0.28}, "in"],
		[0.6, {"arm": -1.3, "blade": -1.45, "arm_yaw": 0.2, "off": 0.4, "twist": 0.24, "lean": 0.08, "lunge": 0.12, "stance": 0.28}, "out"],
		[1.0, {}, "io"]],
	"wd_back": [
		[0.16, {"arm": -1.55, "blade": -0.65, "arm_yaw": 0.95, "off": 0.1, "twist": 0.32, "lean": -0.02, "sq": -0.05, "stance": 0.2}, "io"],
		[0.3, {"arm": -1.4, "blade": -1.3, "arm_yaw": 0.0, "off": 0.35, "twist": -0.12, "lean": 0.1, "lunge": 0.14, "sq": 0.05, "stance": 0.28}, "in"],
		[0.6, {"arm": -1.3, "blade": -1.45, "arm_yaw": -0.2, "off": 0.45, "twist": -0.2, "lean": 0.08, "lunge": 0.14, "stance": 0.28}, "out"],
		[1.0, {}, "io"]],
	"wd_star": [
		[0.3, {"arm": -2.7, "blade": 0.1, "arm_yaw": -0.3, "off": -0.5, "twist": -0.5, "lean": -0.2, "sq": 0.08, "rise": 0.03, "lunge": -0.1, "head": -0.1, "stance": 0.3}, "io"],
		[0.42, {"arm": -1.45, "blade": -1.3, "off": 0.6, "twist": 0.35, "lean": 0.24, "sq": -0.06, "lunge": 0.38, "stance": 0.48}, "in"],
		[0.7, {"arm": -1.35, "blade": -1.4, "off": 0.65, "twist": 0.4, "lean": 0.2, "lunge": 0.38, "stance": 0.48}, "out"],
		[1.0, {}, "io"]],
	"wd_windup": [
		[0.35, {"arm": -2.75, "blade": 0.0, "arm_yaw": -0.2, "off": -0.35, "off_yaw": 0.15, "twist": -0.35, "lean": -0.12, "sq": -0.1, "lunge": -0.08, "head": -0.12, "stance": 0.4}, "io"],
		[1.0, {"arm": -2.85, "blade": 0.05, "arm_yaw": -0.22, "off": -0.4, "off_yaw": 0.15, "twist": -0.38, "lean": -0.15, "sq": -0.13, "lunge": -0.1, "head": -0.16, "stance": 0.43}, "io"]],
	"wd_volley": [
		[0.2, {"arm": -2.6, "blade": -0.2, "arm_yaw": -0.7, "off": -0.4, "twist": -0.5, "lean": -0.12, "sq": -0.12, "stance": 0.42}, "io"],
		[0.38, {"arm": -1.5, "blade": -1.25, "arm_yaw": 0.0, "off": 0.5, "twist": 0.2, "lean": 0.18, "sq": 0.06, "lunge": 0.3, "stance": 0.5}, "in"],
		[0.7, {"arm": -1.2, "blade": -1.3, "arm_yaw": 0.85, "off": 0.7, "twist": 0.55, "lean": 0.12, "lunge": 0.32, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"wd_cast": [
		[0.26, {"arm": -2.3, "blade": -0.1, "arm_yaw": -0.35, "off": -0.7, "twist": -0.35, "lean": -0.14, "sq": 0.05, "head": -0.1, "stance": 0.3}, "io"],
		[0.42, {"arm": -1.45, "blade": -1.3, "off": 0.45, "twist": 0.25, "lean": 0.16, "lunge": 0.26, "stance": 0.42}, "in"],
		[0.76, {"arm": -1.42, "blade": -1.35, "off": 0.45, "twist": 0.25, "lean": 0.1, "lunge": 0.24, "stance": 0.42}, "out"],
		[1.0, {}, "io"]],

	# --- Mace (Crush): one hand, short and wristy. A hammer blow that rebounds, a head-high backhand, an
	# upswing, and a full-body crash with the free hand thrown out for balance.
	"mc_down": [
		[0.26, {"arm": -2.4, "blade": -0.5, "arm_yaw": -0.3, "off": 0.3, "twist": -0.35, "lean": -0.12, "sq": -0.1, "stance": 0.3}, "io"],
		[0.4, {"arm": -1.3, "blade": -1.2, "arm_yaw": 0.1, "off": 0.5, "twist": 0.25, "lean": 0.25, "sq": -0.1, "lunge": 0.32, "stance": 0.45, "head": 0.12}, "in"],
		[0.56, {"arm": -1.7, "blade": -1.1, "arm_yaw": 0.2, "off": 0.45, "twist": 0.25, "lean": 0.16, "sq": 0.0, "lunge": 0.34, "stance": 0.45, "head": 0.05}, "out"],
		[0.72, {"arm": -1.4, "blade": -1.0, "arm_yaw": 0.3, "off": 0.45, "twist": 0.3, "lean": 0.18, "sq": -0.05, "lunge": 0.34, "stance": 0.45, "head": 0.1}, "io"],
		[1.0, {}, "io"]],
	"mc_back": [
		[0.26, {"arm": -1.5, "blade": -1.0, "arm_yaw": 1.5, "off": -0.4, "twist": 0.5, "lean": -0.08, "sq": -0.1, "stance": 0.3}, "io"],
		[0.4, {"arm": -1.5, "blade": -1.35, "arm_yaw": 0.0, "off": 0.2, "twist": -0.05, "lean": 0.14, "sq": 0.06, "lunge": 0.3, "stance": 0.45}, "in"],
		[0.7, {"arm": -1.3, "blade": -1.15, "arm_yaw": -1.3, "off": 0.4, "twist": -0.6, "lean": 0.18, "lunge": 0.34, "stance": 0.45}, "out"],
		[1.0, {}, "io"]],
	"mc_up": [
		[0.26, {"arm": 0.5, "blade": 0.1, "off": -0.5, "sq": -0.2, "rise": -0.06, "lean": 0.15, "twist": -0.3, "stance": 0.4}, "io"],
		[0.38, {"arm": -1.2, "blade": -0.9, "off": 0.1, "sq": 0.08, "rise": 0.03, "lean": 0.05, "lunge": 0.32, "twist": 0.1, "head": -0.1, "stance": 0.4}, "in"],
		[0.68, {"arm": -2.5, "blade": -0.9, "off": 0.4, "sq": 0.1, "rise": 0.06, "lean": -0.12, "lunge": 0.36, "twist": 0.3, "head": -0.2, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],
	"mc_crash": [
		[0.3, {"arm": -3.0, "blade": -0.2, "off": -0.8, "rise": 0.06, "lean": -0.3, "sq": 0.1, "lunge": -0.1, "head": -0.25, "stance": 0.3}, "io"],
		[0.44, {"arm": -0.85, "blade": -1.25, "off": 0.8, "lean": 0.45, "sq": -0.2, "rise": -0.05, "lunge": 0.55, "head": 0.25, "stance": 0.55}, "in"],
		[0.8, {"arm": -0.8, "blade": -1.2, "off": 0.7, "lean": 0.4, "sq": -0.1, "lunge": 0.55, "head": 0.2, "stance": 0.55}, "out"],
		[1.0, {}, "io"]],
	"mc_windup": [
		[0.35, {"arm": -2.8, "arm_yaw": -0.5, "off": -1.3, "off_yaw": 0.3, "sq": -0.15, "lean": -0.1, "lunge": -0.08, "twist": -0.3, "stance": 0.38}, "io"],
		[1.0, {"arm": -2.9, "arm_yaw": -0.55, "off": -1.35, "off_yaw": 0.32, "sq": -0.18, "lean": -0.12, "lunge": -0.1, "twist": -0.34, "stance": 0.4}, "io"]],

	# --- Flail (Crush): the ball never stops, it circles: once round overhead into a flat blow, back across
	# and up, a full wheel over the shoulder, and a two-turn orbit with the arm out.
	"fl_whirl": [
		[0.26, {"arm": -2.6, "blade": -2.2, "arm_yaw": -3.0, "off": 0.4, "twist": -0.5, "lean": -0.1, "sq": -0.08, "stance": 0.4}, "io"],
		[0.42, {"arm": -1.4, "blade": -1.4, "arm_yaw": 0.0, "off": 0.6, "twist": 0.15, "lean": -0.02, "lunge": 0.28, "sq": 0.08, "stance": 0.5}, "in"],
		[0.76, {"arm": -1.2, "blade": -1.2, "arm_yaw": 1.7, "off": 0.5, "twist": 0.85, "lean": -0.05, "lunge": 0.32, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"fl_back": [
		[0.28, {"arm": -0.7, "blade": -0.9, "arm_yaw": 1.8, "off": 0.4, "twist": 0.8, "lean": -0.08, "sq": -0.1, "stance": 0.4}, "io"],
		[0.42, {"arm": -1.35, "blade": -1.25, "arm_yaw": 0.0, "off": 0.6, "twist": -0.05, "lean": 0.0, "lunge": 0.28, "sq": 0.08, "stance": 0.5}, "in"],
		[0.76, {"arm": -2.3, "blade": -1.7, "arm_yaw": -1.7, "off": 0.5, "twist": -0.85, "lean": -0.1, "lunge": 0.32, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"fl_over": [
		[0.2, {"arm": 1.3, "blade": -0.2, "off": 0.3, "lean": 0.1, "sq": -0.1, "twist": -0.3, "stance": 0.35}, "io"],
		[0.46, {"arm": 5.15, "blade": -1.25, "off": 0.6, "lean": 0.2, "sq": 0.04, "lunge": 0.42, "head": 0.1, "stance": 0.5}, "in"],
		[0.78, {"arm": 5.6, "blade": -1.0, "off": 0.55, "lean": 0.34, "sq": -0.1, "lunge": 0.46, "head": 0.15, "stance": 0.5}, "out"],
		[1.0, {"arm": TAU}, "io"]],
	"fl_orbit": [
		[0.2, {"arm": -1.45, "blade": -1.55, "arm_yaw": -1.6, "off": 0.5, "twist": -0.5, "spin": -0.5, "lean": -0.15, "sq": -0.1, "stance": 0.5}, "io"],
		[0.8, {"arm": -1.45, "blade": -1.5, "arm_yaw": -1.6, "off": 0.5, "spin": 2.0 * TAU, "lean": -0.15, "sq": 0.05, "stance": 0.55}, "io"],
		[1.0, {"spin": 2.0 * TAU}, "io"]],
	"fl_windup": [
		[0.35, {"arm": -2.9, "arm_yaw": -0.4, "blade": 1.2, "off": 0.5, "lean": -0.2, "sq": -0.14, "twist": -0.3, "stance": 0.45, "head": -0.15}, "io"],
		[1.0, {"arm": -3.0, "arm_yaw": -0.45, "blade": 1.3, "off": 0.55, "lean": -0.22, "sq": -0.17, "twist": -0.34, "stance": 0.48, "head": -0.17}, "io"]],

	# --- Blast: launchers come up and fire with a heavy shove back through the whole body; the
	# lobber points up to arc its shell; the burner is held low at the hip and sprays.
	"la_shot": [
		[0.14, {"arm": -1.5, "blade": -1.5, "off": -1.3, "off_yaw": 0.5, "head": 0.15, "stance": 0.45, "twist": 0.1, "sq": -0.06}, "out"],
		[0.34, {"arm": -2.0, "blade": -1.5, "off": -1.6, "off_yaw": 0.5, "lunge": -0.4, "lean": -0.3, "sq": 0.08, "rise": 0.02, "head": -0.15, "stance": 0.5}, "out"],
		[0.66, {"arm": -1.55, "blade": -1.5, "off": -1.35, "off_yaw": 0.5, "lunge": -0.12, "lean": -0.05, "stance": 0.45}, "io"],
		[1.0, {}, "io"]],
	"lo_shot": [
		[0.14, {"arm": -2.0, "blade": -2.0, "off": -1.6, "off_yaw": 0.5, "lean": -0.12, "stance": 0.4, "sq": -0.06, "head": -0.1}, "out"],
		[0.34, {"arm": -2.5, "blade": -2.0, "off": -1.9, "off_yaw": 0.5, "lunge": -0.22, "lean": -0.25, "sq": -0.08, "head": -0.2, "stance": 0.45}, "out"],
		[0.66, {"arm": -2.05, "blade": -2.0, "off": -1.65, "off_yaw": 0.5, "lunge": -0.06, "lean": -0.1, "stance": 0.4}, "io"],
		[1.0, {}, "io"]],
	"bn_shot": [
		[0.12, {"arm": -1.15, "blade": -1.03, "arm_yaw": 0.55, "off": -0.95, "off_yaw": 0.55, "lean": 0.12, "twist": 0.35, "lunge": 0.05, "sq": -0.1, "stance": 0.5}, "out"],
		[0.32, {"arm": -1.45, "blade": -1.05, "arm_yaw": -0.55, "off": -1.15, "off_yaw": 0.05, "lean": -0.02, "twist": -0.4, "lunge": -0.16, "sq": 0.06, "head": -0.08, "stance": 0.5}, "io"],
		[0.62, {"arm": -1.2, "blade": -1.08, "arm_yaw": -0.2, "off": -1.0, "off_yaw": 0.3, "lean": 0.08, "twist": -0.15, "stance": 0.5}, "io"],
		[1.0, {}, "io"]],
	"blast_windup": [
		[0.35, {"arm": -1.5, "blade": -1.5, "off": -1.3, "off_yaw": 0.5, "stance": 0.5, "sq": -0.14, "head": 0.15, "lean": 0.12, "lunge": -0.06}, "io"],
		[1.0, {"arm": -1.5, "blade": -1.5, "off": -1.3, "off_yaw": 0.5, "stance": 0.53, "sq": -0.17, "head": 0.17, "lean": 0.14, "lunge": -0.07}, "io"]],

	# --- Gauntlets (Force): a fist in each hand, a boxer's set. Jab (left), cross (right), hook
	# (left), uppercut (right), a double hammer-fist, and a double palm thrust when charged.
	"gt_jab": [
		[0.12, {"off": -1.35, "arm": -1.3, "arm_yaw": 0.3, "twist": 0.45, "lunge": -0.08, "sq": -0.06, "stance": 0.35, "head": 0.1}, "io"],
		[0.28, {"off": -1.75, "off_yaw": 0.1, "arm": -1.25, "arm_yaw": 0.3, "twist": -0.35, "lunge": 0.32, "lean": 0.18, "sq": 0.05, "stance": 0.45, "head": 0.1}, "out"],
		[0.52, {"off": -1.7, "off_yaw": 0.1, "arm": -1.25, "arm_yaw": 0.3, "twist": -0.3, "lunge": 0.3, "lean": 0.15, "stance": 0.45}, "out"],
		[1.0, {}, "io"]],
	"gt_cross": [
		[0.12, {"arm": -1.3, "off": -1.3, "off_yaw": 0.3, "twist": -0.6, "lunge": -0.1, "sq": -0.08, "stance": 0.35, "head": 0.1}, "io"],
		[0.28, {"arm": -1.8, "arm_yaw": 0.1, "off": -1.2, "off_yaw": 0.3, "twist": 0.5, "lunge": 0.42, "lean": 0.22, "sq": 0.06, "stance": 0.5, "head": 0.1}, "out"],
		[0.52, {"arm": -1.75, "arm_yaw": 0.1, "off": -1.2, "off_yaw": 0.3, "twist": 0.45, "lunge": 0.4, "lean": 0.18, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"gt_hook": [
		[0.14, {"off": -1.5, "off_yaw": -1.3, "arm": -1.3, "arm_yaw": 0.3, "twist": 0.45, "sq": -0.08, "stance": 0.4}, "io"],
		[0.3, {"off": -1.7, "off_yaw": 0.1, "arm": -1.25, "arm_yaw": 0.3, "twist": -0.15, "lunge": 0.22, "lean": 0.12, "sq": 0.04, "stance": 0.45}, "in"],
		[0.56, {"off": -1.6, "off_yaw": 1.1, "arm": -1.25, "arm_yaw": 0.3, "twist": -0.6, "lunge": 0.25, "lean": 0.12, "stance": 0.45}, "out"],
		[1.0, {}, "io"]],
	"gt_upper": [
		[0.14, {"arm": 0.35, "off": -1.3, "off_yaw": 0.3, "sq": -0.18, "rise": -0.06, "lean": 0.2, "twist": -0.3, "stance": 0.45}, "io"],
		[0.3, {"arm": -1.6, "off": -1.2, "off_yaw": 0.3, "sq": 0.08, "rise": 0.03, "lean": 0.0, "lunge": 0.28, "twist": 0.15, "head": -0.1, "stance": 0.45}, "in"],
		[0.56, {"arm": -2.7, "off": -1.2, "off_yaw": 0.3, "sq": 0.14, "rise": 0.07, "lean": -0.1, "lunge": 0.3, "twist": 0.35, "head": -0.2, "stance": 0.45}, "out"],
		[1.0, {}, "io"]],
	"gt_smash": [
		[0.24, {"arm": -2.9, "off": -2.9, "arm_yaw": 0.2, "off_yaw": 0.2, "rise": 0.06, "lean": -0.25, "sq": 0.12, "head": -0.2, "stance": 0.35}, "io"],
		[0.38, {"arm": -1.5, "off": -1.5, "arm_yaw": 0.2, "off_yaw": 0.2, "lean": 0.32, "sq": -0.08, "lunge": 0.42, "head": 0.15, "stance": 0.5}, "in"],
		[0.68, {"arm": -0.9, "off": -0.9, "arm_yaw": 0.2, "off_yaw": 0.2, "lean": 0.42, "sq": -0.18, "rise": -0.05, "lunge": 0.42, "head": 0.2, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"gt_burst": [
		[0.12, {"arm": -1.0, "off": -1.0, "lunge": -0.15, "sq": -0.2, "lean": 0.0, "stance": 0.5}, "out"],
		[0.3, {"arm": -1.9, "off": -1.9, "arm_yaw": 0.1, "off_yaw": 0.1, "lunge": 0.7, "lean": 0.33, "sq": 0.14, "stance": 0.65, "head": 0.1}, "out"],
		[0.62, {"arm": -1.85, "off": -1.85, "arm_yaw": 0.1, "off_yaw": 0.1, "lunge": 0.7, "lean": 0.28, "sq": 0.02, "stance": 0.65}, "out"],
		[1.0, {}, "io"]],
	"gt_windup": [
		[0.35, {"arm": 0.5, "off": 0.5, "twist": -0.3, "sq": -0.18, "lean": 0.12, "lunge": -0.1, "stance": 0.48}, "io"],
		[1.0, {"arm": 0.55, "off": 0.55, "twist": -0.34, "sq": -0.21, "lean": 0.14, "lunge": -0.12, "stance": 0.5}, "io"]],

	# --- Talons (Force): claws on both hands, crouched and quick. Diagonal rakes that alternate
	# hands, a low rake at the legs, a rising double rake, and a pounce.
	"tl_r": [
		[0.12, {"arm": -2.6, "arm_yaw": -0.5, "off": -0.8, "twist": -0.3, "lean": 0.1, "sq": -0.08, "stance": 0.4}, "io"],
		[0.28, {"arm": -1.45, "arm_yaw": 0.1, "off": -0.9, "twist": 0.1, "lean": 0.28, "lunge": 0.22, "sq": -0.04, "stance": 0.45}, "in"],
		[0.55, {"arm": -0.8, "arm_yaw": 0.8, "off": -0.8, "twist": 0.4, "lean": 0.34, "lunge": 0.26, "stance": 0.45}, "out"],
		[1.0, {}, "io"]],
	"tl_l": [
		[0.12, {"off": -2.6, "off_yaw": -0.5, "arm": -0.8, "twist": 0.3, "lean": 0.1, "sq": -0.08, "stance": 0.4}, "io"],
		[0.28, {"off": -1.45, "off_yaw": 0.1, "arm": -0.9, "twist": -0.1, "lean": 0.28, "lunge": 0.22, "sq": -0.04, "stance": 0.45}, "in"],
		[0.55, {"off": -0.8, "off_yaw": 0.8, "arm": -0.8, "twist": -0.4, "lean": 0.34, "lunge": 0.26, "stance": 0.45}, "out"],
		[1.0, {}, "io"]],
	"tl_low": [
		[0.12, {"arm": -1.2, "arm_yaw": -1.2, "off": -1.2, "off_yaw": 0.8, "twist": -0.5, "sq": -0.24, "rise": -0.1, "lean": 0.4, "stance": 0.55, "head": 0.2}, "io"],
		[0.3, {"arm": -1.3, "arm_yaw": 0.0, "off": -1.3, "off_yaw": 0.0, "twist": 0.05, "sq": -0.24, "rise": -0.1, "lean": 0.42, "lunge": 0.3, "stance": 0.6, "head": 0.2}, "in"],
		[0.56, {"arm": -1.25, "arm_yaw": 1.1, "off": -1.25, "off_yaw": -0.9, "twist": 0.55, "sq": -0.18, "rise": -0.08, "lean": 0.4, "lunge": 0.3, "stance": 0.6, "head": 0.15}, "out"],
		[1.0, {}, "io"]],
	"tl_rise": [
		[0.14, {"arm": -0.6, "off": -0.6, "sq": -0.2, "rise": -0.05, "lean": 0.3, "stance": 0.5}, "io"],
		[0.3, {"arm": -1.6, "off": -1.6, "arm_yaw": 0.1, "off_yaw": 0.1, "sq": 0.1, "air": 0.1, "lean": 0.05, "lunge": 0.28, "head": -0.1, "stance": 0.35}, "in"],
		[0.56, {"arm": -2.7, "off": -2.7, "arm_yaw": -0.2, "off_yaw": -0.2, "sq": 0.12, "air": 0.12, "lean": -0.12, "lunge": 0.32, "head": -0.2, "stance": 0.3}, "out"],
		[1.0, {}, "io"]],
	"tl_pounce": [
		[0.18, {"arm": -1.0, "off": -1.0, "sq": -0.22, "lean": 0.4, "rise": -0.05, "stance": 0.55, "head": 0.15}, "io"],
		[0.32, {"arm": -2.8, "off": -2.8, "sq": 0.16, "lean": 0.1, "air": 0.45, "lunge": 0.6, "head": -0.1, "stance": 0.2}, "out"],
		[0.42, {"arm": -1.4, "off": -1.4, "sq": -0.18, "lean": 0.45, "air": 0.0, "lunge": 1.0, "head": 0.25, "stance": 0.6}, "in"],
		[0.74, {"arm": -1.2, "off": -1.2, "sq": -0.1, "lean": 0.42, "lunge": 1.0, "head": 0.2, "stance": 0.6}, "out"],
		[1.0, {}, "io"]],
	"tl_windup": [
		[0.35, {"arm": -0.7, "arm_yaw": -0.5, "off": -0.7, "off_yaw": -0.5, "sq": -0.26, "lean": 0.45, "rise": -0.08, "stance": 0.55, "head": 0.15}, "io"],
		[1.0, {"arm": -0.75, "arm_yaw": -0.55, "off": -0.75, "off_yaw": -0.55, "sq": -0.29, "lean": 0.48, "rise": -0.09, "stance": 0.58, "head": 0.17}, "io"]],

	# --- Breakers (Force): heavy bunker fists. A wide right hammer, a driving left, and both
	# fists pounded into the ground (the blast ring comes from the weapon's impact).
	"br_hammer": [
		[0.3, {"arm": -1.7, "arm_yaw": -1.5, "off": -1.3, "off_yaw": 0.3, "twist": -0.75, "sq": -0.16, "lean": -0.05, "lunge": -0.12, "stance": 0.45}, "io"],
		[0.44, {"arm": -1.75, "arm_yaw": 0.1, "off": -1.2, "off_yaw": 0.3, "twist": 0.2, "lean": 0.22, "sq": 0.08, "lunge": 0.42, "stance": 0.55, "head": 0.1}, "in"],
		[0.76, {"arm": -1.3, "arm_yaw": 1.1, "off": -1.15, "off_yaw": 0.3, "twist": 0.75, "lean": 0.28, "lunge": 0.5, "stance": 0.55}, "out"],
		[1.0, {}, "io"]],
	"br_drive": [
		[0.3, {"off": -0.6, "arm": -1.3, "arm_yaw": 0.3, "twist": 0.7, "sq": -0.18, "lean": 0.1, "lunge": -0.25, "stance": 0.48}, "io"],
		[0.42, {"off": -1.8, "off_yaw": 0.1, "arm": -1.2, "arm_yaw": 0.3, "twist": -0.55, "lunge": 0.6, "lean": 0.32, "sq": 0.12, "stance": 0.6, "head": 0.1}, "out"],
		[0.76, {"off": -1.75, "off_yaw": 0.1, "arm": -1.2, "arm_yaw": 0.3, "twist": -0.5, "lunge": 0.6, "lean": 0.28, "stance": 0.6}, "out"],
		[1.0, {}, "io"]],
	"br_pound": [
		[0.32, {"arm": -3.0, "off": -3.0, "rise": 0.08, "lean": -0.3, "sq": 0.16, "lunge": -0.08, "head": -0.25, "stance": 0.4}, "io"],
		[0.46, {"arm": -0.9, "off": -0.9, "arm_yaw": 0.1, "off_yaw": 0.1, "lean": 0.58, "sq": -0.28, "rise": -0.12, "lunge": 0.45, "head": 0.3, "stance": 0.65}, "in"],
		[0.84, {"arm": -0.9, "off": -0.9, "arm_yaw": 0.1, "off_yaw": 0.1, "lean": 0.5, "sq": -0.14, "rise": -0.06, "lunge": 0.45, "head": 0.22, "stance": 0.65}, "out"],
		[1.0, {}, "io"]],
	"br_windup": [
		[0.35, {"arm": -3.0, "off": -3.0, "arm_yaw": 0.3, "off_yaw": 0.3, "rise": 0.03, "lean": -0.25, "sq": 0.1, "head": -0.2, "stance": 0.45}, "io"],
		[1.0, {"arm": -3.05, "off": -3.05, "arm_yaw": 0.32, "off_yaw": 0.32, "rise": 0.03, "lean": -0.28, "sq": 0.12, "head": -0.22, "stance": 0.48}, "io"]],
}

## Contact frame of each action (share of its time).
const CONTACT := {"lb_thrust": 0.3, "lb_rise": 0.38, "lb_charge": 0.42,
	"tw_r": 0.3, "tw_l": 0.3, "tw_spin": 0.47, "tw_cross": 0.4, "tw_whirl": 0.36,
	"gb_sweep": 0.44, "gb_back": 0.42, "gb_slam": 0.46,
	"da_chop": 0.42, "da_upper": 0.4, "da_spin": 0.4,
	"ha_chop": 0.4, "ha_chop2": 0.38, "ha_leap": 0.52,
	"ta_reach": 0.38, "ta_reach2": 0.38, "ta_low": 0.38, "ta_lunge": 0.42,
	"hc_shot": 0.1, "rf_shot": 0.12, "sg_shot": 0.1,
	"sp_thrust": 0.32, "sp_high": 0.32, "sp_sweep": 0.36, "sp_drive": 0.44,
	"rp_jab": 0.28, "rp_lunge": 0.3, "rp_stab": 0.28, "rp_fleche": 0.36,
	"ln_thrust": 0.36, "ln_drive": 0.36, "ln_charge": 0.46,
	"wh_side": 0.46, "wh_over": 0.46, "wh_quake": 0.5,
	"mc_down": 0.4, "mc_back": 0.4, "mc_up": 0.38, "mc_crash": 0.44,
	"fl_whirl": 0.42, "fl_back": 0.42, "fl_over": 0.46, "fl_orbit": 0.55,
	"st_sweep": 0.42, "st_back": 0.42, "st_plant": 0.44, "st_cast": 0.44,
	"wd_flick": 0.3, "wd_back": 0.3, "wd_star": 0.42, "wd_volley": 0.38, "wd_cast": 0.42,
	"la_shot": 0.14, "lo_shot": 0.14, "bn_shot": 0.12,
	"gt_jab": 0.28, "gt_cross": 0.28, "gt_hook": 0.3, "gt_upper": 0.3, "gt_smash": 0.38, "gt_burst": 0.3,
	"tl_r": 0.28, "tl_l": 0.28, "tl_low": 0.3, "tl_rise": 0.3, "tl_pounce": 0.42,
	"br_hammer": 0.44, "br_drive": 0.42, "br_pound": 0.46, "lb_cut": 0.32, "lb_back": 0.32, "tw_r2": 0.3, "tw_l2": 0.3}

## How long an action may last: [shortest, longest] (seconds). A swing lasts 1.4x the weapon's
## time between hits, kept within this; heavy moves get room to load up, quick ones stay quick.
const TIME := {"attack": [0.28, 0.42], "attack2": [0.28, 0.42], "charge": [0.34, 0.5], "shoot": [0.2, 0.35],
	"lb_thrust": [0.28, 0.42], "lb_rise": [0.38, 0.5], "lb_charge": [0.34, 0.5],
	"tw_r": [0.22, 0.3], "tw_l": [0.22, 0.3], "tw_spin": [0.3, 0.4], "tw_cross": [0.36, 0.46], "tw_whirl": [0.5, 0.6],
	"gb_sweep": [0.55, 0.7], "gb_back": [0.55, 0.7], "gb_slam": [0.7, 0.85],
	"da_chop": [0.45, 0.6], "da_upper": [0.45, 0.6], "da_spin": [0.6, 0.75],
	"ha_chop": [0.45, 0.58], "ha_chop2": [0.45, 0.58], "ha_leap": [0.7, 0.85],
	"ta_reach": [0.36, 0.48], "ta_reach2": [0.36, 0.48], "ta_low": [0.36, 0.48], "ta_lunge": [0.45, 0.6],
	"hc_shot": [0.22, 0.32], "rf_shot": [0.35, 0.55], "sg_shot": [0.3, 0.45],
	"sp_thrust": [0.32, 0.45], "sp_high": [0.32, 0.45], "sp_sweep": [0.34, 0.46], "sp_drive": [0.5, 0.65],
	"rp_jab": [0.2, 0.28], "rp_lunge": [0.22, 0.3], "rp_stab": [0.2, 0.28], "rp_fleche": [0.34, 0.44],
	"ln_thrust": [0.6, 0.8], "ln_drive": [0.6, 0.8], "ln_charge": [0.7, 0.85],
	"wh_side": [0.65, 0.85], "wh_over": [0.65, 0.85], "wh_quake": [0.75, 0.9],
	"mc_down": [0.45, 0.58], "mc_back": [0.45, 0.58], "mc_up": [0.45, 0.58], "mc_crash": [0.6, 0.75],
	"fl_whirl": [0.5, 0.65], "fl_back": [0.5, 0.65], "fl_over": [0.5, 0.65], "fl_orbit": [0.7, 0.85],
	"st_sweep": [0.5, 0.68], "st_back": [0.5, 0.68], "st_plant": [0.66, 0.82],
	"wd_flick": [0.24, 0.34], "wd_back": [0.24, 0.34], "wd_star": [0.36, 0.46], "wd_volley": [0.36, 0.46],
	"la_shot": [0.5, 0.75], "lo_shot": [0.5, 0.75], "bn_shot": [0.25, 0.5],
	"gt_jab": [0.22, 0.3], "gt_cross": [0.22, 0.3], "gt_hook": [0.24, 0.32], "gt_upper": [0.24, 0.32],
	"gt_smash": [0.36, 0.46], "gt_burst": [0.3, 0.4],
	"tl_r": [0.18, 0.24], "tl_l": [0.18, 0.24], "tl_low": [0.2, 0.26], "tl_rise": [0.22, 0.28], "tl_pounce": [0.4, 0.5],
	"br_hammer": [0.55, 0.72], "br_drive": [0.55, 0.72], "br_pound": [0.7, 0.85], "lb_cut": [0.28, 0.42], "lb_back": [0.28, 0.42], "tw_r2": [0.22, 0.3], "tw_l2": [0.22, 0.3]}

## How long a charged release lasts (out of a held wind-up, so the anticipation is short).
const CHARGE_TIME := {"charge": 0.34, "lb_charge": 0.34, "tw_whirl": 0.5, "gb_slam": 0.5, "da_spin": 0.5,
	"ha_leap": 0.55, "ta_lunge": 0.4, "sp_drive": 0.45, "rp_fleche": 0.34, "ln_charge": 0.5,
	"wh_quake": 0.6, "mc_crash": 0.45, "fl_orbit": 0.55, "gt_burst": 0.32, "tl_pounce": 0.42, "br_pound": 0.55, "st_plant": 0.5, "st_cast": 0.55, "wd_volley": 0.4}

## Held poses (reached in a fixed time, then held, trembling, however long the button is held).
const HOLDS := ["windup", "lb_windup", "tw_windup", "gb_windup", "da_windup", "ha_windup", "ta_windup", "gun_windup",
	"sp_windup", "rp_windup", "ln_windup", "wh_windup", "mc_windup", "fl_windup", "blast_windup",
	"gt_windup", "tl_windup", "br_windup", "st_windup", "wd_windup"]


## The move set for a weapon family (DEFAULT filled in for anything it doesn't name).
static func of(family: String) -> Dictionary:
	var s: Dictionary = DEFAULT.duplicate()
	s.merge(FAMILIES.get(family, {}), true)
	return s


## The action for hit `index` of an `n`-hit combo: the last is the finisher, the others cycle
## through the combo list.
static func combo_action(family: String, index: int, n: int) -> String:
	var s := of(family)
	if index >= n - 1:
		return s.finisher
	var c: Array = s.combo
	return c[index % c.size()]


## How long an action lasts when the weapon swings every `swing_cd` seconds.
static func length(action: String, swing_cd: float) -> float:
	var r: Array = TIME.get(action, [0.28, 0.42])
	return clampf(swing_cd * 1.4, r[0], r[1])


## A charged release's length.
static func charge_length(action: String) -> float:
	return CHARGE_TIME.get(action, 0.4)
