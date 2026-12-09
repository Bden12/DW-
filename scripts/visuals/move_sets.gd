class_name MoveSets
extends RefCounted
## Each weapon family's own moves (docs/art/README.md §7, Weapon move sets): which keyed action
## every hit of its combo plays, its finisher, the wind-up held while charging, the charged
## release, and how long each takes. The poses use CreatureModel's channels (see
## CreatureModel.KEYS) plus these, added for weapons:
##   off_yaw (other arm sweep, + = toward the right, across the body), blade (the held weapon's
##   pitch in the hand, + = tip up; arm + blade = 0 holds it level when the arm points forward),
##   spin (the whole body turns about its feet, + = to the left; a full turn ends at TAU),
##   air (m: the whole body leaves the ground, feet and all).
## The feel of each family comes from its timing as much as its shapes: light weapons snap
## (short anticipation, contact early), heavy ones load up (long, deep anticipation, contact
## late, a big squash on landing and a long recovery).

## family → {combo: actions for the hits before the last (repeating), finisher, windup (held
## while charging), charge (the charged release), shot (guns), dual (a blade in each hand)}.
const FAMILIES := {
	"Longblade": {"combo": ["attack", "attack2", "lb_thrust"], "finisher": "lb_rise",
		"windup": "windup", "charge": "charge"},
	"Twinblades": {"combo": ["tw_r", "tw_l", "tw_r", "tw_l", "tw_spin"], "finisher": "tw_cross",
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
}
## Anything else (a weapon without its own set, enemies): the shared swings.
const DEFAULT := {"combo": ["attack", "attack2"], "finisher": "charge", "windup": "windup",
	"charge": "charge", "shot": "shoot"}

const KEYS := {
	# --- Longblade: flat sweeps (the shared forehand/backhand), a straight thrust, and a rising
	# slash finisher that lifts the body onto its toes.
	"lb_thrust": [
		[0.18, {"arm": 0.4, "blade": 0.4, "lunge": -0.12, "twist": -0.5, "sq": -0.1, "lean": -0.05, "stance": 0.2, "off": 0.4}, "io"],
		[0.3, {"arm": -1.3, "blade": -1.3, "lunge": 0.55, "twist": 0.35, "lean": 0.3, "sq": 0.12, "stance": 0.45, "off": 0.5}, "out"],
		[0.6, {"arm": -1.25, "blade": -1.25, "lunge": 0.6, "twist": 0.3, "lean": 0.26, "stance": 0.45, "off": 0.45}, "out"],
		[1.0, {}, "io"]],
	"lb_rise": [
		[0.24, {"arm": 0.5, "arm_yaw": -0.9, "twist": -0.5, "lean": 0.12, "sq": -0.16, "rise": -0.05, "stance": 0.3, "head": 0.1, "off": 0.3}, "io"],
		[0.38, {"arm": -2.4, "arm_yaw": 0.9, "twist": 0.5, "lean": -0.15, "sq": 0.18, "rise": 0.06, "air": 0.12, "lunge": 0.3, "stance": 0.2, "head": -0.25, "off": -0.8}, "out"],
		[0.7, {"arm": -2.6, "arm_yaw": 1.1, "twist": 0.55, "lean": -0.12, "sq": 0.05, "rise": 0.03, "lunge": 0.32, "head": -0.2, "off": -0.7}, "out"],
		[1.0, {}, "io"]],

	# --- Twinblades: quick cuts that alternate hands, a whirl with both arms out, and a cross
	# slash (both blades come down in an X).
	"tw_r": [
		[0.14, {"arm": -1.0, "arm_yaw": -1.0, "twist": -0.3, "sq": -0.05, "off": -0.6, "off_yaw": -0.3, "stance": 0.15}, "io"],
		[0.3, {"arm": -0.2, "arm_yaw": 0.9, "twist": 0.35, "lunge": 0.2, "lean": 0.15, "sq": 0.06, "off": -0.7, "off_yaw": -0.2, "stance": 0.25}, "out"],
		[0.6, {"arm": 0.0, "arm_yaw": 1.1, "twist": 0.4, "lunge": 0.22, "lean": 0.12, "off": -0.6, "stance": 0.25}, "out"],
		[1.0, {}, "io"]],
	"tw_l": [
		[0.14, {"off": -1.0, "off_yaw": -1.0, "twist": 0.3, "sq": -0.05, "arm": -0.6, "arm_yaw": 0.3, "stance": 0.15}, "io"],
		[0.3, {"off": -0.2, "off_yaw": 0.9, "twist": -0.35, "lunge": 0.2, "lean": 0.15, "sq": 0.06, "arm": -0.7, "arm_yaw": 0.2, "stance": 0.25}, "out"],
		[0.6, {"off": 0.0, "off_yaw": 1.1, "twist": -0.4, "lunge": 0.22, "lean": 0.12, "arm": -0.6, "stance": 0.25}, "out"],
		[1.0, {}, "io"]],
	"tw_spin": [
		[0.14, {"arm": -1.4, "blade": -1.4, "arm_yaw": -1.4, "off": -1.4, "off_yaw": -1.4, "twist": -0.3, "spin": -0.35, "sq": -0.1}, "io"],
		[0.62, {"arm": -1.4, "blade": -1.4, "arm_yaw": -1.4, "off": -1.4, "off_yaw": -1.4, "spin": TAU, "air": 0.1, "sq": 0.08}, "io"],
		[1.0, {"spin": TAU}, "io"]],
	"tw_cross": [
		[0.25, {"arm": -2.7, "arm_yaw": -0.6, "off": -2.7, "off_yaw": -0.6, "lean": -0.2, "sq": -0.12, "lunge": -0.06, "head": -0.2, "stance": 0.2}, "io"],
		[0.4, {"arm": 0.2, "arm_yaw": 0.8, "off": 0.2, "off_yaw": 0.8, "lean": 0.4, "sq": -0.12, "lunge": 0.5, "head": 0.15, "stance": 0.4}, "out"],
		[0.7, {"arm": 0.25, "arm_yaw": 0.9, "off": 0.25, "off_yaw": 0.9, "lean": 0.35, "lunge": 0.5, "head": 0.1, "stance": 0.4}, "out"],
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
		[0.3, {"arm": -0.9, "arm_yaw": -1.6, "off": -0.9, "off_yaw": 1.2, "twist": -0.8, "lean": -0.12, "sq": -0.12, "lunge": -0.12, "stance": 0.35, "head": 0.05}, "io"],
		[0.44, {"arm": -0.7, "arm_yaw": 1.2, "off": -0.7, "off_yaw": -1.0, "twist": 0.75, "lean": 0.3, "sq": 0.08, "lunge": 0.45, "stance": 0.5}, "out"],
		[0.78, {"arm": -0.5, "arm_yaw": 1.7, "off": -0.5, "off_yaw": -1.3, "twist": 0.95, "lean": 0.3, "sq": -0.05, "lunge": 0.5, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"gb_back": [
		[0.28, {"arm": -0.6, "arm_yaw": 1.5, "off": -0.6, "off_yaw": -1.2, "twist": 0.8, "lean": -0.1, "sq": -0.12, "lunge": -0.05, "stance": 0.35}, "io"],
		[0.42, {"arm": -1.0, "arm_yaw": -1.2, "off": -1.0, "off_yaw": 1.0, "twist": -0.75, "lean": 0.28, "sq": 0.1, "lunge": 0.45, "stance": 0.5}, "out"],
		[0.76, {"arm": -1.1, "arm_yaw": -1.6, "off": -1.1, "off_yaw": 1.3, "twist": -0.9, "lean": 0.25, "lunge": 0.5, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"gb_slam": [
		[0.34, {"arm": -3.0, "off": -3.0, "lean": -0.35, "sq": 0.12, "rise": 0.08, "lunge": -0.1, "head": -0.3, "stance": 0.25}, "io"],
		[0.46, {"arm": 0.5, "off": 0.5, "lean": 0.42, "sq": -0.22, "rise": -0.08, "lunge": 0.55, "head": 0.25, "stance": 0.5}, "in"],
		[0.8, {"arm": 0.45, "off": 0.45, "lean": 0.38, "sq": -0.1, "lunge": 0.55, "head": 0.2, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"gb_windup": [
		[0.35, {"arm": -2.6, "arm_yaw": -0.9, "off": -2.4, "off_yaw": 0.6, "twist": -0.6, "lean": -0.15, "sq": -0.12, "lunge": -0.1, "stance": 0.35}, "io"],
		[1.0, {"arm": -2.7, "arm_yaw": -1.0, "off": -2.5, "off_yaw": 0.65, "twist": -0.66, "lean": -0.18, "sq": -0.15, "lunge": -0.12, "stance": 0.38}, "io"]],

	# --- Double-Head Axe: heavy diagonal chops down and back up, and a full spin with the axe
	# held out (it hits all round, so it looks it).
	"da_chop": [
		[0.28, {"arm": -2.6, "arm_yaw": -0.7, "off": -2.2, "off_yaw": 0.5, "twist": -0.45, "lean": -0.2, "sq": -0.12, "lunge": -0.08, "stance": 0.3}, "io"],
		[0.42, {"arm": 0.3, "arm_yaw": 0.8, "off": 0.2, "off_yaw": -0.6, "twist": 0.4, "lean": 0.36, "sq": -0.14, "lunge": 0.4, "stance": 0.45, "head": 0.15}, "in"],
		[0.74, {"arm": 0.35, "arm_yaw": 0.9, "off": 0.25, "off_yaw": -0.7, "twist": 0.45, "lean": 0.3, "lunge": 0.42, "stance": 0.45, "head": 0.1}, "out"],
		[1.0, {}, "io"]],
	"da_upper": [
		[0.26, {"arm": 0.4, "arm_yaw": 1.0, "off": 0.3, "off_yaw": -0.8, "twist": 0.5, "lean": 0.25, "sq": -0.12, "stance": 0.35}, "io"],
		[0.4, {"arm": -2.3, "arm_yaw": -0.8, "off": -2.0, "off_yaw": 0.6, "twist": -0.45, "lean": -0.15, "sq": 0.16, "rise": 0.08, "lunge": 0.3, "stance": 0.3, "head": -0.2}, "out"],
		[0.72, {"arm": -2.5, "arm_yaw": -1.0, "off": -2.2, "off_yaw": 0.7, "twist": -0.5, "lean": -0.12, "rise": 0.04, "lunge": 0.32, "stance": 0.3, "head": -0.15}, "out"],
		[1.0, {}, "io"]],
	"da_spin": [
		[0.22, {"arm": -1.35, "blade": -1.35, "arm_yaw": -1.5, "off": -1.2, "off_yaw": 1.0, "twist": -0.6, "spin": -0.5, "sq": -0.12, "lean": 0.1, "stance": 0.4}, "io"],
		[0.7, {"arm": -1.35, "blade": -1.35, "arm_yaw": -1.5, "off": -1.2, "off_yaw": 1.0, "twist": 0.2, "spin": TAU + 0.3, "sq": 0.05, "lean": 0.15, "lunge": 0.2, "stance": 0.45}, "io"],
		[1.0, {"spin": TAU}, "io"]],
	"da_windup": [
		[0.35, {"arm": -1.2, "blade": -1.2, "arm_yaw": -1.6, "off": -1.1, "off_yaw": 1.0, "twist": -0.8, "spin": -0.6, "sq": -0.14, "lean": 0.15, "lunge": -0.05, "stance": 0.4}, "io"],
		[1.0, {"arm": -1.25, "blade": -1.25, "arm_yaw": -1.7, "off": -1.15, "off_yaw": 1.05, "twist": -0.86, "spin": -0.68, "sq": -0.17, "lean": 0.17, "lunge": -0.06, "stance": 0.42}, "io"]],

	# --- Honed Axe: overhead chops straight into the ground, then a leap that comes down axe
	# first.
	"ha_chop": [
		[0.28, {"arm": -2.9, "off": -2.6, "lean": -0.25, "sq": -0.1, "rise": 0.02, "lunge": -0.08, "head": -0.2, "stance": 0.25}, "io"],
		[0.4, {"arm": 0.55, "off": 0.45, "lean": 0.38, "sq": -0.16, "lunge": 0.35, "head": 0.2, "stance": 0.4}, "in"],
		[0.72, {"arm": 0.5, "off": 0.4, "lean": 0.34, "sq": -0.06, "lunge": 0.35, "head": 0.15, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],
	"ha_chop2": [
		[0.26, {"arm": -2.6, "arm_yaw": 0.7, "off": -2.3, "off_yaw": -0.5, "twist": 0.4, "lean": -0.2, "sq": -0.1, "stance": 0.25}, "io"],
		[0.38, {"arm": 0.4, "arm_yaw": -0.5, "off": 0.3, "off_yaw": 0.4, "twist": -0.35, "lean": 0.36, "sq": -0.15, "lunge": 0.35, "head": 0.15, "stance": 0.4}, "in"],
		[0.7, {"arm": 0.45, "arm_yaw": -0.55, "off": 0.35, "off_yaw": 0.45, "twist": -0.4, "lean": 0.32, "sq": -0.05, "lunge": 0.36, "head": 0.1, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],
	"ha_leap": [
		[0.2, {"arm": -1.0, "off": -1.0, "sq": -0.22, "lean": 0.25, "rise": -0.06, "head": 0.1, "stance": 0.3}, "io"],
		[0.42, {"arm": -3.0, "off": -2.8, "sq": 0.18, "lean": -0.25, "air": 0.5, "lunge": 0.45, "head": -0.25, "stance": 0.1}, "out"],
		[0.52, {"arm": 0.6, "off": 0.5, "sq": -0.26, "lean": 0.4, "air": 0.0, "lunge": 0.8, "head": 0.25, "stance": 0.5}, "in"],
		[0.82, {"arm": 0.55, "off": 0.45, "sq": -0.1, "lean": 0.34, "lunge": 0.8, "head": 0.2, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"ha_windup": [
		[0.35, {"arm": -2.9, "off": -2.7, "sq": -0.2, "lean": -0.1, "rise": -0.06, "head": -0.15, "stance": 0.35}, "io"],
		[1.0, {"arm": -3.0, "off": -2.8, "sq": -0.23, "lean": -0.12, "rise": -0.07, "head": -0.17, "stance": 0.38}, "io"]],

	# --- Thin Axe: long reaching sweeps from an outstretched arm, a crouched sweep at the legs,
	# and a lunge that stretches the whole body out.
	"ta_reach": [
		[0.22, {"arm": -1.0, "blade": -0.6, "arm_yaw": -1.5, "twist": -0.6, "sq": -0.08, "lunge": -0.05, "stance": 0.3, "off": 0.4}, "io"],
		[0.38, {"arm": -1.1, "blade": -0.7, "arm_yaw": 1.2, "twist": 0.6, "lean": 0.35, "sq": 0.08, "lunge": 0.45, "stance": 0.45, "off": 0.5}, "out"],
		[0.7, {"arm": -1.0, "blade": -0.6, "arm_yaw": 1.6, "twist": 0.7, "lean": 0.3, "lunge": 0.48, "stance": 0.45, "off": 0.45}, "out"],
		[1.0, {}, "io"]],
	"ta_reach2": [
		[0.22, {"arm": -1.0, "blade": -0.6, "arm_yaw": 1.5, "twist": 0.6, "sq": -0.08, "lunge": -0.05, "stance": 0.3, "off": 0.4}, "io"],
		[0.38, {"arm": -1.1, "blade": -0.7, "arm_yaw": -1.2, "twist": -0.6, "lean": 0.35, "sq": 0.08, "lunge": 0.45, "stance": 0.45, "off": 0.5}, "out"],
		[0.7, {"arm": -1.0, "blade": -0.6, "arm_yaw": -1.6, "twist": -0.7, "lean": 0.3, "lunge": 0.48, "stance": 0.45, "off": 0.45}, "out"],
		[1.0, {}, "io"]],
	"ta_low": [
		[0.22, {"arm": -0.2, "blade": -0.5, "arm_yaw": -1.4, "twist": -0.5, "sq": -0.2, "lean": 0.35, "rise": -0.08, "stance": 0.45, "head": 0.2, "off": 0.2}, "io"],
		[0.38, {"arm": -0.3, "blade": -0.5, "arm_yaw": 1.3, "twist": 0.6, "sq": -0.22, "lean": 0.5, "rise": -0.1, "lunge": 0.35, "stance": 0.55, "head": 0.25, "off": 0.3}, "out"],
		[0.7, {"arm": -0.25, "blade": -0.5, "arm_yaw": 1.6, "twist": 0.7, "sq": -0.15, "lean": 0.45, "rise": -0.08, "lunge": 0.38, "stance": 0.55, "head": 0.2, "off": 0.3}, "out"],
		[1.0, {}, "io"]],
	"ta_lunge": [
		[0.3, {"arm": 0.3, "blade": 0.3, "lunge": -0.3, "lean": -0.15, "sq": -0.12, "twist": -0.5, "stance": 0.35, "off": -0.6, "head": 0.05}, "io"],
		[0.42, {"arm": -1.35, "blade": -1.35, "lunge": 0.9, "lean": 0.45, "sq": 0.16, "twist": 0.25, "stance": 0.6, "off": 0.6, "head": 0.1}, "out"],
		[0.75, {"arm": -1.3, "blade": -1.3, "lunge": 0.92, "lean": 0.4, "sq": 0.04, "twist": 0.2, "stance": 0.6, "off": 0.5}, "out"],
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
}

## Contact frame of each action (share of its time).
const CONTACT := {"lb_thrust": 0.3, "lb_rise": 0.38,
	"tw_r": 0.3, "tw_l": 0.3, "tw_spin": 0.38, "tw_cross": 0.4, "tw_whirl": 0.4,
	"gb_sweep": 0.44, "gb_back": 0.42, "gb_slam": 0.46,
	"da_chop": 0.42, "da_upper": 0.4, "da_spin": 0.46,
	"ha_chop": 0.4, "ha_chop2": 0.38, "ha_leap": 0.52,
	"ta_reach": 0.38, "ta_reach2": 0.38, "ta_low": 0.38, "ta_lunge": 0.42,
	"hc_shot": 0.1, "rf_shot": 0.12, "sg_shot": 0.1}

## How long an action may last: [shortest, longest] (seconds). A swing lasts 1.4x the weapon's
## time between hits, kept within this; heavy moves get room to load up, quick ones stay quick.
const TIME := {"attack": [0.28, 0.42], "attack2": [0.28, 0.42], "charge": [0.34, 0.5], "shoot": [0.2, 0.35],
	"lb_thrust": [0.28, 0.42], "lb_rise": [0.38, 0.5],
	"tw_r": [0.22, 0.3], "tw_l": [0.22, 0.3], "tw_spin": [0.3, 0.4], "tw_cross": [0.36, 0.46], "tw_whirl": [0.5, 0.6],
	"gb_sweep": [0.55, 0.7], "gb_back": [0.55, 0.7], "gb_slam": [0.7, 0.85],
	"da_chop": [0.45, 0.6], "da_upper": [0.45, 0.6], "da_spin": [0.6, 0.75],
	"ha_chop": [0.45, 0.58], "ha_chop2": [0.45, 0.58], "ha_leap": [0.7, 0.85],
	"ta_reach": [0.36, 0.48], "ta_reach2": [0.36, 0.48], "ta_low": [0.36, 0.48], "ta_lunge": [0.45, 0.6],
	"hc_shot": [0.22, 0.32], "rf_shot": [0.35, 0.55], "sg_shot": [0.3, 0.45]}

## How long a charged release lasts (out of a held wind-up, so the anticipation is short).
const CHARGE_TIME := {"charge": 0.34, "tw_whirl": 0.5, "gb_slam": 0.5, "da_spin": 0.5,
	"ha_leap": 0.55, "ta_lunge": 0.4}

## Held poses (reached in a fixed time, then held, trembling, however long the button is held).
const HOLDS := ["windup", "tw_windup", "gb_windup", "da_windup", "ha_windup", "ta_windup", "gun_windup"]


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
