class_name EnemyMoves
extends RefCounted
## Each enemy kind's own keyed actions (docs/art/README.md §7, Enemy moves), in CreatureModel's
## channels (see CreatureModel.KEYS and MoveSets), plus:
##   tumble (rad: the whole body rolls forward over itself; a curled beetle rolling along)
##   vanish (0..1: the body shrinks away to nothing; a blink)
## Held poses (in HOLDS) are reached in 0.3 s and held as the tell for as long as the wind-up
## lasts. The rest play once over the time the enemy gives them; CONTACT is when the blow lands.

const KEYS := {
	# --- Gristlehop: a coiled crouch, a snapping lunge-bite, a hop back out; its pounce is a
	# real leap (the body arcs through the air onto the circle).
	"gh_coil": [
		[0.35, {"sq": -0.22, "lean": 0.22, "rise": -0.05, "head": 0.15, "lunge": -0.12, "arm": -0.4, "off": -0.4}, "io"],
		[1.0, {"sq": -0.26, "lean": 0.26, "rise": -0.06, "head": 0.18, "lunge": -0.14, "arm": -0.45, "off": -0.45}, "io"]],
	"gh_bite": [
		[0.25, {"sq": 0.16, "lean": 0.45, "lunge": 0.5, "head": 0.3, "air": 0.12, "arm": -1.3, "off": -1.3}, "out"],
		[0.55, {"sq": -0.08, "lean": 0.3, "lunge": 0.45, "head": 0.2, "arm": -0.9, "off": -0.9}, "out"],
		[1.0, {}, "io"]],
	# The second bite of its string (step 37): snapped from the other side, head twisted, a deeper
	# lunge; the long recovery after it is the punish.
	"gh_bite2": [
		[0.22, {"sq": 0.18, "lean": 0.5, "lunge": 0.6, "head": 0.35, "twist": 0.45, "roll": 0.15, "air": 0.08, "arm": -1.4, "off": -1.0}, "out"],
		[0.5, {"sq": -0.1, "lean": 0.35, "lunge": 0.55, "head": 0.25, "twist": 0.3, "roll": 0.1, "arm": -1.0, "off": -0.8}, "out"],
		[1.0, {}, "io"]],
	# --- Brood Frog (step 289): the crouch (held) draws it down and back; the bite throws it forward, jaws wide.
	"bf_coil": [
		[0.4, {"sq": -0.3, "lean": -0.2, "rise": -0.06, "head": -0.25, "lunge": -0.12}, "io"],
		[1.0, {"sq": -0.36, "lean": -0.24, "rise": -0.08, "head": -0.3, "lunge": -0.14}, "io"]],
	"bf_bite": [
		[0.25, {"sq": 0.22, "lean": 0.45, "lunge": 0.5, "head": 0.4, "air": 0.25}, "out"],
		[0.6, {"sq": -0.1, "lean": 0.35, "lunge": 0.45, "head": 0.25, "air": 0.1}, "out"],
		[1.0, {}, "io"]],
	# The taught bite (step 498, Firstlight Dell): after the held crouch it rears up and draws back, the "now" cue,
	# hangs there a beat, then lunges. Contact 0.4 s after the cue starts, so it can be answered.
	"gh_bite_slow": [
		[0.22, {"sq": 0.2, "lean": -0.22, "air": 0.3, "head": -0.3, "lunge": -0.12, "arm": -1.8, "off": -1.8}, "out"],
		[0.36, {"sq": 0.22, "lean": -0.25, "air": 0.34, "head": -0.35, "lunge": -0.14, "arm": -2.0, "off": -2.0}, "io"],
		[0.5, {"sq": 0.12, "lean": 0.48, "lunge": 0.55, "head": 0.35, "air": 0.1, "arm": -1.3, "off": -1.3}, "in"],
		[0.72, {"sq": -0.1, "lean": 0.3, "lunge": 0.45, "head": 0.2, "arm": -0.9, "off": -0.9}, "out"],
		[1.0, {}, "io"]],
	"gh_hop_back": [
		[0.3, {"air": 0.35, "lean": -0.25, "sq": 0.1, "head": -0.1}, "out"],
		[0.75, {"air": 0.0, "sq": -0.15, "lean": 0.05}, "in"],
		[1.0, {}, "io"]],
	"gh_leap": [
		[0.15, {"sq": 0.2, "lean": -0.3, "air": 0.55, "head": -0.2, "arm": -1.8, "off": -1.8}, "out"],
		[0.7, {"sq": 0.1, "lean": 0.35, "air": 0.7, "head": 0.2, "arm": -2.2, "off": -2.2}, "io"],
		[0.85, {"sq": -0.28, "lean": 0.3, "air": 0.0, "arm": -0.4, "off": -0.4}, "in"],
		[1.0, {"sq": -0.1}, "out"]],

	# --- Rustcarapace: head lowered to aim, a horn jab; for its special it curls into a ball,
	# rolls down the line and comes up dazed (the punish window).
	"rc_lower": [
		[0.35, {"lean": 0.3, "head": 0.4, "sq": -0.12, "lunge": -0.15, "stance": 0.2}, "io"],
		[1.0, {"lean": 0.34, "head": 0.45, "sq": -0.15, "lunge": -0.17, "stance": 0.22}, "io"]],
	"rc_jab": [
		[0.2, {"lean": 0.4, "head": 0.55, "lunge": 0.3, "sq": 0.1, "arm": -0.8, "off": -0.8}, "out"],
		[0.55, {"lean": 0.35, "head": 0.5, "lunge": 0.26}, "out"],
		[1.0, {}, "io"]],
	"rc_curl": [
		[0.35, {"sq": -0.3, "lean": 0.5, "head": 0.6, "rise": -0.08, "tuck": 1.0, "arm": -0.55, "off": -0.55}, "io"],
		[1.0, {"sq": -0.34, "lean": 0.55, "head": 0.65, "rise": -0.1, "tuck": 1.0, "arm": -0.55, "off": -0.55}, "io"]],
	"rc_roll": [
		[0.08, {"sq": -0.3, "lean": 0.5, "head": 0.6, "rise": 0.05, "tuck": 1.0, "arm": 0.6, "off": 0.6, "tumble": 0.5}, "out"],
		[0.92, {"sq": -0.3, "lean": 0.5, "head": 0.6, "rise": 0.05, "tuck": 1.0, "arm": 0.6, "off": 0.6, "tumble": 3.0 * TAU}, "linear"],
		[1.0, {"tumble": 3.0 * TAU, "sq": -0.15}, "out"]],
	# Its follow-up (step 37): rears up on its back legs out of the roll (the held tell, with the
	# ring filling), then slams down, shell first.
	"rc_stomp": [
		[0.45, {"lean": -0.45, "rise": 0.22, "sq": 0.18, "head": -0.3, "arm": -1.6, "off": -1.6, "stance": 0.3}, "io"],
		[0.62, {"lean": -0.5, "rise": 0.26, "sq": 0.2, "head": -0.35, "arm": -1.8, "off": -1.8, "stance": 0.3}, "io"],
		[0.72, {"lean": 0.45, "rise": -0.12, "sq": -0.32, "head": 0.4, "arm": 0.3, "off": 0.3, "stance": 0.4}, "in"],
		[1.0, {}, "io"]],
	# On death (step 46, GDD 08 On-death effects): fallen on its back, legs kicking while the
	# shell swells and glows red (held: the fuse, with the ring filling), then it bursts apart.
	"rc_fuse": [
		[0.35, {"fall": 1.5, "sq": 0.12, "rise": 0.03, "head": 0.2, "arm": -1.8, "off": -2.6}, "io"],
		[0.65, {"fall": 1.5, "sq": 0.18, "rise": 0.04, "head": 0.1, "arm": -2.6, "off": -1.8}, "io"],
		[1.0, {"fall": 1.5, "sq": 0.22, "rise": 0.05, "head": 0.2, "arm": -1.8, "off": -2.6}, "io"]],
	"rc_burst": [
		[0.12, {"fall": 1.5, "sq": -0.2, "rise": 0.0, "arm": -1.2, "off": -1.2}, "in"],
		[0.25, {"fall": 1.5, "sq": 0.45, "rise": 0.12, "arm": -3.0, "off": -3.0, "vanish": 0.4}, "out"],
		[0.5, {"fall": 1.5, "sq": 0.3, "vanish": 1.0}, "out"],
		[1.0, {"fall": 1.5, "vanish": 1.0}, "io"]],
	# Any kind, parried: knocked back off balance, then a dizzy sway until it comes round.
	"stunned": [
		[0.1, {"lean": -0.45, "lunge": -0.25, "sq": -0.15, "head": -0.4, "arm": -0.9, "off": -0.9, "rise": 0.04}, "out"],
		[0.3, {"lean": -0.2, "roll": 0.28, "sq": -0.1, "head": 0.25, "arm": 0.3, "off": 0.3}, "io"],
		[0.5, {"lean": -0.1, "roll": -0.25, "sq": -0.08, "head": 0.3, "arm": 0.3, "off": 0.3}, "io"],
		[0.7, {"lean": -0.05, "roll": 0.2, "sq": -0.06, "head": 0.25, "arm": 0.25, "off": 0.25}, "io"],
		[0.88, {"roll": -0.1, "head": 0.1}, "io"],
		[1.0, {}, "io"]],
	"rc_dazed": [
		[0.25, {"roll": 0.25, "sq": -0.1, "head": -0.25, "lean": -0.1}, "io"],
		[0.55, {"roll": -0.22, "sq": -0.05, "head": -0.15}, "io"],
		[0.8, {"roll": 0.12, "head": -0.1}, "io"],
		[1.0, {}, "io"]],

	# --- Mirebulb: rears and spits; a squash-and-burst puff that pushes you off; sinks to plant
	# its bulbs and pops back up.
	"mb_spit": [
		[0.35, {"lean": -0.3, "sq": 0.15, "rise": 0.04, "head": -0.2}, "io"],
		[0.5, {"lean": 0.35, "sq": -0.15, "lunge": 0.15, "head": 0.25}, "out"],
		[1.0, {}, "io"]],
	"mb_puff": [
		[0.7, {"sq": -0.3, "rise": -0.08, "arm": 0.4, "off": 0.4}, "in"],
		[0.8, {"sq": 0.3, "rise": 0.1, "arm": -1.6, "off": -1.6}, "out"],
		[1.0, {}, "io"]],
	# On death: keeled over, the bulb swelling and pulsing (held: the ring fills), then it pops
	# into a spore cloud and is gone.
	"mb_wilt": [
		[0.35, {"fall": 1.2, "sq": 0.2, "rise": -0.05, "arm": 0.5, "off": 0.5}, "io"],
		[0.65, {"fall": 1.25, "sq": 0.3, "rise": -0.04, "arm": 0.6, "off": 0.6}, "io"],
		[1.0, {"fall": 1.2, "sq": 0.36, "rise": -0.05, "arm": 0.5, "off": 0.5}, "io"]],
	"mb_pop": [
		[0.15, {"fall": 1.2, "sq": -0.25, "rise": -0.08}, "in"],
		[0.3, {"fall": 1.2, "sq": 0.5, "rise": 0.08, "arm": -2.0, "off": -2.0, "vanish": 0.5}, "out"],
		[0.55, {"fall": 1.2, "vanish": 1.0}, "out"],
		[1.0, {"fall": 1.2, "vanish": 1.0}, "io"]],
	"mb_plant": [
		[0.4, {"rise": -0.2, "sq": -0.25, "lean": 0.2, "arm": 0.5, "off": 0.5}, "io"],
		[0.6, {"rise": 0.08, "sq": 0.2, "lean": -0.1, "arm": -2.0, "off": -2.0}, "out"],
		[1.0, {}, "io"]],

	# Bulb patterns (step 37): sunk low and swaying while the ring roots round you (held), and a
	# pumping beat for each bulb of a chasing trail.
	"mb_root": [
		[0.35, {"rise": -0.22, "sq": -0.28, "lean": 0.15, "arm": 0.6, "off": 0.6}, "io"],
		[0.65, {"rise": -0.24, "sq": -0.3, "lean": 0.18, "roll": 0.12, "arm": 0.65, "off": 0.65}, "io"],
		[1.0, {"rise": -0.24, "sq": -0.3, "lean": 0.18, "roll": -0.12, "arm": 0.65, "off": 0.65}, "io"]],
	"mb_chase": [
		[0.1, {"sq": -0.2, "rise": -0.06, "lean": 0.2}, "in"],
		[0.2, {"sq": 0.15, "rise": 0.04, "lean": -0.1, "arm": -1.2, "off": -1.2}, "out"],
		[0.3, {"sq": -0.2, "rise": -0.06, "lean": 0.2}, "in"],
		[0.4, {"sq": 0.15, "rise": 0.04, "lean": -0.1, "arm": -1.2, "off": -1.2}, "out"],
		[0.5, {"sq": -0.2, "rise": -0.06, "lean": 0.2}, "in"],
		[0.6, {"sq": 0.15, "rise": 0.04, "lean": -0.1, "arm": -1.2, "off": -1.2}, "out"],
		[0.7, {"sq": -0.2, "rise": -0.06, "lean": 0.2}, "in"],
		[0.8, {"sq": 0.15, "rise": 0.04, "lean": -0.1, "arm": -1.2, "off": -1.2}, "out"],
		[1.0, {}, "io"]],

	# --- Stormwing: a head-jab as it spits a bolt; rears up wings flared (the tell), then dives
	# along the line with the body stretched flat.
	"sw_spit": [
		[0.3, {"lean": -0.35, "head": -0.3, "rise": 0.1}, "io"],
		[0.45, {"lean": 0.3, "head": 0.3, "lunge": 0.2}, "out"],
		[1.0, {}, "io"]],
	"sw_rear": [
		[0.35, {"lean": -0.5, "rise": 0.3, "head": -0.3, "sq": 0.1, "wing": 0.75, "sweep": -0.15}, "io"],
		[1.0, {"lean": -0.55, "rise": 0.34, "head": -0.34, "sq": 0.12, "wing": 0.85, "sweep": -0.2}, "io"]],
	# On Hard, a lone one's first dive (step 37): it rears, sags as if it gives up, then rears
	# again and holds; the line telegraph stays up all the while.
	"sw_feint": [
		[0.2, {"lean": -0.5, "rise": 0.3, "head": -0.3, "sq": 0.1, "wing": 0.75, "sweep": -0.15}, "io"],
		[0.42, {"lean": -0.15, "rise": 0.12, "head": -0.1, "sq": -0.05, "wing": 0.1, "sweep": 0}, "io"],
		[0.62, {"lean": -0.55, "rise": 0.34, "head": -0.34, "sq": 0.12, "wing": 0.8, "sweep": -0.15}, "io"],
		[1.0, {"lean": -0.58, "rise": 0.36, "head": -0.36, "sq": 0.13, "wing": 0.85, "sweep": -0.2}, "io"]],
	"sw_dive": [
		[0.15, {"lean": 0.9, "sq": 0.25, "rise": -0.3, "head": 0.2, "wing": 0.1, "sweep": -0.75}, "out"],
		[0.85, {"lean": 0.85, "sq": 0.22, "rise": -0.3, "head": 0.2, "wing": 0.1, "sweep": -0.75}, "linear"],
		[1.0, {}, "io"]],

	# --- Sporewing (step 125, evolved Stormwing): heavier and lazier than its parent. It spits
	# with a sideways head-shake (a gob, not a bolt); rears with a rolling sway as its sacs swell
	# (the tell); dives rolling side to side, shaking bombs loose; for the spore rain it climbs and
	# shivers, every sac shaking, then droops.
	"sp_spit": [
		[0.3, {"lean": -0.25, "head": -0.4, "rise": 0.06, "twist": 0.25, "sq": 0.08}, "io"],
		[0.45, {"lean": 0.25, "head": 0.38, "lunge": 0.15, "twist": -0.2, "sq": -0.06}, "out"],
		[1.0, {}, "io"]],
	"sp_rear": [
		[0.4, {"lean": -0.45, "rise": 0.26, "head": -0.25, "sq": 0.16, "roll": 0.08, "wing": 0.7, "sweep": -0.1}, "io"],
		[0.7, {"lean": -0.48, "rise": 0.28, "head": -0.28, "sq": 0.18, "roll": -0.08, "wing": 0.75, "sweep": -0.1}, "io"],
		[1.0, {"lean": -0.5, "rise": 0.3, "head": -0.3, "sq": 0.2, "roll": 0.0, "wing": 0.8, "sweep": -0.15}, "io"]],
	"sp_feint": [
		[0.2, {"lean": -0.45, "rise": 0.26, "head": -0.25, "sq": 0.16, "roll": 0.08, "wing": 0.7, "sweep": -0.1}, "io"],
		[0.42, {"lean": -0.1, "rise": 0.08, "head": -0.05, "sq": -0.06, "roll": -0.05, "wing": 0.1, "sweep": 0}, "io"],
		[0.62, {"lean": -0.48, "rise": 0.28, "head": -0.28, "sq": 0.18, "roll": 0.08, "wing": 0.75, "sweep": -0.1}, "io"],
		[1.0, {"lean": -0.52, "rise": 0.31, "head": -0.31, "sq": 0.2, "roll": -0.04, "wing": 0.8, "sweep": -0.15}, "io"]],
	"sp_dive": [
		[0.15, {"lean": 0.8, "sq": 0.18, "rise": -0.26, "head": 0.2, "roll": 0.18, "wing": 0.15, "sweep": -0.6}, "out"],
		[0.4, {"lean": 0.78, "sq": 0.16, "rise": -0.28, "head": 0.18, "roll": -0.18, "wing": 0.15, "sweep": -0.6}, "io"],
		[0.65, {"lean": 0.78, "sq": 0.16, "rise": -0.28, "head": 0.18, "roll": 0.18, "wing": 0.15, "sweep": -0.6}, "io"],
		[0.88, {"lean": 0.75, "sq": 0.15, "rise": -0.27, "head": 0.18, "roll": -0.12, "wing": 0.15, "sweep": -0.6}, "io"],
		[1.0, {}, "io"]],
	"sp_shake": [
		[0.25, {"rise": 0.4, "lean": -0.2, "sq": 0.2, "head": -0.2}, "io"],
		[0.4, {"rise": 0.42, "lean": -0.15, "sq": 0.24, "roll": 0.2, "head": -0.1}, "io"],
		[0.55, {"rise": 0.42, "lean": -0.15, "sq": 0.24, "roll": -0.2, "head": -0.1}, "io"],
		[0.7, {"rise": 0.42, "lean": -0.15, "sq": 0.24, "roll": 0.2, "head": -0.1}, "io"],
		[0.85, {"rise": 0.3, "lean": 0.2, "sq": -0.12, "roll": 0.0, "head": 0.3}, "out"],
		[1.0, {}, "io"]],

	# --- Hexlantern: swings its lantern arm to loose a bolt; lifts both arms for the ward; folds
	# away to nothing and back to blink.
	"hx_bolt": [
		[0.35, {"arm": -1.6, "lean": -0.1, "head": -0.1}, "io"],
		[0.5, {"arm": -1.0, "lunge": 0.15, "lean": 0.15}, "out"],
		[1.0, {}, "io"]],
	"hx_ward": [
		[0.5, {"arm": -2.8, "off": -2.8, "rise": 0.25, "sq": 0.15, "head": -0.3}, "io"],
		[0.85, {"arm": -2.9, "off": -2.9, "rise": 0.28, "sq": 0.17, "head": -0.32}, "io"],
		[1.0, {}, "io"]],
	# The tether (step 37): both arms flung out to the two allies it links, lifted, swaying with
	# the strain (held while the beam forms).
	"hx_tether": [
		[0.4, {"arm": -1.5, "off": -1.5, "arm_yaw": -0.9, "rise": 0.15, "sq": 0.1, "head": -0.2}, "io"],
		[0.7, {"arm": -1.6, "off": -1.6, "arm_yaw": -1.0, "rise": 0.18, "sq": 0.12, "head": -0.22, "roll": 0.1}, "io"],
		[1.0, {"arm": -1.6, "off": -1.6, "arm_yaw": -1.0, "rise": 0.18, "sq": 0.12, "head": -0.22, "roll": -0.1}, "io"]],
	"hx_blink": [
		[0.45, {"vanish": 1.0, "sq": 0.3, "rise": 0.3}, "in"],
		[0.55, {"vanish": 1.0, "rise": 0.3}, "linear"],
		[1.0, {}, "out"]],

	# --- Warden (step 67): the shield arm swings the shield out and the free hand throws a slow
	# bolt; Mender: both arms rise, the staff lifts, and the pulse goes out at the top.
	"wd_bolt": [
		[0.3, {"off": -1.5, "lean": -0.12, "head": -0.12, "rise": 0.08}, "io"],
		[0.5, {"off": -1.0, "lunge": 0.12, "lean": 0.14}, "out"],
		[1.0, {}, "io"]],
	"mn_pulse": [      # the staff stays upright, its light over its head; the free hand goes up
		[0.45, {"arm": -0.3, "off": -2.6, "rise": 0.3, "sq": 0.14, "head": -0.3}, "io"],
		[0.55, {"arm": -0.35, "off": -2.7, "rise": 0.34, "sq": 0.16, "head": -0.34}, "out"],
		[1.0, {}, "io"]],

	# --- Overseer (step 225, plan row R3-06): a hovering command drone. The baton (right arm) draws back
	# and lashes; the order holds the baton high and the dish arm out; the cast (Lockdown, Focus) raises both
	# arms, held, and snaps them forward at the contact frame. The Guard and Repair Drones use the Warden's
	# and Mender's gestures.
	"ov_ready": [
		[0.35, {"twist": -0.4, "arm": -0.8, "arm_yaw": -0.9, "lean": -0.1, "sq": -0.1, "head": -0.1}, "io"],
		[1.0, {"twist": -0.45, "arm": -0.85, "arm_yaw": -1.0, "lean": -0.12, "sq": -0.12, "head": -0.12}, "io"]],
	"ov_lash": [
		[0.3, {"twist": 0.7, "arm": -0.7, "arm_yaw": 1.0, "lean": 0.16, "lunge": 0.16, "sq": 0.1}, "out"],
		[0.6, {"twist": 0.85, "arm": -0.6, "arm_yaw": 1.3, "lean": 0.12, "lunge": 0.12}, "out"],
		[1.0, {"twist": 0.4, "arm": -0.7, "arm_yaw": 0.9, "lean": 0.05}, "io"]],
	"ov_order": [
		[0.35, {"arm": 0.55, "rise": 0.12, "head": -0.3, "lean": -0.14, "sq": 0.12, "off": -0.9, "twist": 0.1}, "io"],
		[1.0, {"arm": 0.6, "rise": 0.14, "head": -0.34, "lean": -0.16, "sq": 0.14, "off": -1.0, "twist": 0.12}, "io"]],
	"ov_cast": [
		[0.4, {"arm": 0.7, "off": 0.7, "rise": 0.12, "head": -0.3, "lean": -0.2, "sq": 0.12}, "io"],
		[0.55, {"arm": -1.6, "off": -1.6, "twist": 0.0, "lean": 0.24, "lunge": 0.18, "sq": -0.05, "head": 0.1}, "out"],
		[0.8, {"arm": -1.3, "off": -1.3, "lean": 0.16, "lunge": 0.1}, "out"],
		[1.0, {}, "io"]],
	"gd_bolt": [
		[0.3, {"off": -1.5, "lean": -0.12, "head": -0.12, "rise": 0.08}, "io"],
		[0.5, {"off": -1.0, "lunge": 0.12, "lean": 0.14}, "out"],
		[1.0, {}, "io"]],
	"rd_pulse": [
		[0.45, {"arm": -2.6, "off": -2.6, "rise": 0.3, "sq": 0.14, "head": -0.3}, "io"],
		[0.55, {"arm": -2.7, "off": -2.7, "rise": 0.34, "sq": 0.16, "head": -0.34}, "out"],
		[1.0, {}, "io"]],

	# --- Sluiceguard: shield lowered for the charge (held tell), barrelling along it; braced with
	# both arms out as the jets fire.
	"sg_shield": [
		[0.35, {"arm": -1.4, "off": -1.2, "lean": 0.35, "sq": -0.12, "stance": 0.35, "lunge": -0.1, "head": 0.1}, "io"],
		[1.0, {"arm": -1.45, "off": -1.25, "lean": 0.38, "sq": -0.14, "stance": 0.37, "lunge": -0.12, "head": 0.12}, "io"]],
	"sg_charge": [
		[0.1, {"arm": -1.4, "off": -1.2, "lean": 0.45, "lunge": 0.2, "stance": 0.3}, "out"],
		[0.9, {"arm": -1.4, "off": -1.2, "lean": 0.45, "lunge": 0.2, "stance": 0.3}, "linear"],
		[1.0, {}, "io"]],
	"sg_brace": [
		[0.35, {"arm": -1.5, "off": -1.5, "arm_yaw": -1.3, "sq": -0.15, "stance": 0.45, "lean": 0.1, "head": -0.1}, "io"],
		[1.0, {"arm": -1.55, "off": -1.55, "arm_yaw": -1.35, "sq": -0.17, "stance": 0.47, "lean": 0.12, "head": -0.12}, "io"]],

	# --- Sluiceguard's melee (step 74): the tell is INSIDE the action, so the contact frame is the
	# end of the wind-up (CONTACT 1.0) and the parry window lines up with the visible blow: the
	# mace is hauled up (the readable cock, no long hold), settles deeper for a beat, then drops
	# fast. `sg_follow` carries on from the contact pose.
	"sg_swing": [
		[0.32, {"arm": -2.5, "arm_yaw": -0.6, "off": -2.0, "lean": -0.22, "sq": -0.14, "lunge": -0.12, "twist": -0.3, "head": 0.1, "stance": 0.25}, "out"],
		[0.66, {"arm": -2.7, "arm_yaw": -0.7, "off": -2.1, "lean": -0.28, "sq": -0.18, "lunge": -0.14, "twist": -0.36, "head": 0.12, "stance": 0.28}, "io"],
		[0.9, {"arm": -1.5, "arm_yaw": 0.5, "off": -1.2, "lean": 0.45, "sq": 0.14, "lunge": 0.4, "twist": 0.3, "head": 0.1, "stance": 0.35}, "in"],
		[1.0, {"arm": -1.4, "arm_yaw": 0.55, "off": -1.1, "lean": 0.4, "lunge": 0.4, "stance": 0.35}, "out"]],
	"sg_follow": [
		[0.0, {"arm": -1.5, "arm_yaw": 0.5, "off": -1.2, "lean": 0.45, "sq": 0.14, "lunge": 0.4, "twist": 0.3, "head": 0.1, "stance": 0.35}, "io"],
		[0.5, {"arm": -1.1, "arm_yaw": 0.7, "off": -0.9, "lean": 0.35, "lunge": 0.4, "twist": 0.3, "stance": 0.35}, "out"],
		[1.0, {}, "io"]],

	# --- Warcaller: staff drawn back across the body (the string's one tell), a sweep, a sweep
	# back and a driving thrust; the staff thrust high to give an order (held); a wind-up throw
	# with the off hand; the drum-gourd horn raised to the lips, head thrown back (held).
	"wc_ready": [
		[0.35, {"twist": -0.55, "arm": -0.9, "arm_yaw": -1.1, "lean": -0.12, "sq": -0.14, "stance": 0.3, "head": -0.1}, "io"],
		[1.0, {"twist": -0.6, "arm": -0.95, "arm_yaw": -1.2, "lean": -0.14, "sq": -0.16, "stance": 0.32, "head": -0.12}, "io"]],
	"wc_sweep": [
		[0.3, {"twist": 0.75, "arm": -0.7, "arm_yaw": 1.1, "lean": 0.18, "lunge": 0.18, "sq": 0.12, "stance": 0.35, "staff": -2.0}, "out"],
		[0.6, {"twist": 0.9, "arm": -0.6, "arm_yaw": 1.4, "lean": 0.14, "lunge": 0.15, "stance": 0.3, "staff": -1.9}, "out"],
		[1.0, {"twist": 0.45, "arm": -0.7, "arm_yaw": 1.0, "lean": 0.06, "stance": 0.25, "staff": -0.8}, "io"]],
	"wc_sweep2": [
		[0.3, {"twist": -0.75, "arm": -0.7, "arm_yaw": -1.1, "lean": 0.18, "lunge": 0.2, "sq": 0.12, "stance": 0.35, "staff": -2.0}, "out"],
		[0.6, {"twist": -0.9, "arm": -0.6, "arm_yaw": -1.3, "lean": 0.14, "lunge": 0.16, "stance": 0.3, "staff": -1.9}, "out"],
		[1.0, {"twist": -0.2, "arm": -0.7, "lean": -0.08, "lunge": -0.06, "sq": -0.12, "stance": 0.3}, "io"]],
	"wc_thrust": [
		[0.2, {"lean": -0.18, "lunge": -0.12, "arm": -0.6, "sq": -0.15, "twist": 0.2, "staff": -2.0}, "in"],
		[0.35, {"lean": 0.28, "lunge": 0.32, "arm": -1.45, "sq": 0.18, "twist": -0.1, "stance": 0.4, "staff": -2.9}, "out"],
		[0.6, {"lean": 0.24, "lunge": 0.3, "arm": -1.4, "sq": 0.08, "stance": 0.4, "staff": -2.85}, "out"],
		[1.0, {}, "io"]],
	# The staff runs along the arm (no wrist), so raising the arm overhead would turn it upside
	# down: for an order the arm swings back and the banner tips forward over its head, at you,
	# while the off hand strikes the drum-gourd.
	"wc_order": [
		[0.35, {"arm": 0.55, "rise": 0.1, "head": -0.32, "lean": -0.16, "sq": 0.14, "off": 0.35, "stance": 0.25, "twist": 0.12}, "io"],
		[1.0, {"arm": 0.6, "rise": 0.12, "head": -0.36, "lean": -0.18, "sq": 0.16, "off": 0.4, "stance": 0.27, "twist": 0.14}, "io"]],
	"wc_throw": [
		[0.4, {"off": 0.9, "off_yaw": 0.6, "twist": 0.5, "lean": -0.22, "sq": -0.12, "stance": 0.3}, "in"],
		[0.55, {"off": -2.2, "off_yaw": -0.3, "twist": -0.45, "lean": 0.24, "lunge": 0.18, "sq": 0.12, "stance": 0.35}, "out"],
		[0.75, {"off": -1.6, "twist": -0.5, "lean": 0.2, "lunge": 0.15, "stance": 0.3}, "out"],
		[1.0, {}, "io"]],
	"wc_horn": [
		[0.35, {"off": -1.75, "off_yaw": -0.9, "head": -0.45, "lean": -0.3, "rise": 0.08, "sq": 0.14, "arm": 0.3}, "io"],
		[1.0, {"off": -1.8, "off_yaw": -0.95, "head": -0.5, "lean": -0.34, "rise": 0.1, "sq": 0.17, "arm": 0.35}, "io"]],

	# --- Bogmarshal (step 126, evolved Warcaller): the same tall biped, but mud-heavy: it sits
	# lower, leans harder into every blow and its staff drags. Burrow order: the staff raised and
	# held, shaking (the tell), then driven into the ground (the slam, contact on the strike).
	"bm_ready": [
		[0.35, {"twist": -0.55, "arm": -0.9, "arm_yaw": -1.1, "lean": -0.144, "sq": -0.11, "stance": 0.35, "head": -0.1}, "io"],
		[1.0, {"twist": -0.6, "arm": -0.95, "arm_yaw": -1.2, "lean": -0.168, "sq": -0.13, "stance": 0.37, "head": -0.12}, "io"]],
	"bm_sweep": [
		[0.3, {"twist": 0.75, "arm": -0.7, "arm_yaw": 1.1, "lean": 0.216, "lunge": 0.18, "sq": 0.15, "stance": 0.4, "staff": -2.0}, "out"],
		[0.6, {"twist": 0.9, "arm": -0.6, "arm_yaw": 1.4, "lean": 0.168, "lunge": 0.15, "stance": 0.35, "staff": -1.9}, "out"],
		[1.0, {"twist": 0.45, "arm": -0.7, "arm_yaw": 1.0, "lean": 0.072, "stance": 0.3, "staff": -0.8}, "io"]],
	"bm_sweep2": [
		[0.3, {"twist": -0.75, "arm": -0.7, "arm_yaw": -1.1, "lean": 0.216, "lunge": 0.2, "sq": 0.15, "stance": 0.4, "staff": -2.0}, "out"],
		[0.6, {"twist": -0.9, "arm": -0.6, "arm_yaw": -1.3, "lean": 0.168, "lunge": 0.16, "stance": 0.35, "staff": -1.9}, "out"],
		[1.0, {"twist": -0.2, "arm": -0.7, "lean": -0.096, "lunge": -0.06, "sq": -0.09, "stance": 0.35}, "io"]],
	"bm_thrust": [
		[0.2, {"lean": -0.216, "lunge": -0.12, "arm": -0.6, "sq": -0.12, "twist": 0.2, "staff": -2.0}, "in"],
		[0.35, {"lean": 0.336, "lunge": 0.32, "arm": -1.45, "sq": 0.21, "twist": -0.1, "stance": 0.45, "staff": -2.9}, "out"],
		[0.6, {"lean": 0.288, "lunge": 0.3, "arm": -1.4, "sq": 0.11, "stance": 0.45, "staff": -2.85}, "out"],
		[1.0, {}, "io"]],
	"bm_order": [
		[0.35, {"arm": 0.55, "rise": 0.1, "head": -0.32, "lean": -0.192, "sq": 0.17, "off": 0.35, "stance": 0.3, "twist": 0.12}, "io"],
		[1.0, {"arm": 0.6, "rise": 0.12, "head": -0.36, "lean": -0.216, "sq": 0.19, "off": 0.4, "stance": 0.32, "twist": 0.14}, "io"]],
	"bm_throw": [
		[0.4, {"off": 0.9, "off_yaw": 0.6, "twist": 0.5, "lean": -0.264, "sq": -0.09, "stance": 0.35}, "in"],
		[0.55, {"off": -2.2, "off_yaw": -0.3, "twist": -0.45, "lean": 0.288, "lunge": 0.18, "sq": 0.15, "stance": 0.4}, "out"],
		[0.75, {"off": -1.6, "twist": -0.5, "lean": 0.24, "lunge": 0.15, "stance": 0.35}, "out"],
		[1.0, {}, "io"]],
	"bm_horn": [
		[0.35, {"off": -1.75, "off_yaw": -0.9, "head": -0.45, "lean": -0.36, "rise": 0.08, "sq": 0.17, "arm": 0.3}, "io"],
		[1.0, {"off": -1.8, "off_yaw": -0.95, "head": -0.5, "lean": -0.408, "rise": 0.1, "sq": 0.2, "arm": 0.35}, "io"]],

	"bm_burrow": [
		[0.35, {"arm": 0.7, "rise": 0.14, "head": -0.3, "lean": -0.22, "sq": 0.1, "off": 0.45, "stance": 0.32, "twist": 0.1}, "io"],
		[0.55, {"arm": 0.75, "rise": 0.16, "head": -0.34, "lean": -0.26, "sq": 0.12, "off": 0.5, "stance": 0.34, "twist": -0.1}, "io"],
		[0.75, {"arm": 0.72, "rise": 0.16, "head": -0.34, "lean": -0.26, "sq": 0.12, "off": 0.5, "stance": 0.34, "twist": 0.1}, "io"],
		[1.0, {"arm": 0.78, "rise": 0.18, "head": -0.36, "lean": -0.28, "sq": 0.14, "off": 0.52, "stance": 0.36, "twist": -0.08}, "io"]],
	"bm_slam": [
		[0.3, {"arm": -1.5, "rise": -0.06, "head": 0.3, "lean": 0.4, "lunge": 0.25, "sq": 0.25, "off": -0.6, "stance": 0.4}, "out"],
		[0.6, {"arm": -1.45, "head": 0.2, "lean": 0.34, "lunge": 0.2, "sq": 0.2, "stance": 0.38}, "io"],
		[1.0, {}, "io"]],

	# --- Siltmaw (step 38): a worm out of its hole. It rears back with its maw open (the held
	# tell), lunges down in a bite, then a deeper, twisting snap further out; its long recovery
	# is the punish (the body barely leans: its soil collar stays on the ground; the head does the
	# work). It bursts up out of the ground (its emerge) and gulps and sinks back down.
	"sm_gape": [
		[0.35, {"lean": -0.144, "head": -0.45, "sq": 0.12, "rise": 0.05, "arm": -0.7, "off": -0.7}, "io"],
		[1.0, {"lean": -0.162, "head": -0.5, "sq": 0.14, "rise": 0.06, "arm": -0.8, "off": -0.8}, "io"]],
	"sm_bite": [
		[0.25, {"lean": 0.248, "lunge": 0.21, "head": 0.525, "sq": 0.12, "arm": 0.3, "off": 0.3}, "out"],
		[0.55, {"lean": 0.203, "lunge": 0.18, "head": 0.375, "sq": 0.04, "arm": 0.2, "off": 0.2}, "out"],
		[1.0, {"lean": -0.068, "head": -0.2, "sq": 0.06, "arm": -0.4, "off": -0.4}, "io"]],
	"sm_snap": [
		[0.2, {"lean": -0.113, "head": -0.4, "sq": 0.16, "twist": -0.25, "arm": -0.9, "off": -0.9}, "in"],
		[0.45, {"lean": 0.36, "lunge": 0.3, "head": 0.75, "sq": -0.08, "twist": 0.3, "roll": 0.12, "arm": 0.5, "off": 0.5}, "out"],
		[0.7, {"lean": 0.315, "lunge": 0.275, "head": 0.675, "sq": -0.12, "twist": 0.25, "roll": 0.1}, "out"],
		[1.0, {}, "io"]],
	"sm_burst": [
		[0.25, {"sq": 0.3, "rise": 0.15, "lean": -0.135, "head": -0.55, "arm": -1.6, "off": -1.6}, "out"],
		[0.6, {"sq": -0.12, "lean": 0.068, "head": 0.225, "arm": -0.5, "off": -0.5}, "io"],
		[0.82, {"sq": 0.04, "roll": 0.1, "head": -0.05}, "io"],
		[1.0, {}, "io"]],
	"sm_sink": [
		[0.3, {"sq": 0.12, "rise": 0.05, "lean": -0.068, "head": -0.3, "arm": -0.5, "off": -0.5}, "io"],
		[1.0, {"sq": -0.3, "lean": 0.158, "head": 0.675, "arm": 0.7, "off": 0.7}, "in"]],

	# --- Reedlash (step 38): a rooted reed clump. Its lash draws both whips back and twists
	# away (the tell, inside the action so the sweep lands at the cone's end), then sweeps them
	# across the front; its seed head rears back and flings a fan of thorns; it sprouts up out of
	# the reeds (its emerge).
	"rl_lash": [
		[0.25, {"twist": -0.5, "arm": 0.8, "off": 0.8, "lean": -0.099, "head": -0.2, "sq": 0.1}, "io"],
		[0.62, {"twist": -0.58, "arm": 0.95, "off": 0.95, "lean": -0.117, "head": -0.25, "sq": 0.12}, "io"],
		[0.7, {"twist": 0.5, "arm": -1.8, "off": -1.8, "arm_yaw": 0.8, "off_yaw": 0.8, "lean": 0.158, "sq": -0.1, "head": 0.3}, "out"],
		[0.85, {"twist": 0.6, "arm": -1.5, "off": -1.5, "arm_yaw": 1.0, "off_yaw": 1.0, "lean": 0.126, "head": 0.225}, "out"],
		[1.0, {}, "io"]],
	"rl_throw": [
		[0.45, {"head": -0.55, "lean": -0.113, "sq": 0.12, "arm": 0.4, "off": 0.4}, "io"],
		[0.55, {"head": 0.675, "lean": 0.113, "sq": -0.1, "lunge": 0.04, "arm": -0.6, "off": -0.6}, "out"],
		[1.0, {}, "io"]],
	"rl_sprout": [
		[0.3, {"sq": -0.3, "rise": -0.1, "head": 0.45, "arm": 0.6, "off": 0.6}, "in"],
		[0.65, {"sq": 0.22, "rise": 0.05, "head": -0.25, "arm": -1.3, "off": -1.3}, "out"],
		[0.85, {"sq": -0.05, "roll": 0.08}, "io"],
		[1.0, {}, "io"]],

	# --- Brinecrab Sentinel (step 39): a crab holding its huge claw up in front like a shield
	# ("arm"); the small claw ("off") does the snipping. It draws the small claw back (held), then
	# snips past the big one; a blow on the claw jolts it back. The slam heaves the big claw up and
	# back (the long tell, inside the action, its front wide open), brings it down on the circle,
	# and leaves it stuck: it tugs at it twice, then wrenches it free (the punish window).
	"bc_ready": [
		[0.35, {"off": -1.3, "off_yaw": -0.5, "twist": 0.18, "lean": -0.08, "sq": 0.06, "stance": 0.15}, "io"],
		[1.0, {"off": -1.45, "off_yaw": -0.55, "twist": 0.22, "lean": -0.1, "sq": 0.08, "stance": 0.17}, "io"]],
	"bc_snip": [
		[0.3, {"off": 0.25, "off_yaw": 0.45, "twist": -0.25, "lean": 0.16, "lunge": 0.22, "sq": -0.06, "stance": 0.2}, "out"],
		[0.55, {"off": 0.15, "off_yaw": 0.35, "twist": -0.2, "lean": 0.12, "lunge": 0.18, "stance": 0.2}, "out"],
		[1.0, {}, "io"]],
	"bc_block": [
		[0.25, {"arm": -0.35, "lean": -0.12, "lunge": -0.08, "sq": -0.05}, "out"],
		[1.0, {}, "io"]],
	"bc_slam": [
		[0.3, {"arm": -0.8, "arm_yaw": -0.2, "lean": -0.22, "rise": 0.1, "sq": 0.12, "twist": -0.15, "head": -0.15, "stance": 0.25}, "io"],
		[0.62, {"arm": -0.95, "arm_yaw": -0.25, "lean": -0.28, "rise": 0.12, "sq": 0.14, "twist": -0.18, "head": -0.18, "stance": 0.28}, "io"],
		[0.7, {"arm": 0.85, "arm_yaw": 0.05, "lean": 0.3, "rise": -0.08, "sq": -0.18, "lunge": 0.3, "twist": 0.08, "head": 0.15, "stance": 0.35}, "out"],
		[1.0, {"arm": 0.7, "lean": 0.26, "rise": -0.06, "sq": -0.12, "lunge": 0.28, "head": 0.12, "stance": 0.35}, "out"]],
	"bc_stuck": [
		[0.0, {"arm": 0.7, "lean": 0.26, "rise": -0.06, "sq": -0.12, "lunge": 0.28, "head": 0.12, "stance": 0.35}, "io"],
		[0.25, {"arm": 0.6, "lean": 0.18, "rise": -0.04, "sq": -0.06, "lunge": 0.22, "roll": 0.08, "stance": 0.35}, "io"],
		[0.45, {"arm": 0.72, "lean": 0.27, "rise": -0.06, "sq": -0.13, "lunge": 0.28, "roll": -0.04, "stance": 0.35}, "io"],
		[0.65, {"arm": 0.58, "lean": 0.15, "rise": -0.03, "sq": -0.05, "lunge": 0.2, "roll": -0.1, "stance": 0.35}, "io"],
		[0.82, {"arm": -0.5, "lean": -0.15, "rise": 0.04, "sq": 0.1, "lunge": -0.05, "stance": 0.25}, "out"],
		[1.0, {}, "io"]],

	# --- Brinecrab scuttle (step 74): it hunkers low with both claws drawn in (the held tell), runs
	# sideways with its body tilted into the run, whips the big claw round in a wide sweep (the
	# contact at 0.55 of its 0.5 s tell-plus-swing; the front is open all through it) and is left
	# with the claw trailing out wide while it drags it back (the punish).
	"bc_crouch": [
		[0.4, {"sq": 0.2, "rise": -0.08, "arm": -0.6, "arm_yaw": -0.3, "off": -1.0, "lean": -0.1, "stance": 0.3}, "io"],
		[1.0, {"sq": 0.26, "rise": -0.1, "arm": -0.7, "arm_yaw": -0.35, "off": -1.1, "lean": -0.12, "stance": 0.34}, "io"]],
	"bc_scuttle": [
		[0.3, {"roll": 0.2, "sq": 0.1, "stance": 0.35, "arm": -0.4, "off": -0.6}, "out"],
		[1.0, {"roll": 0.2, "sq": 0.1, "stance": 0.35, "arm": -0.4, "off": -0.6}, "io"]],
	"bc_sweep": [
		[0.3, {"arm": -0.9, "arm_yaw": -0.9, "twist": -0.45, "lean": -0.15, "sq": 0.12, "stance": 0.3}, "io"],
		[0.55, {"arm": 0.2, "arm_yaw": 1.0, "twist": 0.5, "lean": 0.22, "lunge": 0.2, "sq": -0.1, "stance": 0.35}, "out"],
		[1.0, {"arm": 0.15, "arm_yaw": 0.9, "twist": 0.45, "lean": 0.18, "lunge": 0.18, "stance": 0.35}, "out"]],
	"bc_swept": [
		[0.0, {"arm": 0.15, "arm_yaw": 0.9, "twist": 0.45, "lean": 0.18, "lunge": 0.18, "stance": 0.35}, "io"],
		[0.5, {"arm": 0.1, "arm_yaw": 0.8, "twist": 0.4, "lean": 0.15, "lunge": 0.15, "roll": 0.06, "stance": 0.33}, "io"],
		[0.85, {"arm": -0.3, "arm_yaw": 0.2, "twist": 0.1, "lean": -0.05, "stance": 0.25}, "out"],
		[1.0, {}, "io"]],

	# --- Sentry (step 221, plan row R3-05): a rooted turret. It deploys up out of the floor, holds its
	# aim (the sight line tracks you), locks (the turret settles, the cannon steady) and fires: a
	# hard recoil at the contact frame, then a long cool-down (the punish).
	"sn_deploy": [
		[0.4, {"sq": -0.35, "rise": -0.3, "head": 0.3}, "in"],
		[0.75, {"sq": 0.15, "rise": 0.05, "head": -0.2}, "out"],
		[1.0, {}, "io"]],
	"sn_aim": [
		[0.4, {"head": -0.15, "arm": -0.25, "off": -0.5, "lean": 0.04}, "io"],
		[1.0, {"head": -0.2, "arm": -0.3, "off": -0.6, "lean": 0.05}, "io"]],
	"sn_lock": [
		[0.3, {"head": -0.25, "arm": -0.35, "sq": 0.04, "off": -0.7}, "io"],
		[0.85, {"head": -0.28, "arm": -0.38, "sq": 0.06, "off": -0.75}, "io"],
		[0.9, {"arm": 0.7, "lean": -0.16, "head": 0.2, "sq": -0.08, "lunge": -0.1}, "out"],
		[1.0, {"arm": 0.5, "lean": -0.1, "head": 0.15}, "out"]],
	"sn_recoil": [
		[0.0, {"arm": 0.5, "lean": -0.1, "head": 0.15}, "io"],
		[0.5, {"arm": 0.35, "head": 0.1, "off": 0.3}, "io"],
		[1.0, {}, "io"]],

	# --- Bulwark (step 221): a loader mech. Its shield arm ("arm") stays up in front; the bash
	# thrusts it. The pound rears both arms back (the long tell, inside the action, its front open),
	# slams, and leaves it venting, hunched (the punish). The charge braces low (held) and runs with
	# the shield forward; stuck against a wall it heaves at itself twice, then pulls free.
	"bw_ready": [
		[0.35, {"off": -1.0, "twist": 0.2, "lean": -0.08, "sq": 0.05, "stance": 0.15}, "io"],
		[1.0, {"off": -1.15, "twist": 0.24, "lean": -0.1, "sq": 0.07, "stance": 0.17}, "io"]],
	"bw_bash": [
		[0.3, {"arm": -0.5, "lean": 0.2, "lunge": 0.3, "sq": -0.05, "stance": 0.2}, "out"],
		[0.55, {"arm": -0.35, "lean": 0.15, "lunge": 0.25, "stance": 0.2}, "out"],
		[1.0, {}, "io"]],
	"bw_block": [
		[0.25, {"arm": -0.2, "lean": -0.1, "lunge": -0.08, "sq": -0.04}, "out"],
		[1.0, {}, "io"]],
	"bw_pound": [
		[0.3, {"arm": -0.8, "off": -0.8, "lean": -0.22, "rise": 0.1, "sq": 0.1, "stance": 0.25}, "io"],
		[0.62, {"arm": -0.95, "off": -0.95, "lean": -0.28, "rise": 0.12, "sq": 0.12, "stance": 0.28}, "io"],
		[0.7, {"arm": 0.7, "off": 0.8, "lean": 0.3, "rise": -0.1, "sq": -0.18, "lunge": 0.25, "stance": 0.35}, "out"],
		[1.0, {"arm": 0.6, "off": 0.7, "lean": 0.26, "sq": -0.12, "stance": 0.35}, "out"]],
	"bw_pounded": [
		[0.0, {"arm": 0.6, "off": 0.7, "lean": 0.26, "sq": -0.12, "stance": 0.35}, "io"],
		[0.5, {"arm": 0.5, "off": 0.6, "lean": 0.2, "sq": -0.08, "roll": 0.04, "stance": 0.3}, "io"],
		[0.85, {"arm": -0.2, "lean": -0.05, "stance": 0.2}, "out"],
		[1.0, {}, "io"]],
	"bw_brace": [
		[0.4, {"sq": 0.2, "rise": -0.1, "arm": -0.5, "lean": 0.2, "stance": 0.3}, "io"],
		[1.0, {"sq": 0.26, "rise": -0.12, "arm": -0.55, "lean": 0.24, "stance": 0.34}, "io"]],
	"bw_charge": [
		[0.2, {"lean": 0.35, "lunge": 0.2, "stance": 0.35, "arm": -0.6, "sq": 0.1}, "out"],
		[1.0, {"lean": 0.35, "lunge": 0.2, "stance": 0.35, "arm": -0.6, "sq": 0.1}, "io"]],
	"bw_stuck": [
		[0.0, {"lean": 0.35, "lunge": 0.3, "stance": 0.35, "arm": -0.2, "sq": -0.15}, "io"],
		[0.25, {"lean": 0.25, "lunge": 0.22, "stance": 0.35, "roll": 0.08, "sq": -0.08}, "io"],
		[0.45, {"lean": 0.36, "lunge": 0.3, "stance": 0.35, "roll": -0.05, "sq": -0.16}, "io"],
		[0.65, {"lean": 0.2, "lunge": 0.2, "stance": 0.35, "roll": -0.1, "sq": -0.06}, "io"],
		[0.85, {"lean": -0.12, "lunge": -0.05, "stance": 0.25, "arm": -0.3}, "out"],
		[1.0, {}, "io"]],
	"bw_stumble": [
		[0.0, {"lean": 0.3, "lunge": 0.2, "stance": 0.3}, "io"],
		[0.6, {"lean": 0.15, "roll": 0.05, "stance": 0.2}, "io"],
		[1.0, {}, "io"]],
	# --- Custodian (step 249): the Bulwark's frame, twice the size, slower and more deliberate. The bash
	# cocks the shield arm far back (held) and drives it; the plant (held: Lockdown and the sweep's tell) rears
	# both arms up, chest lit; the vent hunches forward, back panel open, arms hanging (held: the punish);
	# toppled it lists to one side, a leg buckled.
	"cu_ready": [
		[0.4, {"arm": -1.3, "off": -0.9, "lean": -0.16, "sq": 0.08, "twist": 0.3, "stance": 0.2}, "io"],
		[1.0, {"arm": -1.45, "off": -1.0, "lean": -0.2, "sq": 0.1, "twist": 0.34, "stance": 0.22}, "io"]],
	"cu_bash": [
		[0.3, {"arm": 0.2, "lean": 0.3, "lunge": 0.4, "sq": -0.08, "twist": -0.2, "stance": 0.25}, "out"],
		[0.6, {"arm": 0.1, "lean": 0.22, "lunge": 0.3, "stance": 0.25}, "out"],
		[1.0, {}, "io"]],
	"cu_plant": [
		[0.4, {"arm": -2.2, "off": -2.2, "lean": -0.15, "rise": 0.08, "sq": 0.1, "stance": 0.3}, "io"],
		[1.0, {"arm": -2.4, "off": -2.4, "lean": -0.18, "rise": 0.1, "sq": 0.12, "stance": 0.32}, "io"]],
	"cu_vent": [
		[0.3, {"lean": 0.5, "sq": 0.15, "rise": -0.1, "head": 0.4, "arm": 0.6, "off": 0.6, "stance": 0.35}, "out"],
		[0.65, {"lean": 0.55, "sq": 0.18, "rise": -0.12, "head": 0.45, "arm": 0.5, "off": 0.5, "roll": 0.03, "stance": 0.35}, "io"],
		[1.0, {"lean": 0.5, "sq": 0.16, "rise": -0.1, "head": 0.4, "arm": 0.6, "off": 0.6, "stance": 0.35}, "io"]],
	"cu_topple": [
		[0.25, {"roll": 0.5, "rise": -0.25, "sq": 0.2, "lean": 0.2, "arm": -0.4, "off": 0.5}, "out"],
		[0.8, {"roll": 0.55, "rise": -0.28, "sq": 0.22, "lean": 0.2, "arm": -0.2, "off": 0.7}, "io"],
		[1.0, {}, "io"]],
	"bw_boot": [
		[0.3, {"sq": 0.25, "rise": -0.12, "head": 0.3, "arm": 0.5, "off": 0.5, "lean": 0.1}, "in"],
		[0.6, {"sq": -0.1, "rise": 0.04, "head": -0.2, "arm": -0.3, "off": -0.3}, "out"],
		[0.85, {"roll": 0.04}, "io"],
		[1.0, {}, "io"]],

	# --- Gullrake (step 39): a raptor-gull in a flock. Peeling off, it rears up with its rake
	# talons thrust forward (the tell), swoops low and flat down the line, then lands hunched on
	# the ground (the punish) before it beats back up to the flock.
	"gr_rear": [
		[0.4, {"lean": -0.4, "rise": 0.35, "head": -0.35, "sq": 0.14, "arm": -1.0, "off": -1.0, "wing": 0.7, "sweep": -0.1}, "io"],
		[1.0, {"lean": -0.45, "rise": 0.4, "head": -0.4, "sq": 0.16, "arm": -1.1, "off": -1.1, "wing": 0.8, "sweep": -0.15}, "io"]],
	"gr_rake": [
		[0.15, {"lean": 0.3, "rise": -0.65, "sq": 0.2, "head": 0.15, "lunge": 0.15, "arm": -1.2, "off": -1.2, "wing": 0.35, "sweep": -0.6}, "out"],
		[0.85, {"lean": 0.28, "rise": -0.7, "sq": 0.18, "head": 0.12, "lunge": 0.1, "arm": -1.3, "off": -1.3, "wing": 0.3, "sweep": -0.6}, "linear"],
		[1.0, {"lean": 0.1, "rise": -0.75, "sq": -0.1, "shut": 0.8, "tail": 0.9}, "io"]],
	"gr_land": [
		[0.0, {"lean": 0.1, "rise": -0.75, "sq": -0.1, "shut": 0.8, "tail": 0.9}, "io"],
		[0.6, {"lean": 0.1, "rise": -0.8, "sq": -0.15, "head": 0.25, "roll": 0.06, "shut": 1.0, "tail": 1.0}, "io"],
		[1.0, {}, "in"]],

	# --- Tidepot (step 40): a hermit in a barnacled urn on four crab legs, two pincers over the
	# urn's lip ("arm", "off") and a spout under its lidded head. The snap: pincers drawn up and
	# back (held), then clapped down and forward. The jet: it rears back on its legs with the spout
	# on you (held: the tell), recoils as the jet goes, then sags forward, spent (the punish).
	# Clam-up: it drops onto its urn, head and pincers pulled in, trembling while the ring fills;
	# then it bursts up and out. Unfolding (its emerge) starts from that pulled-in squat.
	"tp_ready": [
		[0.35, {"arm": -1.4, "off": -1.4, "arm_yaw": -0.3, "off_yaw": -0.3, "lean": -0.12, "head": -0.2, "sq": 0.06, "stance": 0.15}, "io"],
		[1.0, {"arm": -1.55, "off": -1.55, "arm_yaw": -0.35, "off_yaw": -0.35, "lean": -0.15, "head": -0.24, "sq": 0.08, "stance": 0.17}, "io"]],
	"tp_snap": [
		[0.3, {"arm": 0.35, "off": 0.35, "arm_yaw": 0.25, "off_yaw": 0.25, "lean": 0.28, "lunge": 0.28, "head": 0.25, "sq": -0.08, "stance": 0.22}, "out"],
		[0.55, {"arm": 0.25, "off": 0.25, "lean": 0.2, "lunge": 0.22, "head": 0.18, "stance": 0.2}, "out"],
		[1.0, {}, "io"]],
	"tp_aim": [
		[0.4, {"lean": -0.34, "rise": 0.1, "sq": 0.12, "head": -0.32, "arm": -0.6, "off": -0.6, "arm_yaw": 0.5, "off_yaw": 0.5, "stance": 0.3}, "io"],
		[1.0, {"lean": -0.4, "rise": 0.12, "sq": 0.15, "head": -0.38, "arm": -0.7, "off": -0.7, "arm_yaw": 0.55, "off_yaw": 0.55, "stance": 0.32}, "io"]],
	"tp_jet": [
		[0.0, {"lean": -0.4, "rise": 0.12, "sq": 0.15, "head": -0.38, "arm": -0.7, "off": -0.7, "arm_yaw": 0.55, "off_yaw": 0.55, "stance": 0.32}, "io"],
		[0.12, {"lean": -0.55, "lunge": -0.22, "rise": 0.1, "sq": -0.06, "head": -0.5, "arm": -0.9, "off": -0.9, "stance": 0.35}, "out"],
		[0.35, {"lean": 0.22, "lunge": 0.05, "rise": -0.08, "sq": -0.18, "head": 0.4, "arm": 0.5, "off": 0.5, "stance": 0.3}, "io"],
		[0.85, {"lean": 0.25, "rise": -0.1, "sq": -0.2, "head": 0.45, "arm": 0.55, "off": 0.55, "roll": 0.05, "stance": 0.3}, "io"],
		[1.0, {}, "io"]],
	"tp_clam": [
		[0.15, {"sq": -0.34, "rise": -0.2, "head": 0.9, "arm": 0.95, "off": 0.95, "arm_yaw": -0.4, "off_yaw": -0.4, "stance": 0.35}, "out"],
		[0.4, {"sq": -0.36, "rise": -0.21, "head": 0.92, "arm": 0.95, "off": 0.95, "arm_yaw": -0.4, "off_yaw": -0.4, "roll": 0.05, "stance": 0.35}, "io"],
		[0.6, {"sq": -0.35, "rise": -0.2, "head": 0.9, "arm": 0.95, "off": 0.95, "arm_yaw": -0.4, "off_yaw": -0.4, "roll": -0.05, "stance": 0.35}, "io"],
		[0.8, {"sq": -0.38, "rise": -0.22, "head": 0.92, "arm": 0.95, "off": 0.95, "arm_yaw": -0.4, "off_yaw": -0.4, "roll": 0.06, "stance": 0.35}, "io"],
		[1.0, {"sq": -0.4, "rise": -0.23, "head": 0.95, "arm": 1.0, "off": 1.0, "arm_yaw": -0.4, "off_yaw": -0.4, "stance": 0.36}, "io"]],
	"tp_burst": [
		[0.0, {"sq": -0.4, "rise": -0.23, "head": 0.95, "arm": 1.0, "off": 1.0, "arm_yaw": -0.4, "off_yaw": -0.4, "stance": 0.36}, "io"],
		[0.12, {"sq": 0.25, "rise": 0.15, "air": 0.12, "head": -0.4, "arm": -1.6, "off": -1.6, "arm_yaw": 0.7, "off_yaw": 0.7, "stance": 0.4}, "out"],
		[0.55, {"sq": -0.1, "rise": 0.0, "air": 0.0, "head": -0.1, "arm": -0.5, "off": -0.5, "stance": 0.25}, "in"],
		[1.0, {}, "io"]],
	"tp_unfold": [
		[0.0, {"sq": -0.4, "rise": -0.3, "head": 0.95, "arm": 1.0, "off": 1.0, "arm_yaw": -0.4, "off_yaw": -0.4}, "io"],
		[0.45, {"sq": 0.2, "rise": 0.1, "head": -0.35, "arm": -1.3, "off": -1.3, "arm_yaw": 0.5, "off_yaw": 0.5, "stance": 0.3}, "out"],
		[0.75, {"sq": -0.06, "head": 0.05, "arm": -0.3, "off": -0.3}, "io"],
		[1.0, {}, "io"]],

	# --- Hollowstump (step 125, evolved Tidepot): a grub in a rotten stump on root legs. Stiffer
	# than the hermit: the stump creaks over (lean and roll) where the urn bobbed. Its snap is a
	# low swipe; the spit tips the whole stump back (the tell), then throws the head forward; the
	# root burst sinks it, shuddering; the root lane digs its roots in (the tell), and it heaves
	# them up and back out.
	"hs_ready": [
		[0.35, {"arm": -1.2, "off": -1.2, "arm_yaw": 0.2, "off_yaw": 0.2, "lean": -0.18, "roll": 0.08, "head": -0.1, "stance": 0.2}, "io"],
		[1.0, {"arm": -1.35, "off": -1.35, "arm_yaw": 0.25, "off_yaw": 0.25, "lean": -0.22, "roll": 0.1, "head": -0.14, "stance": 0.22}, "io"]],
	"hs_snap": [
		[0.3, {"arm": 0.2, "off": 0.2, "arm_yaw": -0.45, "off_yaw": -0.45, "lean": 0.3, "lunge": 0.22, "roll": -0.1, "head": 0.2, "stance": 0.25}, "out"],
		[0.6, {"arm": 0.1, "off": 0.1, "lean": 0.18, "lunge": 0.16, "roll": -0.05, "head": 0.12, "stance": 0.2}, "out"],
		[1.0, {}, "io"]],
	"hs_aim": [
		[0.4, {"lean": -0.42, "rise": 0.06, "sq": 0.1, "head": -0.45, "arm": -0.4, "off": -0.4, "roll": 0.06, "stance": 0.32}, "io"],
		[1.0, {"lean": -0.48, "rise": 0.07, "sq": 0.13, "head": -0.52, "arm": -0.45, "off": -0.45, "roll": -0.04, "stance": 0.34}, "io"]],
	"hs_spit": [
		[0.0, {"lean": -0.48, "rise": 0.07, "sq": 0.13, "head": -0.52, "arm": -0.45, "off": -0.45, "stance": 0.34}, "io"],
		[0.12, {"lean": 0.35, "lunge": 0.18, "rise": -0.04, "sq": -0.12, "head": 0.6, "arm": 0.3, "off": 0.3, "stance": 0.36}, "out"],
		[0.4, {"lean": 0.28, "lunge": 0.1, "rise": -0.08, "sq": -0.16, "head": 0.5, "arm": 0.4, "off": 0.4, "stance": 0.3}, "io"],
		[0.85, {"lean": 0.3, "rise": -0.1, "sq": -0.18, "head": 0.55, "arm": 0.45, "off": 0.45, "roll": -0.06, "stance": 0.3}, "io"],
		[1.0, {}, "io"]],
	"hs_root": [
		[0.15, {"sq": -0.28, "rise": -0.24, "head": 0.6, "arm": 0.8, "off": 0.8, "stance": 0.45}, "out"],
		[0.35, {"sq": -0.3, "rise": -0.25, "head": 0.62, "arm": 0.8, "off": 0.8, "roll": 0.07, "stance": 0.45}, "io"],
		[0.55, {"sq": -0.3, "rise": -0.25, "head": 0.62, "arm": 0.8, "off": 0.8, "roll": -0.07, "stance": 0.45}, "io"],
		[0.75, {"sq": -0.32, "rise": -0.26, "head": 0.64, "arm": 0.82, "off": 0.82, "roll": 0.08, "stance": 0.46}, "io"],
		[1.0, {"sq": -0.34, "rise": -0.27, "head": 0.66, "arm": 0.85, "off": 0.85, "roll": 0.0, "stance": 0.48}, "io"]],
	"hs_burst": [
		[0.0, {"sq": -0.34, "rise": -0.27, "head": 0.66, "arm": 0.85, "off": 0.85, "stance": 0.48}, "io"],
		[0.12, {"sq": 0.2, "rise": 0.08, "head": -0.3, "arm": -1.2, "off": -1.2, "arm_yaw": -0.6, "off_yaw": -0.6, "stance": 0.5}, "out"],
		[0.55, {"sq": -0.06, "head": -0.05, "arm": -0.35, "off": -0.35, "stance": 0.3}, "in"],
		[1.0, {}, "io"]],
	"hs_unfold": [
		[0.0, {"sq": -0.34, "rise": -0.3, "head": 0.7, "arm": 0.85, "off": 0.85, "stance": 0.48}, "io"],
		[0.35, {"sq": -0.1, "rise": -0.1, "head": 0.3, "roll": 0.12, "stance": 0.4}, "io"],
		[0.6, {"sq": 0.15, "rise": 0.08, "head": -0.3, "arm": -1.0, "off": -1.0, "roll": -0.1, "stance": 0.3}, "out"],
		[1.0, {}, "io"]],
	"hs_dig": [
		[0.4, {"sq": -0.2, "rise": -0.14, "lean": 0.2, "head": 0.3, "arm": 0.5, "off": 0.5, "stance": 0.55}, "io"],
		[1.0, {"sq": -0.24, "rise": -0.17, "lean": 0.24, "head": 0.34, "arm": 0.55, "off": 0.55, "stance": 0.6}, "io"]],
	"hs_pull": [
		[0.0, {"sq": -0.24, "rise": -0.17, "lean": 0.24, "head": 0.34, "arm": 0.55, "off": 0.55, "stance": 0.6}, "io"],
		[0.15, {"sq": 0.18, "rise": 0.06, "lean": -0.3, "head": -0.3, "arm": -0.8, "off": -0.8, "stance": 0.3}, "out"],
		[0.6, {"sq": -0.05, "lean": -0.08, "head": -0.05, "stance": 0.15}, "in"],
		[1.0, {}, "io"]],

	# --- Spire Leviathan (GDD 18). The rig is a skull (Hips) and a jaw (Head): "head" opens the
	# jaw (it also steadies against lean, so each key adds 0.55 × lean back). The body's height
	# over the water is the brain's (SpireLeviathan._lift); these are the head's own motions.
	"lev_rise": [
		[0.0, {"rise": -0.6, "lean": -0.5, "head": -0.27, "sq": 0.1}, "io"],
		[0.45, {"rise": 0.25, "lean": -0.35, "head": 0.31, "sq": 0.06}, "out"],
		[1.0, {}, "io"]],
	"lev_snap": [
		[0.3, {"lean": -0.25, "lunge": -0.35, "head": 0.41, "sq": 0.05}, "io"],
		[0.42, {"lean": 0.3, "lunge": 0.95, "head": 0.165, "sq": -0.05}, "out"],
		[0.65, {"lean": 0.25, "lunge": 0.7, "head": 0.19}, "out"],
		[1.0, {}, "io"]],
	"lev_spit": [
		[0.35, {"lean": -0.45, "rise": 0.3, "head": 0.15}, "io"],
		[0.5, {"lean": 0.25, "lunge": 0.45, "head": 0.74, "sq": -0.06}, "out"],
		[0.75, {"lean": 0.1, "head": 0.3}, "io"],
		[1.0, {}, "io"]],
	# Held: head thrown up, jaw open, drinking the storm (chain lightning, the grid).
	"lev_call": [
		[0.35, {"lean": -0.6, "rise": 0.35, "head": 0.12, "roll": 0.06}, "io"],
		[1.0, {"lean": -0.65, "rise": 0.4, "head": 0.1, "roll": -0.06}, "io"]],
	# Held: the lunge's tell. Drawn up and back, jaw wide.
	"lev_rear": [
		[0.35, {"lean": -0.5, "lunge": -0.8, "rise": 0.5, "head": 0.43, "sq": 0.06}, "io"],
		[1.0, {"lean": -0.55, "lunge": -0.95, "rise": 0.55, "head": 0.42, "sq": 0.08}, "io"]],
	"lev_lunge": [
		[0.35, {"lean": 0.5, "lunge": 1.2, "head": 0.87, "sq": -0.1}, "in"],
		[0.6, {"lean": 0.25, "lunge": 0.3, "head": 0.14, "sq": -0.25, "rise": -0.3}, "in"],
		[1.0, {"lean": 0.1, "sq": -0.15, "rise": -0.25, "head": 0.05}, "out"]],
	# Stranded on the stones: it writhes and gasps, low and heavy (the opening).
	"lev_stranded": [
		[0.08, {"rise": -0.3, "sq": -0.12, "roll": 0.25, "twist": 0.3, "head": 0.3}, "io"],
		[0.28, {"rise": -0.32, "sq": -0.1, "roll": -0.2, "twist": -0.25, "head": 0.08}, "io"],
		[0.48, {"rise": -0.3, "sq": -0.12, "roll": 0.22, "twist": 0.22, "head": 0.35}, "io"],
		[0.68, {"rise": -0.32, "sq": -0.1, "roll": -0.18, "twist": -0.2, "head": 0.1}, "io"],
		[0.88, {"rise": -0.28, "sq": -0.1, "roll": 0.12, "twist": 0.1, "head": 0.25}, "io"],
		[1.0, {"rise": -0.2, "sq": -0.06}, "io"]],
	# Toppled: rolled onto its side, jaw slack.
	"lev_topple": [
		[0.1, {"roll": 1.0, "rise": -0.45, "sq": -0.15, "head": 0.56, "lean": 0.2}, "in"],
		[0.5, {"roll": 1.1, "rise": -0.45, "head": 0.36, "lean": 0.2}, "io"],
		[0.85, {"roll": 0.9, "rise": -0.4, "head": 0.45, "lean": 0.15}, "io"],
		[1.0, {}, "io"]],
	"lev_retreat": [
		[0.3, {"lean": -0.3, "twist": 0.3, "rise": 0.2, "head": -0.1}, "io"],
		[1.0, {"lean": -0.4, "rise": 0.3, "lunge": -0.4, "head": -0.15}, "io"]],
	"lev_dive": [
		[0.4, {"lean": 0.9, "rise": 0.1, "head": 0.5}, "in"],
		[1.0, {"lean": 1.2, "rise": -0.5, "head": 0.66}, "in"]],
	"lev_roar": [
		[0.15, {"lean": -0.7, "rise": 0.4, "head": 0.52, "sq": 0.1}, "out"],
		[0.8, {"lean": -0.75, "rise": 0.45, "head": 0.5, "roll": 0.08}, "io"],
		[1.0, {}, "io"]],
	# The tide sweep: a whole-head heave from one side to the other.
	"lev_sweep": [
		[0.35, {"twist": -0.9, "lean": -0.2, "sq": -0.1, "head": -0.3, "roll": -0.15}, "io"],
		[0.55, {"twist": 1.0, "lean": 0.25, "sq": 0.12, "head": 0.3, "roll": 0.2}, "out"],
		[0.8, {"twist": 1.1, "lean": 0.2, "head": 0.2, "roll": 0.15}, "out"],
		[1.0, {}, "io"]],

	# --- Dawn Lion (step 305, R4-09): a sunlit pouncer. Held tells: the ready (a raised paw, mane up)
	# and the crouch before its pounce (belly low, haunches coiled). The pounce arcs through the air
	# onto its circle and lands hard; the long recovery after it is the punish.
	"dl_ready": [
		[0.4, {"arm": -1.6, "off": -0.2, "lean": -0.2, "sq": 0.08, "rise": 0.06, "head": -0.2, "stance": 0.3}, "io"],
		[1.0, {"arm": -1.8, "off": -0.2, "lean": -0.25, "sq": 0.1, "rise": 0.08, "head": -0.25, "stance": 0.32}, "io"]],
	"dl_swipe": [
		[0.25, {"arm": -0.5, "off": 0.0, "lean": 0.45, "sq": -0.12, "lunge": 0.4, "head": 0.2, "twist": 0.3, "stance": 0.35}, "out"],
		[0.6, {"arm": -0.3, "lean": 0.35, "lunge": 0.35, "twist": 0.25}, "out"],
		[1.0, {}, "io"]],
	"dl_crouch": [
		[0.4, {"sq": -0.36, "lean": 0.25, "rise": -0.2, "head": 0.2, "stance": 0.5, "arm": -0.4, "off": -0.4}, "io"],
		[1.0, {"sq": -0.44, "lean": 0.3, "rise": -0.24, "head": 0.25, "stance": 0.55, "arm": -0.45, "off": -0.45}, "io"]],
	"dl_leap": [
		[0.15, {"sq": 0.22, "lean": -0.2, "air": 0.8, "head": -0.2, "arm": -1.6, "off": -1.6, "stance": 0.2}, "out"],
		[0.6, {"sq": 0.1, "lean": 0.1, "air": 1.1, "head": 0.1, "arm": -1.2, "off": -1.2}, "io"],
		[0.88, {"sq": -0.2, "lean": 0.5, "air": 0.0, "head": 0.3, "arm": -0.5, "off": -0.5, "stance": 0.4}, "in"],
		[1.0, {"sq": -0.4, "lean": 0.6, "rise": -0.2, "stance": 0.5}, "out"]],
	"dl_land": [
		[0.15, {"sq": -0.4, "lean": 0.6, "rise": -0.2, "head": 0.3, "stance": 0.5, "arm": 0.1, "off": 0.1}, "out"],
		[0.7, {"sq": -0.36, "lean": 0.55, "rise": -0.18, "head": 0.3, "stance": 0.45}, "io"],
		[1.0, {"sq": -0.08, "lean": 0.15}, "io"]],

	# --- Tidemoth (step 305): a hovering moth. The pulse (wings wide and still, body drawn up) is held
	# while the red ring fills; the pull draws the wings in slowly, the rest sinks it low.
	"td_spit": [
		[0.3, {"lean": -0.3, "head": -0.25, "rise": 0.1}, "io"],
		[0.45, {"lean": 0.3, "head": 0.3, "lunge": 0.15}, "out"],
		[1.0, {}, "io"]],
	"lu_fold": [   # the Lunarch's opening (R4-18): the wings fold and it sinks, held low
		[0.3, {"lean": 0.3, "rise": -0.3, "sq": -0.2, "head": 0.3, "wing": -0.6}, "io"],
		[1.0, {"lean": 0.34, "rise": -0.34, "sq": -0.24, "head": 0.34, "wing": -0.7}, "io"]],
	"td_pulse": [
		[0.4, {"lean": -0.2, "rise": 0.35, "head": -0.3, "sq": 0.12, "wing": 0.6}, "io"],
		[1.0, {"lean": -0.24, "rise": 0.4, "head": -0.34, "sq": 0.14, "wing": 0.7}, "io"]],
	"td_pull": [
		[0.3, {"lean": 0.1, "rise": 0.25, "head": 0.1, "sq": -0.1, "wing": 0.35, "sweep": 0.2}, "io"],
		[1.0, {"lean": 0.2, "rise": 0.1, "head": 0.2, "sq": -0.2, "wing": -0.45, "sweep": 0.35}, "io"]],
	"td_rest": [
		[0.3, {"rise": -0.3, "lean": 0.3, "sq": -0.15, "head": 0.3, "wing": -0.55}, "io"],
		[0.8, {"rise": -0.3, "lean": 0.3, "head": 0.3, "wing": -0.6}, "io"],
		[1.0, {}, "io"]],

	# --- Starstag (step 305): a tall stag. It lowers its antlers (the held link: head down, antlers
	# toward you) while the star nodes rise; the swing is a head-toss, the bolt a rearing flick.
	"ss_ready": [
		[0.4, {"lean": 0.2, "head": 0.4, "sq": -0.06, "stance": 0.3}, "io"],
		[1.0, {"lean": 0.24, "head": 0.45, "sq": -0.08, "stance": 0.32}, "io"]],
	"ss_swing": [      # antlers low for the tell; hooked up and across on the hit
		[0.12, {"lean": 0.3, "head": 0.65, "lunge": 0.15, "twist": -0.25, "stance": 0.3}, "in"],
		[0.3, {"lean": 0.05, "head": -0.45, "lunge": 0.35, "twist": 0.35, "roll": 0.12, "stance": 0.3}, "out"],
		[0.6, {"head": -0.5, "lunge": 0.15, "twist": 0.35, "roll": 0.1}, "out"],
		[1.0, {}, "io"]],
	"ss_bolt": [
		[0.3, {"lean": -0.3, "head": -0.4, "rise": 0.1}, "io"],
		[0.5, {"lean": 0.25, "head": 0.3, "lunge": 0.1}, "out"],
		[1.0, {}, "io"]],
	"ss_link": [
		[0.4, {"lean": 0.25, "head": 0.5, "sq": -0.1, "stance": 0.35}, "io"],
		[1.0, {"lean": 0.28, "head": 0.55, "sq": -0.12, "stance": 0.38}, "io"]],
	"ss_rest": [
		[0.3, {"lean": -0.1, "head": -0.3, "rise": 0.05}, "io"],
		[0.8, {"lean": -0.1, "head": -0.3}, "io"],
		[1.0, {}, "io"]],

	# --- Gloomtoad (step 127): a squat swamp brute. Held tells: the ready (fist raised), the
	# crouch before its leap, the aim (mouth open, tongue ready). The leap arcs onto its circle and
	# lands flat (the belly-flop); the flop is the long punish. The pulled tongue is a head snap.
	"gt_ready": [
		[0.4, {"arm": -2.4, "off": -1.2, "lean": -0.25, "sq": 0.1, "rise": 0.06, "head": -0.2, "stance": 0.25}, "io"],
		[1.0, {"arm": -2.6, "off": -1.3, "lean": -0.3, "sq": 0.12, "rise": 0.08, "head": -0.25, "stance": 0.28}, "io"]],
	"gt_swipe": [
		[0.25, {"arm": -0.6, "off": -0.6, "lean": 0.45, "sq": -0.12, "lunge": 0.4, "head": 0.2, "twist": 0.3, "stance": 0.35}, "out"],
		[0.6, {"arm": -0.4, "off": -0.5, "lean": 0.35, "lunge": 0.35, "twist": 0.25}, "out"],
		[1.0, {}, "io"]],
	"gt_crouch": [
		[0.4, {"sq": -0.34, "lean": 0.2, "rise": -0.14, "head": 0.25, "stance": 0.45, "arm": -0.5, "off": -0.5}, "io"],
		[1.0, {"sq": -0.42, "lean": 0.24, "rise": -0.18, "head": 0.3, "stance": 0.5, "arm": -0.55, "off": -0.55}, "io"]],
	"gt_leap": [
		[0.15, {"sq": 0.22, "lean": -0.25, "air": 0.8, "head": -0.25, "arm": -1.6, "off": -1.6, "stance": 0.2}, "out"],
		[0.6, {"sq": 0.12, "lean": 0.1, "air": 1.2, "head": 0.1, "arm": -1.0, "off": -1.0}, "io"],
		[0.88, {"sq": -0.2, "lean": 0.55, "air": 0.0, "head": 0.3, "arm": -0.4, "off": -0.4, "stance": 0.4}, "in"],
		[1.0, {"sq": -0.45, "lean": 0.7, "rise": -0.2, "stance": 0.5}, "out"]],
	"gt_flop": [
		[0.15, {"sq": -0.5, "lean": 0.75, "rise": -0.22, "head": 0.3, "stance": 0.55, "arm": 0.2, "off": 0.2}, "out"],
		[0.7, {"sq": -0.46, "lean": 0.7, "rise": -0.2, "head": 0.35, "stance": 0.5, "arm": 0.1, "off": 0.1}, "io"],
		[1.0, {"sq": -0.1, "lean": 0.2}, "io"]],
	"gt_aim": [
		[0.4, {"lean": -0.3, "rise": 0.1, "head": -0.55, "sq": 0.12, "arm": -0.3, "off": -0.3, "stance": 0.3}, "io"],
		[1.0, {"lean": -0.34, "rise": 0.12, "head": -0.6, "sq": 0.14, "arm": -0.32, "off": -0.32, "stance": 0.32}, "io"]],
	"gt_tongue": [
		[0.2, {"lean": 0.5, "lunge": 0.4, "head": 0.55, "sq": -0.12, "stance": 0.4, "arm": -0.4, "off": -0.4}, "out"],
		[0.8, {"lean": 0.55, "lunge": 0.45, "head": 0.6, "sq": -0.14, "stance": 0.42}, "io"],
		[1.0, {}, "io"]],
	"gt_slam": [
		[0.35, {"arm": -2.8, "off": -2.8, "lean": -0.3, "sq": 0.14, "rise": 0.1, "head": -0.3, "stance": 0.25}, "io"],
		[0.7, {"arm": 0.2, "off": 0.2, "lean": 0.6, "sq": -0.22, "rise": -0.06, "lunge": 0.4, "head": 0.3, "stance": 0.45}, "out"],
		[1.0, {"arm": 0.1, "off": 0.1, "lean": 0.45, "lunge": 0.3}, "io"]],

	# --- Gloam Matriarch (step 156; GDD 18): the Gloomtoad's frame, colossal (ModelLibrary scales the
	# model). Held tells: the swell (throat puffed, crouched to spring), the aim (mouth agape), the
	# rain (back arched, the sac pumping). The leap arcs (the brain lifts the body; these are the
	# limbs); the flop lands flat and stays sunk; the lodged tongue strains forward.
	"gm_ready": [
		[0.5, {"sq": 0.04, "rise": 0.02, "head": -0.08, "stance": 0.2}, "io"],
		[1.0, {"sq": 0.0, "rise": 0.0, "head": -0.04, "stance": 0.2}, "io"]],
	"gm_swell": [
		[0.35, {"sq": -0.3, "lean": 0.15, "rise": -0.12, "head": -0.35, "stance": 0.45, "arm": -0.4, "off": -0.4}, "io"],
		[1.0, {"sq": -0.4, "lean": 0.22, "rise": -0.16, "head": -0.45, "stance": 0.5, "arm": -0.5, "off": -0.5}, "io"]],
	"gm_leap": [
		[0.15, {"sq": 0.25, "lean": -0.3, "head": -0.3, "arm": -1.7, "off": -1.7, "stance": 0.2}, "out"],
		[0.6, {"sq": 0.1, "lean": 0.1, "head": 0.1, "arm": -1.0, "off": -1.0}, "io"],
		[1.0, {"sq": -0.2, "lean": 0.5, "head": 0.3, "arm": -0.3, "off": -0.3, "stance": 0.4}, "in"]],
	"gm_flop": [
		[0.15, {"sq": -0.6, "lean": 0.75, "rise": -0.32, "head": 0.35, "stance": 0.62, "arm": 0.35, "off": 0.35}, "out"],
		[0.6, {"sq": -0.48, "lean": 0.66, "rise": -0.28, "head": 0.3, "stance": 0.56, "arm": 0.2, "off": 0.2}, "io"],
		[1.0, {"sq": -0.45, "lean": 0.62, "rise": -0.27, "head": 0.32, "stance": 0.55, "arm": 0.15, "off": 0.15}, "io"]],
	"gm_sunk": [   # held: sunk to the hips, straining (the opening)
		[0.5, {"sq": -0.42, "lean": 0.6, "rise": -0.3, "head": 0.25, "stance": 0.55, "arm": -0.3, "off": 0.1, "twist": 0.1}, "io"],
		[1.0, {"sq": -0.45, "lean": 0.62, "rise": -0.3, "head": 0.3, "stance": 0.55, "arm": 0.1, "off": -0.3, "twist": -0.1}, "io"]],
	"gm_rise": [
		[0.5, {"sq": 0.12, "lean": -0.2, "rise": 0.04, "head": -0.2, "arm": -0.8, "off": -0.8, "stance": 0.3}, "io"],
		[1.0, {}, "io"]],
	"gm_aim": [
		[0.4, {"lean": -0.32, "rise": 0.1, "head": -0.6, "sq": 0.14, "arm": -0.3, "off": -0.3, "stance": 0.3}, "io"],
		[1.0, {"lean": -0.36, "rise": 0.12, "head": -0.65, "sq": 0.16, "arm": -0.32, "off": -0.32, "stance": 0.32}, "io"]],
	"gm_lash": [
		[0.25, {"lean": 0.55, "lunge": 0.45, "head": 0.6, "sq": -0.14, "stance": 0.42, "arm": -0.4, "off": -0.4}, "out"],
		[0.8, {"lean": 0.5, "lunge": 0.4, "head": 0.55, "sq": -0.12, "stance": 0.4}, "io"],
		[1.0, {}, "io"]],
	"gm_lodged": [
		[0.2, {"lean": 0.6, "lunge": 0.5, "head": 0.7, "sq": -0.16, "stance": 0.45, "arm": 0.1, "off": 0.1}, "out"],
		[0.6, {"lean": 0.45, "lunge": 0.3, "head": 0.5, "sq": -0.1, "stance": 0.5, "twist": 0.15}, "io"],
		[1.0, {"lean": 0.55, "lunge": 0.4, "head": 0.65, "sq": -0.14, "stance": 0.5, "twist": -0.15}, "io"]],
	"gm_rain": [
		[0.4, {"lean": -0.4, "rise": 0.12, "head": -0.5, "sq": 0.18, "stance": 0.35, "arm": -0.2, "off": -0.2}, "io"],
		[0.75, {"lean": -0.45, "rise": 0.14, "head": -0.55, "sq": 0.24, "stance": 0.35}, "out"],
		[1.0, {"lean": -0.1, "sq": 0.0}, "io"]],
	"gm_topple": [
		[0.15, {"sq": -0.3, "lean": -0.2, "roll": 1.1, "rise": -0.2, "head": 0.4, "arm": -1.2, "off": 0.6, "stance": 0.5}, "out"],
		[0.85, {"sq": -0.28, "lean": -0.15, "roll": 1.15, "rise": -0.22, "head": 0.45, "arm": -1.4, "off": 0.8, "stance": 0.5}, "io"],
		[1.0, {}, "io"]],
	# Rot Tide root slam (step 157): rears high (anticipation), slams both forefeet into the mud
	# (contact: the root line starts there), shudders (follow-through) and settles (recovery).
	"gm_stomp": [
		[0.4, {"lean": -0.5, "rise": 0.2, "head": -0.55, "sq": 0.22, "arm": -1.5, "off": -1.5, "stance": 0.35}, "io"],
		[0.55, {"lean": 0.55, "rise": -0.2, "head": 0.35, "sq": -0.35, "arm": 0.45, "off": 0.45, "stance": 0.55}, "in"],
		[0.8, {"lean": 0.45, "rise": -0.16, "head": 0.25, "sq": -0.28, "arm": 0.35, "off": 0.35, "stance": 0.5}, "io"],
		[1.0, {}, "io"]],
	# Step 391: the bite's jaws shut (contact, then she shakes what she caught), the dive (rears, then goes in head first) and
	# the eruption (arms flung wide out of the mud, then flat down on it).
	"gm_bite": [
		[0.2, {"lean": 0.6, "lunge": 0.7, "head": 0.6, "sq": -0.25, "stance": 0.5, "arm": 0.3, "off": 0.3}, "out"],
		[0.45, {"lean": 0.5, "lunge": 0.5, "head": 0.4, "sq": -0.18, "stance": 0.5, "twist": 0.22}, "io"],
		[0.7, {"lean": 0.45, "lunge": 0.4, "head": 0.4, "sq": -0.14, "stance": 0.45, "twist": -0.22}, "io"],
		[1.0, {}, "io"]],
	"gm_dive": [
		[0.3, {"lean": -0.28, "rise": 0.12, "head": -0.4, "sq": 0.2, "arm": -1.6, "off": -1.6, "stance": 0.3}, "io"],
		[0.65, {"lean": 0.85, "lunge": 0.4, "head": 0.6, "sq": -0.2, "arm": -0.6, "off": -0.6, "stance": 0.5}, "in"],
		[1.0, {"lean": 1.0, "lunge": 0.5, "head": 0.7, "sq": -0.1, "arm": 0.4, "off": 0.4, "stance": 0.3}, "io"]],
	"gm_erupt": [
		[0.3, {"lean": -0.3, "rise": 0.2, "head": -0.7, "sq": 0.4, "arm": -2.2, "off": -2.2, "stance": 0.15}, "out"],
		[0.6, {"lean": -0.1, "rise": 0.1, "head": -0.3, "sq": 0.2, "arm": -1.6, "off": -1.6, "stance": 0.3}, "io"],
		[1.0, {"sq": -0.5, "lean": 0.6, "rise": -0.28, "head": 0.3, "stance": 0.6, "arm": 0.3, "off": 0.3}, "in"]],
	"gm_roar": [
		[0.25, {"lean": -0.45, "rise": 0.16, "head": -0.75, "sq": 0.25, "arm": -0.6, "off": -0.6, "stance": 0.4}, "out"],
		[0.8, {"lean": -0.4, "rise": 0.14, "head": -0.7, "sq": 0.22, "arm": -0.5, "off": -0.5, "stance": 0.4}, "io"],
		[1.0, {}, "io"]],

	# --- Specimen Zero (step 247, R3-16): the harness boss. Flare (held: braces, chest out, the array raised), the sweep
	# (held: planted wide, turning its shoulders), the vent (held: slumped forward, arms hanging: the opening), the coil
	# (held: drawn back on the rear leg), the lunge (thrown forward) and its slam (contact at once), the pin (held: the
	# claw stuck in the floor, straining), the topple, the roar.
	"sz_ready": [
		[0.5, {"sq": 0.03, "rise": 0.02, "head": -0.06, "stance": 0.25}, "io"],
		[1.0, {"sq": 0.0, "rise": 0.0, "head": -0.03, "stance": 0.25}, "io"]],
	"sz_flare": [
		[0.4, {"lean": -0.3, "rise": 0.1, "head": -0.4, "sq": 0.18, "stance": 0.45, "arm": -0.5, "off": -0.5}, "io"],
		[1.0, {"lean": -0.36, "rise": 0.12, "head": -0.45, "sq": 0.22, "stance": 0.5, "arm": -0.6, "off": -0.6}, "io"]],
	"sz_sweep": [
		[0.5, {"lean": -0.1, "stance": 0.6, "sq": -0.1, "twist": 0.35, "arm": -0.3, "off": -0.3, "head": -0.2}, "io"],
		[1.0, {"lean": -0.1, "stance": 0.6, "sq": -0.1, "twist": -0.35, "arm": -0.3, "off": -0.3, "head": -0.2}, "io"]],
	"sz_vent": [
		[0.3, {"lean": 0.5, "rise": -0.18, "head": 0.4, "sq": -0.25, "stance": 0.5, "arm": 0.4, "off": 0.4}, "out"],
		[0.65, {"lean": 0.46, "rise": -0.16, "head": 0.35, "sq": -0.22, "stance": 0.5, "arm": 0.3, "off": 0.35, "twist": 0.08}, "io"],
		[1.0, {"lean": 0.5, "rise": -0.18, "head": 0.4, "sq": -0.25, "stance": 0.5, "arm": 0.4, "off": 0.3, "twist": -0.08}, "io"]],
	"sz_recover": [
		[0.6, {"lean": 0.1, "head": 0.05, "sq": 0.06, "stance": 0.3}, "io"],
		[1.0, {}, "io"]],
	"sz_coil": [
		[0.4, {"lean": -0.35, "rise": -0.08, "head": -0.3, "sq": -0.2, "stance": 0.55, "arm": -1.2, "off": 0.3}, "io"],
		[1.0, {"lean": -0.42, "rise": -0.1, "head": -0.35, "sq": -0.24, "stance": 0.6, "arm": -1.4, "off": 0.35}, "io"]],
	"sz_lunge": [
		[0.3, {"lean": 0.6, "lunge": 0.6, "head": 0.3, "sq": -0.1, "stance": 0.6, "arm": -1.6, "off": -0.4}, "out"],
		[1.0, {"lean": 0.7, "lunge": 0.7, "head": 0.4, "sq": -0.18, "stance": 0.65, "arm": -1.0, "off": -0.5}, "in"]],
	"sz_slam": [
		[0.15, {"lean": 0.75, "lunge": 0.5, "rise": -0.25, "head": 0.45, "sq": -0.4, "stance": 0.65, "arm": 0.6, "off": 0.2}, "in"],
		[0.5, {"lean": 0.6, "lunge": 0.35, "rise": -0.2, "head": 0.35, "sq": -0.3, "stance": 0.6, "arm": 0.45, "off": 0.15}, "io"],
		[1.0, {}, "io"]],
	"sz_pinned": [
		[0.2, {"lean": 0.75, "lunge": 0.5, "rise": -0.28, "head": 0.5, "sq": -0.35, "stance": 0.65, "arm": 0.7, "off": -0.2}, "out"],
		[0.6, {"lean": 0.7, "lunge": 0.45, "rise": -0.26, "head": 0.4, "sq": -0.3, "stance": 0.65, "arm": 0.65, "off": -0.4, "twist": 0.15}, "io"],
		[1.0, {"lean": 0.72, "lunge": 0.48, "rise": -0.27, "head": 0.45, "sq": -0.32, "stance": 0.65, "arm": 0.7, "off": -0.3, "twist": -0.15}, "io"]],
	"sz_topple": [
		[0.15, {"sq": -0.3, "lean": -0.25, "roll": 1.0, "rise": -0.25, "head": 0.4, "arm": -1.1, "off": 0.6, "stance": 0.5}, "out"],
		[0.85, {"sq": -0.28, "lean": -0.2, "roll": 1.05, "rise": -0.26, "head": 0.45, "arm": -1.3, "off": 0.8, "stance": 0.5}, "io"],
		[1.0, {}, "io"]],
	"sz_roar": [
		[0.25, {"lean": -0.45, "rise": 0.14, "head": -0.75, "sq": 0.25, "arm": -0.9, "off": -0.9, "stance": 0.45}, "out"],
		[0.8, {"lean": -0.4, "rise": 0.12, "head": -0.7, "sq": 0.22, "arm": -0.8, "off": -0.8, "stance": 0.45}, "io"],
		[1.0, {}, "io"]],

	# --- The Astrarch (step 331, R4-20): a stag (its forelegs are the "arm" channels). Starfall's tell (held: rears, antlers
	# lit), the stamp that brings the stars down (contact at once), the kneel after it (held: forelegs folded, head low: the
	# opening), Constellation Lines (held: antlers raised, head back), Comet Charge's coil (held: drawn back, haunches
	# down) and dash (thrown forward), the pin (held: antlers stuck in the wall, straining), the topple, the roar.
	"as_ready": [
		[0.5, {"sq": 0.03, "rise": 0.02, "head": -0.1, "stance": 0.25}, "io"],
		[1.0, {"sq": 0.0, "rise": 0.0, "head": -0.05, "stance": 0.25}, "io"]],
	"as_starfall": [
		[0.4, {"lean": -0.4, "rise": 0.1, "head": -0.5, "sq": 0.2, "stance": 0.4, "arm": -1.2, "off": -1.2}, "io"],
		[1.0, {"lean": -0.46, "rise": 0.12, "head": -0.55, "sq": 0.24, "stance": 0.45, "arm": -1.3, "off": -1.3}, "io"]],
	"as_stamp": [
		[0.15, {"lean": 0.55, "rise": -0.1, "head": 0.4, "sq": -0.25, "stance": 0.5, "arm": 0.7, "off": 0.7}, "in"],
		[0.5, {"lean": 0.4, "rise": -0.06, "head": 0.3, "sq": -0.15, "stance": 0.45, "arm": 0.5, "off": 0.5}, "io"],
		[1.0, {}, "io"]],
	"as_kneel": [
		[0.3, {"lean": 0.55, "rise": -0.35, "head": 0.5, "sq": -0.3, "stance": 0.5, "arm": 0.9, "off": 0.9}, "out"],
		[0.65, {"lean": 0.5, "rise": -0.33, "head": 0.45, "sq": -0.27, "stance": 0.5, "arm": 0.85, "off": 0.85, "twist": 0.06}, "io"],
		[1.0, {"lean": 0.55, "rise": -0.35, "head": 0.5, "sq": -0.3, "stance": 0.5, "arm": 0.9, "off": 0.9, "twist": -0.06}, "io"]],
	"as_lines": [
		[0.4, {"lean": -0.2, "rise": 0.12, "head": -0.6, "sq": 0.15, "stance": 0.4, "arm": -0.5, "off": -0.5}, "io"],
		[1.0, {"lean": -0.24, "rise": 0.14, "head": -0.65, "sq": 0.18, "stance": 0.45, "arm": -0.6, "off": -0.6}, "io"]],
	"as_recover": [
		[0.6, {"lean": 0.1, "head": 0.05, "sq": 0.06, "stance": 0.3}, "io"],
		[1.0, {}, "io"]],
	"as_coil": [
		[0.4, {"lean": -0.4, "rise": -0.1, "head": -0.3, "sq": -0.2, "stance": 0.6, "arm": -0.8, "off": -0.8}, "io"],
		[1.0, {"lean": -0.46, "rise": -0.12, "head": -0.35, "sq": -0.24, "stance": 0.65, "arm": -0.9, "off": -0.9}, "io"]],
	"as_dash": [
		[0.3, {"lean": 0.6, "lunge": 0.6, "head": 0.4, "sq": -0.15, "stance": 0.65, "arm": -1.0, "off": -1.0}, "out"],
		[1.0, {"lean": 0.7, "lunge": 0.7, "head": 0.5, "sq": -0.2, "stance": 0.7, "arm": -1.1, "off": -1.1}, "in"]],
	"as_pinned": [
		[0.2, {"lean": 0.75, "lunge": 0.5, "rise": -0.28, "head": 0.55, "sq": -0.35, "stance": 0.65, "arm": 0.7, "off": 0.7}, "out"],
		[0.6, {"lean": 0.7, "lunge": 0.45, "rise": -0.26, "head": 0.45, "sq": -0.3, "stance": 0.65, "arm": 0.65, "off": 0.65, "twist": 0.15}, "io"],
		[1.0, {"lean": 0.72, "lunge": 0.48, "rise": -0.27, "head": 0.5, "sq": -0.32, "stance": 0.65, "arm": 0.7, "off": 0.7, "twist": -0.15}, "io"]],
	"as_topple": [
		[0.15, {"sq": -0.3, "lean": -0.25, "roll": 1.0, "rise": -0.25, "head": 0.4, "arm": -1.1, "off": 0.6, "stance": 0.5}, "out"],
		[0.85, {"sq": -0.28, "lean": -0.2, "roll": 1.05, "rise": -0.26, "head": 0.45, "arm": -1.3, "off": 0.8, "stance": 0.5}, "io"],
		[1.0, {}, "io"]],
	"as_roar": [
		[0.25, {"lean": -0.5, "rise": 0.16, "head": -0.8, "sq": 0.25, "arm": -1.0, "off": -1.0, "stance": 0.45}, "out"],
		[0.8, {"lean": -0.45, "rise": 0.14, "head": -0.75, "sq": 0.22, "arm": -0.9, "off": -0.9, "stance": 0.45}, "io"],
		[1.0, {}, "io"]],

	# --- Tolmarrow (step 427): a crab under a bell; "arm" is the great claw, "off" the small one. Raise (held: the claw high and back, the bell
	# tipped away), the slam (contact at once), stuck (held: it strains at the claw), tuck (held: legs in, bell down on the floor: the roll and the
	# Knell), the toll (the bell swings once), flail (held: on its crown, legs kicking), call (held: reared, both claws wide), up, the roar.
	"tm_ready": [
		[0.5, {"sq": 0.03, "rise": 0.02, "head": -0.08, "stance": 0.3, "arm": -0.1, "off": -0.12}, "io"],
		[1.0, {"sq": -0.01, "rise": 0.0, "head": 0.02, "stance": 0.3, "arm": 0.0, "off": 0.05}, "io"]],
	"tm_raise": [
		[0.45, {"lean": -0.22, "rise": 0.1, "head": -0.25, "sq": 0.14, "stance": 0.5, "arm": -1.35, "off": -0.4, "twist": -0.18}, "io"],
		[1.0, {"lean": -0.28, "rise": 0.12, "head": -0.3, "sq": 0.17, "stance": 0.55, "arm": -1.55, "off": -0.5, "twist": -0.24}, "io"]],
	"tm_slam": [
		[0.18, {"lean": 0.34, "rise": -0.12, "head": 0.2, "sq": -0.24, "stance": 0.6, "arm": 0.55, "off": 0.2, "twist": 0.2, "lunge": 0.25}, "in"],
		[1.0, {"lean": 0.28, "rise": -0.08, "head": 0.15, "sq": -0.14, "stance": 0.6, "arm": 0.5, "off": 0.15, "twist": 0.16, "lunge": 0.22}, "io"]],
	"tm_stuck": [
		[0.15, {"lean": 0.28, "rise": -0.08, "head": 0.15, "sq": -0.14, "stance": 0.6, "arm": 0.5, "off": 0.1, "twist": 0.16, "lunge": 0.2}, "io"],
		[0.32, {"lean": 0.02, "rise": 0.05, "head": -0.2, "sq": 0.1, "stance": 0.65, "arm": 0.42, "off": -0.5, "twist": 0.05, "lunge": 0.08}, "out"],
		[0.5, {"lean": 0.28, "rise": -0.08, "head": 0.15, "sq": -0.12, "stance": 0.6, "arm": 0.5, "off": 0.1, "twist": 0.18, "lunge": 0.2}, "io"],
		[0.7, {"lean": 0.0, "rise": 0.06, "head": -0.22, "sq": 0.12, "stance": 0.65, "arm": 0.4, "off": -0.55, "twist": -0.02, "lunge": 0.06}, "out"],
		[1.0, {"lean": 0.24, "rise": -0.06, "head": 0.1, "sq": -0.1, "stance": 0.6, "arm": 0.48, "off": 0.05, "twist": 0.14, "lunge": 0.18}, "io"]],
	"tm_tuck": [
		[0.12, {"rise": -0.5, "sq": -0.16, "head": 0.5, "arm": -0.1, "off": -0.1, "stance": -0.5}, "in"],
		[0.2, {"rise": -0.46, "sq": -0.08, "head": 0.5, "arm": -0.1, "off": -0.1, "stance": -0.5}, "out"],
		[1.0, {"rise": -0.48, "sq": -0.1, "head": 0.5, "arm": -0.1, "off": -0.1, "stance": -0.5}, "io"]],
	"tm_toll": [
		[0.12, {"rise": -0.48, "sq": 0.12, "head": 0.5, "arm": -0.1, "off": -0.1, "stance": -0.5, "roll": 0.28}, "out"],
		[0.35, {"rise": -0.48, "sq": -0.06, "head": 0.5, "arm": -0.1, "off": -0.1, "stance": -0.5, "roll": -0.2}, "io"],
		[0.6, {"rise": -0.48, "sq": -0.1, "head": 0.5, "arm": -0.1, "off": -0.1, "stance": -0.5, "roll": 0.1}, "io"],
		[1.0, {"rise": -0.48, "sq": -0.1, "head": 0.5, "arm": -0.1, "off": -0.1, "stance": -0.5, "roll": -0.04}, "io"]],
	"tm_flail": [
		[0.08, {"rise": -0.1, "sq": 0.1, "head": -0.6, "arm": -1.0, "off": -0.6, "stance": 0.8}, "out"],
		[0.25, {"rise": -0.14, "sq": -0.04, "head": -0.3, "arm": -0.4, "off": -1.2, "stance": 0.4, "roll": 0.1}, "io"],
		[0.42, {"rise": -0.1, "sq": 0.06, "head": -0.7, "arm": -1.1, "off": -0.4, "stance": 0.85, "roll": -0.1}, "io"],
		[0.58, {"rise": -0.14, "sq": -0.04, "head": -0.3, "arm": -0.4, "off": -1.2, "stance": 0.4, "roll": 0.1}, "io"],
		[0.76, {"rise": -0.1, "sq": 0.06, "head": -0.7, "arm": -1.1, "off": -0.4, "stance": 0.85, "roll": -0.12}, "io"],
		[1.0, {"rise": -0.12, "head": -0.4, "arm": -0.7, "off": -0.8, "stance": 0.5}, "io"]],
	"tm_call": [
		[0.4, {"lean": -0.25, "rise": 0.12, "head": -0.4, "sq": 0.16, "stance": 0.5, "arm": -0.8, "off": -1.1, "twist": 0.1}, "io"],
		[1.0, {"lean": -0.3, "rise": 0.14, "head": -0.45, "sq": 0.19, "stance": 0.55, "arm": -0.9, "off": -1.25, "twist": -0.1}, "io"]],
	"tm_pound": [   # Klaxon's Hammerfall, as a crab does it: the great claw brought straight down (step 438)
		[0.3, {"lean": 0.24, "rise": -0.16, "head": 0.2, "sq": -0.2, "stance": 0.6, "arm": 0.35, "lunge": 0.4}, "in"],
		[1.0, {"lean": 0.2, "rise": -0.12, "head": 0.15, "sq": -0.1, "stance": 0.6, "arm": 0.3, "lunge": 0.35}, "io"]],
	"tm_up": [
		[0.5, {"rise": 0.05, "sq": 0.1, "head": -0.15, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],
	"tm_roar": [
		[0.25, {"lean": -0.36, "rise": 0.16, "head": -0.6, "sq": 0.24, "arm": -1.2, "off": -1.5, "stance": 0.5}, "out"],
		[0.8, {"lean": -0.32, "rise": 0.14, "head": -0.55, "sq": 0.21, "arm": -1.1, "off": -1.4, "stance": 0.5, "roll": 0.06}, "io"],
		[1.0, {}, "io"]],

	# --- The Wickgulper (step 474): all mouth, on its fins. Its own code moves the jaw and the stalk (Wickgulper.JAW); these are the body. Gape (held:
	# drawn back, head up, drinking the air), crawl (held: flat out, fin over fin), choke (held: bucking), shake; coil (held), hang (held: jaws in the
	# wall, tail thrashing), cock (held) and snap; dip (held: the lure lowered), fling; topple (held: on its side), up, roar.
	"wg_ready": [
		[0.5, {"sq": 0.03, "rise": 0.012, "head": -0.04, "twist": 0.04, "stance": 0.15}, "io"],
		[1.0, {"sq": -0.01, "head": 0.03, "twist": -0.04, "stance": 0.15}, "io"]],
	"wg_gape": [
		[0.35, {"lean": -0.12, "rise": 0.05, "head": -0.3, "sq": 0.08, "lunge": -0.22, "stance": 0.4, "arm": 0.25, "off": 0.25}, "io"],
		[0.7, {"lean": -0.15, "rise": 0.06, "head": -0.36, "sq": 0.14, "lunge": -0.3, "stance": 0.45, "arm": 0.32, "off": 0.32, "roll": 0.03}, "io"],
		[1.0, {"lean": -0.17, "rise": 0.07, "head": -0.4, "sq": 0.18, "lunge": -0.36, "stance": 0.5, "arm": 0.38, "off": 0.38}, "io"]],
	"wg_crawl": [
		[0.12, {"lean": 0.08, "rise": 0.02, "head": -0.22, "sq": 0.1, "lunge": 0.3, "arm": -0.9, "off": 0.5, "roll": 0.1, "twist": 0.1}, "out"],
		[0.36, {"lean": 0.06, "rise": -0.03, "head": -0.18, "sq": 0.02, "lunge": 0.24, "arm": 0.5, "off": -0.9, "roll": -0.1, "twist": -0.1}, "io"],
		[0.6, {"lean": 0.08, "rise": 0.02, "head": -0.22, "sq": 0.1, "lunge": 0.3, "arm": -0.9, "off": 0.5, "roll": 0.1, "twist": 0.1}, "io"],
		[1.0, {"lean": 0.06, "rise": -0.03, "head": -0.18, "sq": 0.02, "lunge": 0.24, "arm": 0.5, "off": -0.9, "roll": -0.1, "twist": -0.1}, "io"]],
	"wg_choke": [
		[0.06, {"lean": 0.2, "rise": -0.05, "head": 0.3, "sq": -0.2, "lunge": 0.2, "stance": 0.6, "arm": 0.3, "off": 0.3}, "in"],
		[0.2, {"lean": -0.1, "rise": 0.06, "head": -0.35, "sq": 0.16, "stance": 0.6, "arm": -0.4, "off": 0.2, "roll": 0.08}, "out"],
		[0.36, {"lean": 0.16, "rise": -0.05, "head": 0.3, "sq": -0.14, "stance": 0.6, "arm": 0.3, "off": 0.3, "roll": -0.05}, "in"],
		[0.52, {"lean": -0.08, "rise": 0.05, "head": -0.3, "sq": 0.14, "stance": 0.6, "arm": 0.2, "off": -0.4, "roll": -0.08}, "out"],
		[0.68, {"lean": 0.14, "rise": -0.05, "head": 0.28, "sq": -0.12, "stance": 0.6, "arm": 0.3, "off": 0.3, "roll": 0.05}, "in"],
		[0.84, {"lean": -0.05, "rise": 0.03, "head": -0.2, "sq": 0.1, "stance": 0.5, "arm": -0.2, "off": 0.1}, "out"],
		[1.0, {"rise": -0.03, "head": 0.1, "stance": 0.4}, "io"]],
	"wg_shake": [
		[0.25, {"head": -0.1, "twist": 0.35, "roll": 0.1, "stance": 0.4, "rise": -0.02}, "out"],
		[0.55, {"head": -0.05, "twist": -0.3, "roll": -0.1, "stance": 0.4, "rise": -0.02}, "io"],
		[1.0, {"stance": 0.2}, "io"]],
	"wg_coil": [
		[0.4, {"lean": 0.06, "rise": -0.06, "head": -0.14, "sq": -0.12, "lunge": -0.3, "stance": 0.4, "arm": 0.35, "off": 0.35, "twist": 0.1}, "io"],
		[1.0, {"lean": 0.08, "rise": -0.08, "head": -0.18, "sq": -0.18, "lunge": -0.42, "stance": 0.5, "arm": 0.45, "off": 0.45, "twist": -0.06}, "io"]],
	"wg_hang": [
		[0.07, {"lean": 0.2, "rise": 0.08, "head": 0.1, "sq": -0.18, "lunge": 0.35, "stance": 0.5, "arm": -0.9, "off": -0.9}, "out"],
		[0.28, {"lean": 0.08, "rise": 0.03, "head": -0.1, "sq": 0.1, "lunge": 0.12, "stance": 0.6, "arm": 0.3, "off": -0.6, "roll": 0.1, "twist": 0.16}, "io"],
		[0.5, {"lean": 0.18, "rise": 0.07, "head": 0.08, "sq": -0.1, "lunge": 0.32, "stance": 0.5, "arm": -0.8, "off": 0.2, "roll": -0.08, "twist": -0.16}, "io"],
		[0.75, {"lean": 0.06, "rise": 0.03, "head": -0.12, "sq": 0.12, "lunge": 0.08, "stance": 0.6, "arm": 0.3, "off": -0.6, "roll": 0.1, "twist": 0.14}, "io"],
		[1.0, {"lean": -0.08, "head": -0.1, "sq": 0.04, "lunge": -0.2, "stance": 0.3}, "out"]],
	"wg_cock": [
		[0.45, {"lean": -0.1, "rise": 0.06, "head": -0.25, "sq": 0.08, "lunge": -0.2, "stance": 0.4, "twist": -0.2, "arm": 0.2, "off": -0.2}, "io"],
		[1.0, {"lean": -0.13, "rise": 0.08, "head": -0.32, "sq": 0.12, "lunge": -0.28, "stance": 0.45, "twist": -0.28, "arm": 0.25, "off": -0.3}, "io"]],
	"wg_snap": [
		[0.2, {"lean": 0.16, "rise": -0.04, "head": 0.18, "sq": -0.14, "lunge": 0.5, "stance": 0.5, "twist": 0.22, "arm": -0.5, "off": 0.2}, "in"],
		[0.5, {"lean": 0.1, "rise": -0.03, "head": 0.1, "sq": -0.06, "lunge": 0.36, "stance": 0.45, "twist": 0.16, "arm": -0.4, "off": 0.15}, "io"],
		[1.0, {"stance": 0.2}, "io"]],
	"wg_dip": [
		[0.5, {"lean": 0.1, "rise": -0.03, "head": 0.18, "sq": -0.06, "stance": 0.35}, "io"],
		[1.0, {"lean": 0.13, "rise": -0.04, "head": 0.24, "sq": -0.09, "stance": 0.4, "twist": 0.06}, "io"]],
	"wg_fling": [
		[0.25, {"lean": -0.12, "rise": 0.05, "head": -0.3, "sq": 0.1, "stance": 0.4, "lunge": 0.1}, "out"],
		[1.0, {"lean": 0.06, "head": 0.12, "stance": 0.3}, "io"]],
	"wg_topple": [
		[0.06, {"rise": 0.12, "roll": 0.5, "sq": 0.1, "head": -0.3, "arm": -1.0, "off": -0.6, "stance": 0.6}, "out"],
		[0.13, {"rise": -0.12, "roll": 0.95, "sq": -0.2, "head": 0.1, "arm": -1.2, "off": 0.3, "stance": 0.7}, "in"],
		[0.4, {"rise": -0.1, "roll": 0.88, "sq": 0.02, "head": -0.1, "arm": -0.8, "off": 0.1, "stance": 0.7}, "io"],
		[0.65, {"rise": -0.12, "roll": 0.92, "sq": -0.06, "head": 0.05, "arm": -1.1, "off": 0.3, "stance": 0.7}, "io"],
		[0.9, {"rise": -0.1, "roll": 0.85, "sq": 0.02, "head": -0.1, "arm": -0.7, "off": 0.1, "stance": 0.7}, "io"],
		[1.0, {"rise": -0.06, "roll": 0.6, "stance": 0.6}, "io"]],
	"wg_up": [
		[0.4, {"rise": 0.06, "roll": -0.12, "sq": 0.1, "head": -0.1, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],
	"wg_roar": [
		[0.2, {"lean": 0.1, "rise": -0.08, "head": 0.2, "sq": -0.16, "stance": 0.4}, "io"],
		[0.36, {"lean": -0.24, "rise": 0.14, "head": -0.5, "sq": 0.22, "stance": 0.6, "arm": -0.7, "off": -0.7}, "out"],
		[0.8, {"lean": -0.2, "rise": 0.12, "head": -0.46, "sq": 0.18, "stance": 0.6, "arm": -0.6, "off": -0.6, "roll": 0.05}, "io"],
		[1.0, {}, "io"]],

	# --- The Lode Warden (step 435): low and wide, blind. Scent (held: nose down and swinging, haunches winding up), the rush (held: flat out),
	# stuck (held: its back dragged up to the post, all fours scrabbling), wrench (tears loose), skid (held: turned side on, shaking its head);
	# cock (held) and rake: one hand high, then across; raise (held: up on its hind legs), slam (contact at once), hands (held: pulling at them);
	# pull (held: back arched to the roof, arms wide), brace (held: curled in on itself), throw, spent (held: sunk, panting); dive, erupt, half
	# (held: half out, clawing), topple, up, roar.
	"lw_ready": [
		[0.5, {"sq": 0.03, "rise": 0.015, "head": 0.1, "twist": 0.05, "stance": 0.15}, "io"],
		[1.0, {"sq": -0.01, "head": 0.16, "twist": -0.05, "stance": 0.15}, "io"]],
	"lw_scent": [
		[0.3, {"lean": 0.12, "rise": -0.08, "head": 0.35, "sq": -0.1, "lunge": -0.15, "stance": 0.3, "arm": 0.25, "off": 0.25, "twist": 0.14}, "io"],
		[0.65, {"lean": 0.16, "rise": -0.11, "head": 0.3, "sq": -0.14, "lunge": -0.24, "stance": 0.35, "arm": 0.3, "off": 0.3, "twist": -0.12}, "io"],
		[1.0, {"lean": 0.2, "rise": -0.13, "head": 0.22, "sq": -0.17, "lunge": -0.3, "stance": 0.4, "arm": 0.35, "off": 0.35}, "io"]],
	"lw_rush": [
		[0.1, {"lean": 0.2, "rise": -0.04, "head": -0.15, "sq": 0.14, "lunge": 0.25, "arm": -0.7, "off": 0.5}, "out"],
		[0.3, {"lean": 0.16, "rise": 0.02, "head": -0.1, "sq": 0.05, "lunge": 0.2, "arm": 0.5, "off": -0.7, "roll": 0.05}, "io"],
		[0.5, {"lean": 0.2, "rise": -0.04, "head": -0.15, "sq": 0.12, "lunge": 0.25, "arm": -0.7, "off": 0.5}, "io"],
		[0.75, {"lean": 0.16, "rise": 0.02, "head": -0.1, "sq": 0.05, "lunge": 0.2, "arm": 0.5, "off": -0.7, "roll": -0.05}, "io"],
		[1.0, {"lean": 0.2, "rise": -0.04, "head": -0.15, "sq": 0.12, "lunge": 0.25, "arm": -0.7, "off": 0.5}, "io"]],
	"lw_stuck": [
		[0.06, {"lean": 0.5, "rise": 0.2, "head": 0.5, "sq": -0.2, "lunge": 0.35, "arm": -1.1, "off": -1.0, "stance": 0.6}, "out"],
		[0.22, {"lean": 0.4, "rise": 0.12, "head": 0.1, "sq": 0.08, "lunge": 0.1, "arm": 0.4, "off": -0.8, "stance": 0.65, "roll": 0.08}, "io"],
		[0.4, {"lean": 0.46, "rise": 0.17, "head": 0.45, "sq": -0.1, "lunge": 0.3, "arm": -1.0, "off": 0.3, "stance": 0.6, "roll": -0.06}, "io"],
		[0.6, {"lean": 0.38, "rise": 0.11, "head": 0.05, "sq": 0.1, "lunge": 0.06, "arm": 0.4, "off": -0.9, "stance": 0.65, "roll": 0.09}, "io"],
		[0.8, {"lean": 0.46, "rise": 0.17, "head": 0.4, "sq": -0.08, "lunge": 0.28, "arm": -0.9, "off": 0.3, "stance": 0.6, "roll": -0.07}, "io"],
		[1.0, {"lean": 0.42, "rise": 0.14, "head": 0.2, "sq": 0.0, "lunge": 0.2, "arm": -0.4, "off": -0.5, "stance": 0.6}, "io"]],
	"lw_wrench": [
		[0.3, {"lean": 0.45, "rise": 0.1, "head": 0.3, "sq": -0.18, "lunge": 0.3, "arm": 0.4, "off": 0.4, "stance": 0.5}, "in"],
		[0.55, {"lean": -0.22, "rise": 0.05, "head": -0.4, "sq": 0.2, "lunge": -0.35, "arm": -0.6, "off": -0.6, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],
	"lw_skid": [
		[0.2, {"lean": -0.1, "rise": -0.08, "head": -0.25, "sq": -0.12, "twist": 0.45, "roll": 0.12, "arm": -0.5, "off": 0.3, "stance": 0.6}, "out"],
		[0.6, {"lean": 0.05, "rise": -0.06, "head": 0.2, "sq": -0.05, "twist": 0.3, "roll": 0.05, "stance": 0.5}, "io"],
		[1.0, {"head": 0.05, "twist": 0.05, "stance": 0.25}, "io"]],
	"lw_cock": [
		[0.45, {"lean": -0.14, "rise": 0.08, "head": -0.1, "sq": 0.08, "stance": 0.45, "arm": -1.5, "off": 0.15, "twist": -0.35, "roll": -0.1}, "io"],
		[1.0, {"lean": -0.18, "rise": 0.1, "head": -0.14, "sq": 0.11, "stance": 0.5, "arm": -1.75, "off": 0.2, "twist": -0.45, "roll": -0.13}, "io"]],
	"lw_rake": [
		[0.2, {"lean": 0.2, "rise": -0.06, "head": 0.15, "sq": -0.12, "stance": 0.5, "arm": 0.5, "off": -0.5, "twist": 0.55, "roll": 0.1, "lunge": 0.3}, "in"],
		[0.55, {"lean": 0.12, "rise": -0.04, "sq": -0.05, "stance": 0.45, "arm": 0.35, "off": -1.2, "twist": 0.4, "lunge": 0.2}, "io"],
		[1.0, {"stance": 0.2}, "io"]],
	"lw_raise": [
		[0.4, {"lean": -0.42, "rise": 0.24, "head": 0.25, "sq": 0.14, "stance": 0.35, "arm": -1.5, "off": -1.4}, "io"],
		[1.0, {"lean": -0.5, "rise": 0.3, "head": 0.35, "sq": 0.18, "stance": 0.4, "arm": -1.9, "off": -1.8}, "io"]],
	"lw_slam": [
		[0.18, {"lean": 0.3, "rise": -0.14, "head": 0.25, "sq": -0.26, "stance": 0.6, "arm": 0.55, "off": 0.55, "lunge": 0.35}, "in"],
		[1.0, {"lean": 0.24, "rise": -0.1, "head": 0.2, "sq": -0.16, "stance": 0.55, "arm": 0.5, "off": 0.5, "lunge": 0.3}, "io"]],
	"lw_hands": [
		[0.2, {"lean": 0.24, "rise": -0.1, "head": 0.2, "sq": -0.16, "stance": 0.55, "arm": 0.5, "off": 0.5, "lunge": 0.3}, "io"],
		[0.45, {"lean": -0.05, "rise": 0.06, "head": -0.15, "sq": 0.12, "stance": 0.6, "arm": 0.42, "off": 0.42, "lunge": 0.05}, "out"],
		[0.65, {"lean": 0.2, "rise": -0.08, "head": 0.15, "sq": -0.12, "stance": 0.55, "arm": 0.5, "off": 0.5, "lunge": 0.26}, "io"],
		[0.85, {"lean": -0.1, "rise": 0.07, "head": -0.2, "sq": 0.14, "stance": 0.6, "arm": 0.3, "off": 0.42, "lunge": 0.0, "roll": 0.06}, "out"],
		[1.0, {"stance": 0.3}, "io"]],
	"lw_pull": [
		[0.12, {"lean": 0.25, "rise": 0.1, "head": 0.5, "sq": 0.12, "stance": 0.6, "arm": -0.8, "off": -0.8}, "out"],
		[0.35, {"lean": 0.3, "rise": 0.14, "head": 0.55, "sq": 0.18, "stance": 0.65, "arm": -1.0, "off": -1.0, "roll": 0.04}, "io"],
		[0.6, {"lean": 0.28, "rise": 0.12, "head": 0.5, "sq": 0.13, "stance": 0.65, "arm": -1.1, "off": -1.1, "roll": -0.04}, "io"],
		[1.0, {"lean": 0.34, "rise": 0.16, "head": 0.6, "sq": 0.2, "stance": 0.7, "arm": -1.3, "off": -1.3}, "io"]],
	"lw_brace": [
		[0.5, {"lean": 0.15, "rise": -0.2, "head": 0.6, "sq": -0.2, "stance": -0.15, "arm": 0.5, "off": 0.5}, "io"],
		[1.0, {"lean": 0.18, "rise": -0.24, "head": 0.7, "sq": -0.26, "stance": -0.2, "arm": 0.55, "off": 0.55}, "io"]],
	"lw_throw": [
		[0.2, {"lean": -0.25, "rise": 0.2, "head": -0.5, "sq": 0.32, "stance": 0.6, "arm": -1.2, "off": -1.2}, "out"],
		[0.6, {"lean": -0.15, "rise": 0.06, "head": -0.3, "sq": 0.1, "stance": 0.6, "arm": -0.7, "off": -0.7}, "io"],
		[1.0, {"rise": -0.1, "head": 0.2, "sq": -0.06, "stance": 0.5}, "io"]],
	"lw_spent": [
		[0.15, {"rise": -0.24, "head": 0.4, "sq": -0.14, "stance": 0.7, "arm": -0.25, "off": -0.25}, "in"],
		[0.4, {"rise": -0.2, "head": 0.3, "sq": 0.0, "stance": 0.7, "arm": -0.25, "off": -0.25}, "io"],
		[0.62, {"rise": -0.25, "head": 0.42, "sq": -0.13, "stance": 0.7, "arm": -0.25, "off": -0.25}, "io"],
		[0.85, {"rise": -0.2, "head": 0.3, "sq": 0.0, "stance": 0.7, "arm": -0.25, "off": -0.25}, "io"],
		[1.0, {"rise": -0.12, "head": 0.15, "stance": 0.5}, "io"]],
	"lw_dive": [
		[0.35, {"lean": -0.3, "rise": 0.2, "head": 0.4, "sq": 0.16, "stance": 0.3, "arm": -1.6, "off": -1.6}, "io"],
		[0.7, {"lean": 0.55, "rise": -0.2, "head": 0.4, "sq": -0.1, "stance": 0.3, "arm": 0.5, "off": 0.5, "lunge": 0.4}, "in"],
		[1.0, {"lean": 0.7, "rise": -0.5, "head": 0.4, "sq": 0.05, "stance": 0.2, "arm": 0.6, "off": 0.6, "lunge": 0.5}, "io"]],
	"lw_erupt": [
		[0.22, {"lean": -0.6, "rise": 0.45, "head": -0.3, "sq": 0.3, "arm": -1.9, "off": -1.9, "stance": 0.3}, "out"],
		[0.6, {"lean": 0.1, "rise": -0.1, "head": 0.1, "sq": -0.2, "arm": 0.3, "off": 0.3, "stance": 0.6}, "in"],
		[1.0, {}, "io"]],
	"lw_half": [
		[0.1, {"lean": -0.35, "rise": -0.6, "head": -0.2, "sq": 0.1, "arm": -1.2, "off": -0.4, "stance": 0.2}, "out"],
		[0.3, {"lean": -0.28, "rise": -0.66, "head": 0.1, "sq": -0.04, "arm": 0.1, "off": -1.2, "stance": 0.2, "roll": 0.07}, "io"],
		[0.5, {"lean": -0.35, "rise": -0.6, "head": -0.2, "sq": 0.08, "arm": -1.2, "off": 0.0, "stance": 0.2, "roll": -0.07}, "io"],
		[0.7, {"lean": -0.28, "rise": -0.66, "head": 0.1, "sq": -0.04, "arm": 0.1, "off": -1.2, "stance": 0.2, "roll": 0.07}, "io"],
		[0.88, {"lean": -0.35, "rise": -0.56, "head": -0.2, "sq": 0.1, "arm": -1.2, "off": -1.0, "stance": 0.2}, "io"],
		[1.0, {"rise": -0.1, "stance": 0.3}, "out"]],
	"lw_topple": [
		[0.06, {"lean": -0.2, "rise": 0.12, "head": -0.5, "sq": 0.2, "roll": 0.35, "arm": -1.0, "off": -0.6}, "out"],
		[0.14, {"rise": -0.2, "head": 0.3, "sq": -0.16, "roll": 0.75, "arm": -0.6, "off": 0.4, "stance": 0.7}, "in"],
		[0.4, {"rise": -0.18, "head": 0.1, "sq": -0.06, "roll": 0.68, "arm": -0.9, "off": 0.2, "stance": 0.5}, "io"],
		[0.65, {"rise": -0.18, "head": 0.3, "sq": -0.1, "roll": 0.74, "arm": -0.4, "off": 0.4, "stance": 0.75}, "io"],
		[1.0, {"rise": -0.18, "head": 0.15, "sq": -0.06, "roll": 0.7, "arm": -0.8, "off": 0.2, "stance": 0.55}, "io"]],
	"lw_up": [
		[0.5, {"rise": 0.05, "sq": 0.1, "head": -0.2, "stance": 0.4, "roll": -0.05}, "out"],
		[1.0, {}, "io"]],
	"lw_roar": [
		[0.2, {"lean": 0.1, "rise": -0.12, "head": 0.4, "sq": -0.18, "stance": 0.4, "arm": 0.3, "off": 0.3}, "io"],
		[0.38, {"lean": -0.45, "rise": 0.24, "head": -0.3, "sq": 0.26, "arm": -1.3, "off": -1.3, "stance": 0.5}, "out"],
		[0.82, {"lean": -0.4, "rise": 0.2, "head": -0.25, "sq": 0.2, "arm": -1.2, "off": -1.4, "stance": 0.5, "twist": 0.08}, "io"],
		[1.0, {}, "io"]],
	# --- Bellwether (step 434): a ram (its forelegs are the "arm" channels), a bell yoked on its shoulders. Rear (held: up on its haunches, head cocked to
	# one side), the hook (contact at once: down and across), stuck (held: horns in the turf, heaving), paw (held: head low, a foreleg raking), charge
	# (held: head down, flat out; the gait runs the legs), wall (held: horns in the stone, hauling back), call (held: braced, shaking the bell), bow
	# (held: bowed low under the bell, the Knell), the toll (the bell swung up and let fall), topple, up, the roar.
	"be_ready": [
		[0.5, {"sq": 0.03, "rise": 0.02, "head": 0.08, "stance": 0.3}, "io"],
		[1.0, {"sq": 0.0, "rise": 0.0, "head": 0.16, "stance": 0.3}, "io"]],
	"be_rear": [
		[0.45, {"lean": -0.42, "rise": 0.12, "head": -0.1, "sq": 0.12, "stance": 0.5, "arm": -1.0, "off": -0.8, "twist": -0.3, "roll": -0.12}, "io"],
		[1.0, {"lean": -0.5, "rise": 0.15, "head": 0.1, "sq": 0.16, "stance": 0.55, "arm": -1.2, "off": -0.9, "twist": -0.42, "roll": -0.16}, "io"]],
	"be_hook": [
		[0.16, {"lean": 0.36, "rise": -0.1, "head": 0.75, "sq": -0.18, "stance": 0.6, "arm": 0.3, "off": 0.3, "twist": 0.1, "lunge": 0.4}, "in"],
		[0.45, {"lean": 0.34, "rise": -0.12, "head": 0.85, "sq": -0.14, "stance": 0.6, "arm": 0.35, "off": 0.3, "twist": 0.42, "roll": 0.14, "lunge": 0.35}, "out"],
		[1.0, {"lean": 0.34, "rise": -0.12, "head": 0.8, "sq": -0.12, "stance": 0.6, "arm": 0.35, "off": 0.3, "twist": 0.36, "roll": 0.12, "lunge": 0.3}, "io"]],
	"be_stuck": [
		[0.15, {"lean": 0.36, "rise": -0.13, "head": 0.8, "sq": -0.14, "stance": 0.6, "arm": 0.35, "off": 0.3, "twist": 0.3, "lunge": 0.3}, "io"],
		[0.3, {"lean": 0.22, "rise": -0.02, "head": 0.62, "sq": 0.08, "stance": 0.7, "arm": 0.5, "off": 0.45, "twist": 0.16, "lunge": 0.05}, "out"],
		[0.5, {"lean": 0.36, "rise": -0.13, "head": 0.8, "sq": -0.13, "stance": 0.6, "arm": 0.35, "off": 0.3, "twist": 0.32, "lunge": 0.28}, "io"],
		[0.68, {"lean": 0.2, "rise": 0.0, "head": 0.6, "sq": 0.1, "stance": 0.7, "arm": 0.55, "off": 0.45, "twist": 0.1, "lunge": 0.02}, "out"],
		[1.0, {"lean": 0.34, "rise": -0.12, "head": 0.78, "sq": -0.1, "stance": 0.6, "arm": 0.35, "off": 0.3, "twist": 0.28, "lunge": 0.24}, "io"]],
	"be_paw": [
		[0.25, {"lean": 0.12, "rise": -0.06, "head": 0.55, "sq": -0.1, "stance": 0.45, "arm": -0.9, "off": 0.15, "lunge": -0.25}, "out"],
		[0.45, {"lean": 0.2, "rise": -0.09, "head": 0.65, "sq": -0.13, "stance": 0.45, "arm": 0.5, "off": 0.15, "lunge": -0.3}, "in"],
		[0.68, {"lean": 0.14, "rise": -0.07, "head": 0.6, "sq": -0.12, "stance": 0.5, "arm": -0.9, "off": 0.15, "lunge": -0.35}, "out"],
		[0.85, {"lean": 0.22, "rise": -0.1, "head": 0.7, "sq": -0.16, "stance": 0.5, "arm": 0.5, "off": 0.15, "lunge": -0.4}, "in"],
		[1.0, {"lean": 0.22, "rise": -0.12, "head": 0.75, "sq": -0.2, "stance": 0.55, "arm": 0.1, "off": 0.1, "lunge": -0.45}, "io"]],
	"be_charge": [
		[0.1, {"lean": 0.24, "rise": 0.05, "head": 0.8, "sq": 0.14, "lunge": 0.5}, "out"],
		[1.0, {"lean": 0.2, "rise": 0.02, "head": 0.8, "sq": 0.08, "lunge": 0.4}, "io"]],
	"be_wall": [
		[0.06, {"lean": 0.24, "rise": -0.05, "head": 0.5, "sq": -0.3, "stance": 0.5, "lunge": 0.35, "arm": 0.2, "off": 0.2}, "out"],
		[0.24, {"lean": 0.08, "rise": -0.08, "head": 0.4, "sq": 0.1, "stance": 0.75, "lunge": 0.1, "arm": -0.6, "off": -0.5, "twist": 0.12}, "io"],
		[0.42, {"lean": 0.18, "rise": -0.04, "head": 0.55, "sq": -0.08, "stance": 0.6, "lunge": 0.3, "arm": -0.2, "off": -0.2, "twist": -0.05}, "io"],
		[0.62, {"lean": 0.06, "rise": -0.09, "head": 0.36, "sq": 0.12, "stance": 0.8, "lunge": 0.06, "arm": -0.65, "off": -0.6, "twist": -0.14}, "io"],
		[0.82, {"lean": 0.18, "rise": -0.04, "head": 0.55, "sq": -0.08, "stance": 0.6, "lunge": 0.3, "arm": -0.2, "off": -0.2, "twist": 0.06}, "io"],
		[1.0, {"lean": 0.08, "rise": -0.06, "head": 0.4, "sq": 0.06, "stance": 0.7, "lunge": 0.12, "arm": -0.5, "off": -0.4}, "io"]],
	"be_call": [
		[0.3, {"lean": -0.12, "rise": 0.08, "head": -0.5, "sq": 0.14, "stance": 0.6, "roll": 0.16, "twist": 0.1}, "io"],
		[0.55, {"lean": -0.14, "rise": 0.07, "head": -0.55, "sq": 0.1, "stance": 0.6, "roll": -0.16, "twist": -0.1}, "io"],
		[0.8, {"lean": -0.16, "rise": 0.09, "head": -0.6, "sq": 0.16, "stance": 0.6, "roll": 0.14, "twist": 0.08}, "io"],
		[1.0, {"lean": -0.16, "rise": 0.09, "head": -0.6, "sq": 0.16, "stance": 0.6}, "io"]],
	"be_bow": [
		[0.14, {"lean": 0.2, "rise": -0.26, "head": 0.6, "sq": -0.12, "stance": 0.6, "arm": 1.0, "off": 1.0}, "in"],
		[1.0, {"lean": 0.17, "rise": -0.24, "head": 0.55, "sq": -0.08, "stance": 0.6, "arm": 0.95, "off": 0.95}, "io"]],
	"be_toll": [
		[0.12, {"lean": -0.3, "rise": 0.02, "head": -0.4, "sq": 0.16, "stance": 0.6, "arm": -0.6, "off": -0.6}, "out"],
		[0.24, {"lean": 0.26, "rise": -0.28, "head": 0.7, "sq": -0.2, "stance": 0.6, "arm": 1.0, "off": 1.0}, "in"],
		[0.5, {"lean": 0.15, "rise": -0.23, "head": 0.5, "sq": -0.05, "stance": 0.6, "arm": 0.95, "off": 0.95, "roll": 0.06}, "io"],
		[1.0, {"lean": 0.17, "rise": -0.24, "head": 0.55, "sq": -0.08, "stance": 0.6, "arm": 0.95, "off": 0.95}, "io"]],
	"be_topple": [
		[0.1, {"sq": -0.25, "lean": -0.15, "roll": 1.1, "rise": -0.3, "head": 0.2, "arm": -1.0, "off": 0.5, "stance": 0.6}, "out"],
		[0.35, {"sq": -0.1, "lean": -0.1, "roll": 1.2, "rise": -0.34, "head": -0.3, "arm": -0.4, "off": -0.5, "stance": 0.8}, "io"],
		[0.6, {"sq": -0.16, "lean": -0.12, "roll": 1.15, "rise": -0.33, "head": 0.3, "arm": -1.1, "off": 0.4, "stance": 0.5}, "io"],
		[1.0, {"sq": -0.12, "lean": -0.1, "roll": 1.2, "rise": -0.34, "head": -0.1, "arm": -0.6, "off": -0.2, "stance": 0.7}, "io"]],
	"be_stomp": [   # Klaxon's Hammerfall, as a ram does it: down with both forefeet (step 438)
		[0.3, {"lean": 0.3, "rise": -0.14, "head": 0.6, "sq": -0.22, "stance": 0.6, "arm": 0.25, "off": 0.25, "lunge": 0.3}, "in"],
		[1.0, {"lean": 0.24, "rise": -0.1, "head": 0.5, "sq": -0.12, "stance": 0.6, "arm": 0.2, "off": 0.2, "lunge": 0.25}, "io"]],
	"be_up": [
		[0.5, {"rise": 0.05, "sq": 0.1, "head": -0.2, "stance": 0.5}, "out"],
		[1.0, {}, "io"]],
	"be_roar": [
		[0.25, {"lean": -0.46, "rise": 0.16, "head": -0.6, "sq": 0.22, "arm": -1.2, "off": -0.9, "stance": 0.5}, "out"],
		[0.75, {"lean": -0.42, "rise": 0.14, "head": -0.55, "sq": 0.18, "arm": -0.9, "off": -1.2, "stance": 0.5, "roll": 0.08}, "io"],
		[1.0, {}, "io"]],

	# --- Klaxon (step 438): a scorpion of iron whose tail is a hammer ("tail" tips it over the back, "curl" bends its joints; CreatureModel). Open (held:
	# pincers wide), snap (contact at once), jam (held: pincers shut on the deck, hauling), raise (the hammer drawn back and up), fall (contact at once: flat out
	# over its head), stuck (held: the hammer in the floor, hauling), crouch (held: belly to the deck under its own beam), dash (held: flat out; the gait runs
	# the legs), ring (the hammer taps its bell twice), wind (held: the Knell, the hammer cocked over the bell), the toll, topple, up, the roar.
	"kx_ready": [
		[0.5, {"sq": 0.03, "rise": 0.02, "head": 0.04, "stance": 0.3, "tail": -0.05, "arm": -0.05, "off": -0.05}, "io"],
		[1.0, {"sq": 0.0, "rise": 0.0, "head": 0.08, "stance": 0.3, "tail": 0.05}, "io"]],
	"kx_open": [
		[0.45, {"lean": -0.2, "rise": 0.06, "head": -0.2, "sq": 0.1, "stance": 0.5, "arm": -0.55, "off": -0.55, "arm_yaw": -0.6, "lunge": -0.25, "tail": -0.2, "curl": 0.1}, "io"],
		[1.0, {"lean": -0.25, "rise": 0.08, "head": -0.25, "sq": 0.13, "stance": 0.55, "arm": -0.7, "off": -0.7, "arm_yaw": -0.75, "lunge": -0.35, "tail": -0.3, "curl": 0.12}, "io"]],
	"kx_snap": [
		[0.14, {"lean": 0.24, "rise": -0.1, "head": 0.3, "sq": -0.15, "stance": 0.6, "arm": 0.15, "off": 0.15, "arm_yaw": 0.35, "lunge": 0.55, "tail": 0.2}, "in"],
		[0.4, {"lean": 0.2, "rise": -0.12, "head": 0.25, "sq": -0.08, "stance": 0.6, "arm": 0.22, "off": 0.22, "arm_yaw": 0.4, "lunge": 0.5, "tail": 0.12}, "out"],
		[1.0, {"lean": 0.2, "rise": -0.12, "head": 0.25, "sq": -0.06, "stance": 0.6, "arm": 0.22, "off": 0.22, "arm_yaw": 0.4, "lunge": 0.45, "tail": 0.05}, "io"]],
	"kx_jam": [
		[0.15, {"lean": 0.22, "rise": -0.12, "head": 0.25, "sq": -0.1, "stance": 0.6, "arm": 0.22, "off": 0.22, "arm_yaw": 0.4, "lunge": 0.42}, "io"],
		[0.32, {"lean": 0.08, "rise": -0.02, "head": 0.05, "sq": 0.08, "stance": 0.75, "arm": 0.0, "off": 0.05, "arm_yaw": 0.4, "lunge": 0.1, "twist": 0.16, "tail": -0.2}, "out"],
		[0.5, {"lean": 0.22, "rise": -0.12, "head": 0.28, "sq": -0.1, "stance": 0.6, "arm": 0.22, "off": 0.22, "arm_yaw": 0.4, "lunge": 0.4, "tail": 0.1}, "io"],
		[0.7, {"lean": 0.06, "rise": -0.02, "head": 0.05, "sq": 0.09, "stance": 0.75, "arm": 0.05, "off": 0.0, "arm_yaw": 0.4, "lunge": 0.06, "twist": -0.18, "tail": -0.22}, "out"],
		[1.0, {"lean": 0.2, "rise": -0.1, "head": 0.2, "sq": -0.06, "stance": 0.6, "arm": 0.2, "off": 0.2, "arm_yaw": 0.35, "lunge": 0.32, "tail": 0.0}, "io"]],
	"kx_raise": [
		[0.55, {"lean": -0.14, "rise": 0.05, "head": -0.1, "sq": 0.08, "stance": 0.5, "arm": -0.25, "off": -0.25, "tail": -0.5, "curl": 0.12}, "io"],
		[0.85, {"lean": -0.2, "rise": 0.08, "head": -0.18, "sq": 0.14, "stance": 0.6, "arm": -0.35, "off": -0.35, "tail": -0.7, "curl": 0.2}, "io"],
		[1.0, {"lean": -0.12, "rise": 0.07, "head": -0.1, "sq": 0.14, "stance": 0.6, "arm": -0.25, "off": -0.25, "tail": -0.35, "curl": 0.1}, "in"]],
	"kx_fall": [
		[0.16, {"lean": 0.12, "rise": -0.14, "head": 0.1, "sq": -0.22, "stance": 0.75, "arm": -0.2, "off": -0.2, "lunge": 0.12, "tail": 1.76, "curl": -0.38}, "in"],
		[0.4, {"lean": 0.08, "rise": -0.08, "head": 0.05, "sq": -0.1, "stance": 0.7, "arm": -0.15, "off": -0.15, "lunge": 0.12, "tail": 1.69, "curl": -0.35}, "out"],
		[1.0, {"lean": 0.08, "rise": -0.09, "head": 0.05, "sq": -0.1, "stance": 0.7, "arm": -0.15, "off": -0.15, "lunge": 0.12, "tail": 1.74, "curl": -0.37}, "io"]],
	"kx_stuck": [
		[0.12, {"lean": 0.08, "rise": -0.09, "head": 0.05, "sq": -0.1, "stance": 0.7, "lunge": 0.12, "tail": 1.76, "curl": -0.38}, "io"],
		[0.28, {"lean": -0.02, "rise": 0.0, "head": -0.15, "sq": 0.1, "stance": 0.8, "arm": -0.4, "off": -0.3, "lunge": 0.0, "tail": 1.82, "curl": -0.41, "twist": 0.08}, "out"],
		[0.45, {"lean": 0.1, "rise": -0.1, "head": 0.1, "sq": -0.12, "stance": 0.7, "lunge": 0.14, "tail": 1.74, "curl": -0.37}, "io"],
		[0.62, {"lean": -0.03, "rise": 0.01, "head": -0.18, "sq": 0.11, "stance": 0.85, "arm": -0.3, "off": -0.45, "lunge": 0.0, "tail": 1.82, "curl": -0.41, "twist": -0.08}, "out"],
		[0.8, {"lean": 0.08, "rise": -0.09, "head": 0.05, "sq": -0.1, "stance": 0.7, "lunge": 0.12, "tail": 1.76, "curl": -0.38}, "io"],
		[1.0, {"lean": 0.0, "rise": -0.02, "head": -0.05, "sq": 0.05, "stance": 0.75, "lunge": 0.05, "tail": 1.6, "curl": -0.32}, "io"]],
	"kx_crouch": [
		[0.4, {"lean": 0.03, "rise": -0.2, "head": 0.1, "sq": -0.14, "stance": 0.85, "arm": 0.05, "off": 0.05, "arm_yaw": -0.35, "tail": -0.25, "curl": 0.2}, "io"],
		[1.0, {"lean": 0.03, "rise": -0.22, "head": 0.12, "sq": -0.17, "stance": 0.9, "arm": 0.08, "off": 0.08, "arm_yaw": -0.4, "tail": -0.3, "curl": 0.24}, "io"]],
	"kx_dash": [
		[0.1, {"lean": -0.2, "rise": -0.04, "head": 0.1, "sq": 0.12, "arm": -0.1, "off": -0.1, "arm_yaw": 0.2, "lunge": 0.4, "tail": -0.55, "curl": -0.1}, "out"],
		[1.0, {"lean": -0.22, "rise": -0.05, "head": 0.1, "sq": 0.07, "arm": -0.05, "off": -0.05, "arm_yaw": 0.2, "lunge": 0.35, "tail": -0.5, "curl": -0.1}, "io"]],
	"kx_ring": [
		[0.22, {"lean": -0.05, "rise": 0.05, "head": -0.2, "sq": 0.08, "stance": 0.5, "arm": -0.4, "off": -0.4, "tail": -0.6, "curl": 0.08}, "io"],
		[0.34, {"lean": 0.04, "rise": -0.04, "head": 0.05, "sq": -0.08, "stance": 0.55, "arm": -0.3, "off": -0.3, "tail": -0.34, "curl": 0.16}, "in"],
		[0.56, {"lean": -0.05, "rise": 0.05, "head": -0.2, "sq": 0.08, "stance": 0.5, "arm": -0.45, "off": -0.45, "tail": -0.6, "curl": 0.08}, "io"],
		[0.7, {"lean": 0.04, "rise": -0.05, "head": 0.05, "sq": -0.1, "stance": 0.55, "arm": -0.3, "off": -0.3, "tail": -0.34, "curl": 0.16}, "in"],
		[1.0, {"lean": -0.06, "rise": 0.06, "head": -0.25, "sq": 0.1, "stance": 0.55, "arm": -0.5, "off": -0.5, "tail": -0.2, "curl": 0.05}, "io"]],
	"kx_wind": [
		[0.14, {"lean": -0.03, "rise": -0.2, "head": 0.35, "sq": -0.12, "stance": 0.9, "arm": 0.05, "off": 0.05, "arm_yaw": 0.3, "tail": -0.6, "curl": 0.14}, "io"],
		[1.0, {"lean": -0.03, "rise": -0.18, "head": 0.32, "sq": -0.08, "stance": 0.9, "arm": 0.05, "off": 0.05, "arm_yaw": 0.3, "tail": -0.75, "curl": 0.16}, "io"]],
	"kx_toll": [
		[0.1, {"lean": -0.06, "rise": -0.14, "head": 0.2, "sq": 0.05, "stance": 0.9, "arm_yaw": 0.3, "tail": -0.95, "curl": 0.12}, "out"],
		[0.2, {"lean": 0.05, "rise": -0.27, "head": 0.45, "sq": -0.24, "stance": 0.95, "arm": 0.12, "off": 0.12, "arm_yaw": 0.3, "tail": -0.4, "curl": 0.22}, "in"],
		[0.45, {"lean": -0.03, "rise": -0.18, "head": 0.3, "sq": -0.04, "stance": 0.9, "arm_yaw": 0.3, "tail": -0.55, "curl": 0.2}, "out"],
		[1.0, {"lean": -0.03, "rise": -0.18, "head": 0.32, "sq": -0.08, "stance": 0.9, "arm_yaw": 0.3, "tail": -0.75, "curl": 0.16}, "io"]],
	"kx_topple": [
		[0.1, {"sq": -0.22, "lean": -0.1, "roll": 1.0, "rise": -0.12, "head": 0.2, "arm": -0.9, "off": 0.3, "stance": 0.9, "tail": -0.9, "curl": -0.35}, "out"],
		[0.35, {"sq": -0.08, "lean": -0.06, "roll": 1.12, "rise": -0.16, "head": -0.3, "arm": -0.3, "off": -0.6, "stance": 1.1, "tail": -1.0, "curl": -0.3}, "io"],
		[0.6, {"sq": -0.13, "lean": -0.08, "roll": 1.05, "rise": -0.15, "head": 0.3, "arm": -1.0, "off": 0.2, "stance": 0.7, "tail": -0.95, "curl": -0.38}, "io"],
		[1.0, {"sq": -0.1, "lean": -0.06, "roll": 1.12, "rise": -0.16, "head": -0.1, "arm": -0.5, "off": -0.2, "stance": 1.0, "tail": -1.0, "curl": -0.32}, "io"]],
	"kx_up": [
		[0.5, {"rise": 0.05, "sq": 0.1, "head": -0.15, "stance": 0.5, "tail": -0.3}, "out"],
		[1.0, {}, "io"]],
	"kx_roar": [
		[0.25, {"lean": -0.32, "rise": 0.14, "head": -0.5, "sq": 0.2, "arm": -1.1, "off": -1.1, "arm_yaw": -0.5, "stance": 0.5, "tail": -0.5, "curl": -0.12}, "out"],
		[0.8, {"lean": -0.28, "rise": 0.12, "head": -0.45, "sq": 0.17, "arm": -1.0, "off": -1.0, "arm_yaw": -0.65, "stance": 0.5, "roll": 0.05, "tail": -0.4, "curl": -0.16}, "io"],
		[1.0, {}, "io"]],

	# --- Vesper (step 445): a great bat ("wing" lifts the spread wings, "sweep" throws them forward, "fold" shuts them into a bell; CreatureModel). Spread
	# (held: up and back), cut (contact at once: both wings scissor in front), spent (held: hanging on dragging wings), draw (held: a long breath, half shut),
	# sing (each blast), call (held: wings high, head up), tuck (held: shut, nose down), dive (held: a stoop), fallen (held: on its back), rear and drop (feet
	# first), stuck (held), fold (held: the Knell, the bell itself), the toll, up, the roar.
	"vs_ready": [
		[0.5, {"rise": 0.05, "head": 0.05, "lean": 0.02}, "io"],
		[1.0, {"rise": 0.0, "head": 0.08, "lean": 0.05}, "io"]],
	"vs_spread": [
		[0.45, {"lean": -0.32, "rise": 0.16, "head": -0.25, "wing": 0.55, "sweep": -0.45, "lunge": -0.3, "tail": 0.3}, "io"],
		[1.0, {"lean": -0.4, "rise": 0.2, "head": -0.3, "wing": 0.68, "sweep": -0.6, "lunge": -0.42, "tail": 0.4}, "io"]],
	"vs_cut": [
		[0.14, {"lean": 0.42, "rise": -0.14, "head": 0.2, "wing": -0.25, "sweep": 1.15, "lunge": 0.6, "tail": -0.3}, "in"],
		[0.4, {"lean": 0.36, "rise": -0.18, "head": 0.15, "wing": -0.3, "sweep": 1.25, "lunge": 0.55, "tail": -0.2}, "out"],
		[1.0, {"lean": 0.1, "rise": 0.0, "head": 0.0, "wing": 0.35, "sweep": -0.2, "lunge": 0.0}, "io"]],
	"vs_spent": [
		[0.2, {"lean": 0.42, "rise": -0.4, "head": 0.5, "wing": -0.72, "sweep": 0.2, "sq": -0.1}, "out"],
		[0.45, {"lean": 0.34, "rise": -0.32, "head": 0.35, "wing": -0.55, "sweep": 0.1, "sq": 0.04, "roll": 0.08}, "io"],
		[0.7, {"lean": 0.44, "rise": -0.42, "head": 0.55, "wing": -0.74, "sweep": 0.2, "sq": -0.08, "roll": -0.06}, "io"],
		[1.0, {"lean": 0.36, "rise": -0.35, "head": 0.4, "wing": -0.6, "sweep": 0.12, "sq": 0.02}, "io"]],
	"vs_draw": [
		[0.5, {"lean": -0.24, "rise": 0.1, "head": -0.5, "fold": 0.45, "sq": 0.14, "tail": 0.3}, "io"],
		[1.0, {"lean": -0.3, "rise": 0.14, "head": -0.6, "fold": 0.55, "sq": 0.2, "tail": 0.35}, "io"]],
	"vs_sing": [
		[0.18, {"lean": 0.24, "rise": -0.02, "head": 0.1, "wing": 0.25, "sweep": 0.35, "sq": -0.14, "lunge": 0.2}, "in"],
		[0.5, {"lean": 0.12, "rise": 0.02, "head": -0.1, "wing": 0.2, "sweep": 0.15, "sq": -0.03, "lunge": 0.1}, "out"],
		[1.0, {"lean": -0.2, "rise": 0.08, "head": -0.45, "fold": 0.4, "sq": 0.12}, "io"]],
	"vs_call": [
		[0.4, {"lean": -0.25, "rise": 0.18, "head": -0.5, "wing": 0.75, "sq": 0.1, "tail": 0.4}, "io"],
		[1.0, {"lean": -0.3, "rise": 0.22, "head": -0.55, "wing": 0.9, "sq": 0.12, "tail": 0.45}, "io"]],
	"vs_tuck": [
		[0.5, {"lean": 0.3, "rise": 0.25, "head": 0.1, "fold": 0.75, "sq": -0.08, "lunge": -0.3}, "io"],
		[1.0, {"lean": 0.55, "rise": 0.3, "head": -0.1, "fold": 0.85, "sq": -0.1, "lunge": -0.45}, "io"]],
	"vs_dive": [
		[0.1, {"lean": 1.25, "rise": -0.45, "head": -0.6, "fold": 0.8, "sq": 0.16, "lunge": 0.3}, "out"],
		[1.0, {"lean": 1.3, "rise": -0.5, "head": -0.65, "fold": 0.86, "sq": 0.14, "lunge": 0.3}, "io"]],
	"vs_fallen": [
		[0.12, {"lean": -0.5, "rise": -0.75, "roll": 0.8, "head": 0.4, "wing": 0.4, "sq": -0.2}, "out"],
		[0.35, {"lean": -0.35, "rise": -0.85, "roll": 1.0, "head": -0.3, "wing": -0.1, "sq": -0.05, "sweep": 0.3}, "io"],
		[0.6, {"lean": -0.45, "rise": -0.82, "roll": 0.9, "head": 0.35, "wing": 0.45, "sq": -0.12, "sweep": -0.2}, "io"],
		[1.0, {"lean": -0.35, "rise": -0.85, "roll": 1.0, "head": -0.1, "wing": 0.05, "sq": -0.06}, "io"]],
	"vs_rear": [
		[0.55, {"lean": -0.4, "rise": 0.45, "head": 0.3, "wing": 0.7, "sq": 0.12, "tail": 0.5}, "io"],
		[1.0, {"lean": -0.5, "rise": 0.6, "head": 0.4, "wing": 0.85, "sq": 0.16, "tail": 0.6}, "io"]],
	"vs_drop": [
		[0.16, {"lean": -0.15, "rise": -0.62, "head": 0.4, "wing": 0.95, "sq": -0.26}, "in"],
		[0.4, {"lean": -0.05, "rise": -0.52, "head": 0.3, "wing": 0.6, "sq": -0.1}, "out"],
		[1.0, {"lean": -0.05, "rise": -0.55, "head": 0.3, "wing": 0.4, "sq": -0.08}, "io"]],
	"vs_stuck": [
		[0.15, {"lean": 0.1, "rise": -0.56, "head": 0.3, "wing": 0.1, "sq": -0.12}, "io"],
		[0.32, {"lean": -0.2, "rise": -0.4, "head": -0.25, "wing": 0.7, "sq": 0.16, "twist": 0.12}, "out"],
		[0.5, {"lean": 0.12, "rise": -0.56, "head": 0.3, "wing": -0.2, "sq": -0.14}, "io"],
		[0.7, {"lean": -0.2, "rise": -0.4, "head": -0.25, "wing": 0.7, "sq": 0.16, "twist": -0.12}, "out"],
		[1.0, {"lean": 0.1, "rise": -0.55, "head": 0.3, "wing": 0.0, "sq": -0.1}, "io"]],
	"vs_fold": [
		[0.1, {"lean": -0.05, "rise": 0.12, "head": 0.6, "fold": 0.9, "sq": 0.08}, "io"],
		[1.0, {"lean": 0.0, "rise": 0.1, "head": 0.85, "fold": 1.0, "sq": 0.04}, "io"]],
	"vs_toll": [
		[0.1, {"lean": -0.2, "rise": 0.16, "head": 0.8, "fold": 1.0, "sq": 0.1}, "out"],
		[0.2, {"lean": 0.22, "rise": 0.02, "head": 0.9, "fold": 0.82, "sq": -0.16}, "in"],
		[0.45, {"lean": -0.12, "rise": 0.1, "head": 0.85, "fold": 0.96, "sq": 0.05}, "io"],
		[0.7, {"lean": 0.06, "rise": 0.1, "head": 0.85, "fold": 1.0, "sq": 0.02}, "io"],
		[1.0, {"lean": 0.0, "rise": 0.1, "head": 0.85, "fold": 1.0, "sq": 0.04}, "io"]],
	"vs_up": [
		[0.5, {"rise": 0.2, "wing": 0.5, "sq": 0.12, "head": -0.2}, "out"],
		[1.0, {}, "io"]],
	"vs_roar": [
		[0.2, {"lean": -0.1, "rise": 0.05, "fold": 0.9, "head": 0.5, "sq": -0.1}, "io"],
		[0.36, {"lean": -0.38, "rise": 0.3, "head": -0.6, "wing": 0.55, "sweep": -0.2, "sq": 0.22, "lunge": 0.1}, "out"],
		[0.8, {"lean": -0.34, "rise": 0.26, "head": -0.55, "wing": 0.45, "sweep": -0.1, "sq": 0.18, "roll": 0.05}, "io"],
		[1.0, {}, "io"]],

	# --- The Zenith Sovereign (step 334, R4-22): a robed figure (its sleeves are the "arm" channels). Raise (held: both arms up, head
	# back: every own move's tell), cast (held: arms wide, leaning in: a ring's chime, then the borrowed move's tell), the strike
	# (contact at once), the lock (held: it kneels, arms drooping: the opening), the topple and the roar.
	"zv_ready": [
		[0.5, {"sq": 0.03, "rise": 0.03, "head": -0.06, "stance": 0.2}, "io"],
		[1.0, {"sq": 0.0, "rise": 0.0, "head": -0.03, "stance": 0.2}, "io"]],
	"zv_raise": [
		[0.4, {"lean": -0.2, "rise": 0.14, "head": -0.5, "sq": 0.18, "stance": 0.3, "arm": -1.6, "off": -1.6}, "io"],
		[1.0, {"lean": -0.24, "rise": 0.16, "head": -0.55, "sq": 0.2, "stance": 0.3, "arm": -1.7, "off": -1.7}, "io"]],
	"zv_cast": [
		[0.4, {"lean": 0.12, "rise": 0.08, "head": -0.2, "sq": 0.1, "stance": 0.3, "arm": -1.0, "off": -1.0, "twist": 0.1}, "io"],
		[1.0, {"lean": 0.16, "rise": 0.1, "head": -0.25, "sq": 0.12, "stance": 0.3, "arm": -1.1, "off": -1.1, "twist": -0.1}, "io"]],
	"zv_strike": [
		[0.15, {"lean": 0.5, "rise": -0.08, "head": 0.3, "sq": -0.2, "stance": 0.4, "arm": 0.9, "off": 0.9}, "in"],
		[0.5, {"lean": 0.3, "head": 0.2, "sq": -0.1, "stance": 0.35, "arm": 0.5, "off": 0.5}, "io"],
		[1.0, {}, "io"]],
	"zv_lock": [
		[0.3, {"lean": 0.5, "rise": -0.3, "head": 0.45, "sq": -0.26, "stance": 0.45, "arm": 0.8, "off": 0.8}, "out"],
		[0.65, {"lean": 0.46, "rise": -0.28, "head": 0.4, "sq": -0.23, "stance": 0.45, "arm": 0.75, "off": 0.75, "twist": 0.05}, "io"],
		[1.0, {"lean": 0.5, "rise": -0.3, "head": 0.45, "sq": -0.26, "stance": 0.45, "arm": 0.8, "off": 0.8, "twist": -0.05}, "io"]],
	"zv_recover": [
		[0.6, {"lean": 0.1, "head": 0.05, "sq": 0.06, "stance": 0.3}, "io"],
		[1.0, {}, "io"]],
	"zv_topple": [
		[0.15, {"sq": -0.3, "lean": -0.25, "roll": 1.0, "rise": -0.25, "head": 0.4, "arm": -1.1, "off": 0.6, "stance": 0.5}, "out"],
		[0.85, {"sq": -0.28, "lean": -0.2, "roll": 1.05, "rise": -0.26, "head": 0.45, "arm": -1.3, "off": 0.8, "stance": 0.5}, "io"],
		[1.0, {}, "io"]],
	"zv_roar": [
		[0.25, {"lean": -0.45, "rise": 0.16, "head": -0.8, "sq": 0.25, "arm": -1.4, "off": -1.4, "stance": 0.4}, "out"],
		[0.8, {"lean": -0.4, "rise": 0.14, "head": -0.75, "sq": 0.22, "arm": -1.3, "off": -1.3, "stance": 0.4}, "io"],
		[1.0, {}, "io"]],

	# --- Solarch (step 329, R4-16): the Sun Royal. Flare (held: rears back, head high, mane thrown wide), the sweep (held: planted,
	# turning its shoulders with the beam), pant (held: the opening: head hanging, flanks heaving), crouch (held: belly low, drawn
	# back), the leap (thrown up and forward) and its landing (contact at once), glare (held: head thrown back, chest out),
	# the topple, the roar.
	"so_ready": [
		[0.5, {"sq": 0.03, "rise": 0.02, "head": -0.06, "stance": 0.25}, "io"],
		[1.0, {"sq": 0.0, "rise": 0.0, "head": -0.03, "stance": 0.25}, "io"]],
	"so_flare": [
		[0.4, {"lean": -0.35, "rise": 0.14, "head": -0.5, "sq": 0.2, "stance": 0.5, "arm": -0.7, "off": -0.7}, "io"],
		[1.0, {"lean": -0.42, "rise": 0.16, "head": -0.55, "sq": 0.24, "stance": 0.55, "arm": -0.8, "off": -0.8}, "io"]],
	"so_sweep": [
		[0.5, {"lean": -0.1, "stance": 0.6, "sq": -0.05, "twist": 0.4, "head": -0.3, "arm": -0.3, "off": -0.3}, "io"],
		[1.0, {"lean": -0.1, "stance": 0.6, "sq": -0.05, "twist": -0.4, "head": -0.3, "arm": -0.3, "off": -0.3}, "io"]],
	"so_pant": [
		[0.3, {"lean": 0.45, "rise": -0.16, "head": 0.45, "sq": -0.2, "stance": 0.5, "arm": 0.35, "off": 0.35}, "out"],
		[0.65, {"lean": 0.42, "rise": -0.14, "head": 0.4, "sq": -0.16, "stance": 0.5, "arm": 0.3, "off": 0.3, "twist": 0.06}, "io"],
		[1.0, {"lean": 0.45, "rise": -0.16, "head": 0.45, "sq": -0.2, "stance": 0.5, "arm": 0.35, "off": 0.35, "twist": -0.06}, "io"]],
	"so_crouch": [
		[0.4, {"lean": -0.3, "rise": -0.14, "head": -0.2, "sq": -0.28, "stance": 0.6, "arm": -1.1, "off": 0.25}, "io"],
		[1.0, {"lean": -0.38, "rise": -0.18, "head": -0.25, "sq": -0.34, "stance": 0.65, "arm": -1.3, "off": 0.3}, "io"]],
	"so_leap": [
		[0.3, {"lean": 0.55, "lunge": 0.6, "air": 0.6, "head": 0.3, "sq": 0.1, "stance": 0.6, "arm": -1.5, "off": -0.5}, "out"],
		[1.0, {"lean": 0.7, "lunge": 0.7, "air": 0.2, "head": 0.4, "sq": -0.15, "stance": 0.65, "arm": -0.9, "off": -0.6}, "in"]],
	"so_land": [
		[0.15, {"lean": 0.7, "lunge": 0.4, "rise": -0.25, "head": 0.4, "sq": -0.4, "stance": 0.65, "arm": 0.5, "off": 0.2}, "in"],
		[0.5, {"lean": 0.55, "lunge": 0.3, "rise": -0.18, "head": 0.3, "sq": -0.28, "stance": 0.6, "arm": 0.4, "off": 0.15}, "io"],
		[1.0, {}, "io"]],
	"so_glare": [
		[0.4, {"lean": -0.4, "rise": 0.18, "head": -0.7, "sq": 0.3, "stance": 0.5, "arm": -0.5, "off": -0.5}, "io"],
		[1.0, {"lean": -0.45, "rise": 0.2, "head": -0.8, "sq": 0.34, "stance": 0.55, "arm": -0.6, "off": -0.6}, "io"]],
	"so_recover": [
		[0.6, {"lean": 0.1, "head": 0.05, "sq": 0.06, "stance": 0.3}, "io"],
		[1.0, {}, "io"]],
	"so_topple": [
		[0.15, {"sq": -0.3, "lean": -0.25, "roll": 1.0, "rise": -0.25, "head": 0.4, "arm": -1.1, "off": 0.6, "stance": 0.5}, "out"],
		[0.85, {"sq": -0.28, "lean": -0.2, "roll": 1.05, "rise": -0.26, "head": 0.45, "arm": -1.3, "off": 0.8, "stance": 0.5}, "io"],
		[1.0, {}, "io"]],
	"so_roar": [
		[0.25, {"lean": -0.45, "rise": 0.16, "head": -0.8, "sq": 0.25, "arm": -0.9, "off": -0.9, "stance": 0.45}, "out"],
		[0.8, {"lean": -0.4, "rise": 0.14, "head": -0.75, "sq": 0.22, "arm": -0.8, "off": -0.8, "stance": 0.45}, "io"],
		[1.0, {}, "io"]],

	# --- Leechling (step 127): a small leech-slug. The coil (held) draws it back, the hop throws
	# it flat and long, clinging squashes it onto the host and drains pulse it; a shake jolts it,
	# and the fling tumbles it away.
	"lt_coil": [
		[0.4, {"sq": -0.3, "lean": -0.35, "rise": -0.06, "head": -0.2, "lunge": -0.15}, "io"],
		[1.0, {"sq": -0.38, "lean": -0.42, "rise": -0.08, "head": -0.25, "lunge": -0.18}, "io"]],
	"lt_hop": [
		[0.2, {"sq": 0.25, "lean": 0.5, "air": 0.55, "lunge": 0.4, "head": 0.3}, "out"],
		[0.7, {"sq": 0.1, "lean": 0.55, "air": 0.7, "lunge": 0.45, "head": 0.35}, "io"],
		[1.0, {"sq": -0.3, "lean": 0.3, "air": 0.0}, "in"]],
	"lt_cling": [
		[0.3, {"sq": -0.18, "lean": 0.7, "lunge": 0.2, "head": 0.4, "rise": -0.02}, "io"],
		[0.65, {"sq": -0.22, "lean": 0.72, "lunge": 0.22, "head": 0.45, "rise": -0.02}, "io"],
		[1.0, {"sq": -0.18, "lean": 0.7, "lunge": 0.2, "head": 0.4}, "io"]],
	"lt_drain": [
		[0.3, {"sq": 0.28, "lean": 0.7, "lunge": 0.2, "head": 0.5}, "out"],
		[1.0, {"sq": -0.18, "lean": 0.7, "lunge": 0.2, "head": 0.4}, "io"]],
	"lt_jolt": [
		[0.3, {"sq": 0.2, "lean": 0.4, "roll": 0.5, "head": 0.3, "twist": 0.4}, "out"],
		[1.0, {"sq": -0.18, "lean": 0.7, "lunge": 0.2, "head": 0.4}, "io"]],
	"lt_fling": [
		[0.15, {"sq": 0.3, "lean": 0.4, "air": 0.9, "roll": 0.5, "head": 0.3}, "out"],
		[0.8, {"sq": -0.1, "air": 0.2, "roll": 1.2, "tumble": TAU}, "linear"],
		[1.0, {"sq": -0.3, "air": 0.0, "roll": 0.2}, "in"]],

	# --- Rootstalker (step 128): a hunched root golem. The ready (held) draws both root arms back
	# and up; the rake swings the right arm down and across, the drag hauls both arms in low and
	# further out (the long recovery is the punish). It tears up out of the ground (its emerge,
	# arms flung up) and pulls itself back under (the sink: it folds forward and down).
	"rs_ready": [
		[0.4, {"arm": -2.0, "off": -1.4, "lean": -0.2, "head": -0.25, "sq": 0.08, "rise": 0.04, "twist": -0.25, "stance": 0.3}, "io"],
		[1.0, {"arm": -2.2, "off": -1.55, "lean": -0.24, "head": -0.3, "sq": 0.1, "rise": 0.05, "twist": -0.3, "stance": 0.32}, "io"]],
	"rs_rake": [
		[0.25, {"arm": 0.5, "off": -1.0, "lean": 0.4, "lunge": 0.3, "head": 0.25, "sq": -0.1, "twist": 0.4, "stance": 0.4}, "out"],
		[0.6, {"arm": 0.7, "off": -0.8, "lean": 0.35, "lunge": 0.28, "head": 0.2, "twist": 0.45, "stance": 0.38}, "out"],
		[1.0, {"arm": -0.6, "off": -0.6, "lean": 0.05, "head": -0.05, "twist": 0.1}, "io"]],
	"rs_drag": [
		[0.2, {"arm": -2.3, "off": -2.3, "lean": -0.25, "head": -0.3, "sq": 0.14, "rise": 0.06, "stance": 0.3}, "in"],
		[0.45, {"arm": 0.6, "off": 0.6, "lean": 0.55, "lunge": 0.45, "head": 0.35, "sq": -0.16, "stance": 0.5}, "out"],
		[0.75, {"arm": 0.4, "off": 0.4, "lean": 0.5, "lunge": 0.4, "head": 0.3, "sq": -0.12, "stance": 0.48}, "out"],
		[1.0, {}, "io"]],
	"rs_burst": [
		[0.25, {"sq": 0.28, "rise": 0.14, "lean": -0.3, "head": -0.45, "arm": -2.6, "off": -2.6, "stance": 0.3}, "out"],
		[0.6, {"sq": -0.1, "lean": 0.15, "head": 0.2, "arm": -0.8, "off": -0.8, "stance": 0.4}, "io"],
		[0.85, {"sq": 0.04, "lean": 0.05, "roll": 0.08}, "io"],
		[1.0, {}, "io"]],
	"rs_sink": [
		[0.3, {"sq": 0.1, "rise": 0.04, "lean": -0.15, "head": -0.25, "arm": -1.2, "off": -1.2}, "io"],
		[1.0, {"sq": -0.3, "lean": 0.5, "head": 0.5, "arm": 0.6, "off": 0.6, "stance": 0.4}, "in"]],

	# --- Step 222 (R3-07): the evolved experiments' own moves (copied from their parents and retimed;
	# --- an evolved kind plays its own keys through the profile's `moves`).
	# Voltoad (evolved Gloomtoad): the same frame, charged. The croak is its new held tell: the throat
	# sac swells and the head is thrown back while the red lines fill between its puddles.
	"vt_ready": [
		[0.4, {"arm": -2.4, "off": -1.2, "lean": -0.275, "sq": 0.1, "rise": 0.06, "head": -0.22, "stance": 0.25}, "io"],
		[1.0, {"arm": -2.6, "off": -1.3, "lean": -0.33, "sq": 0.12, "rise": 0.08, "head": -0.275, "stance": 0.28}, "io"]],
	"vt_swipe": [
		[0.25, {"arm": -0.6, "off": -0.6, "lean": 0.495, "sq": -0.12, "lunge": 0.44, "head": 0.22, "twist": 0.3, "stance": 0.35}, "out"],
		[0.6, {"arm": -0.4, "off": -0.5, "lean": 0.385, "lunge": 0.385, "twist": 0.25}, "out"],
		[1.0, {}, "io"]],
	"vt_crouch": [
		[0.4, {"sq": -0.34, "lean": 0.22, "rise": -0.14, "head": 0.275, "stance": 0.45, "arm": -0.5, "off": -0.5}, "io"],
		[1.0, {"sq": -0.42, "lean": 0.264, "rise": -0.18, "head": 0.33, "stance": 0.5, "arm": -0.55, "off": -0.55}, "io"]],
	"vt_leap": [
		[0.15, {"sq": 0.22, "lean": -0.275, "air": 0.8, "head": -0.275, "arm": -1.6, "off": -1.6, "stance": 0.2}, "out"],
		[0.6, {"sq": 0.12, "lean": 0.11, "air": 1.2, "head": 0.11, "arm": -1.0, "off": -1.0}, "io"],
		[0.88, {"sq": -0.2, "lean": 0.605, "air": 0.0, "head": 0.33, "arm": -0.4, "off": -0.4, "stance": 0.4}, "in"],
		[1.0, {"sq": -0.45, "lean": 0.77, "rise": -0.2, "stance": 0.5}, "out"]],
	"vt_flop": [
		[0.15, {"sq": -0.5, "lean": 0.825, "rise": -0.22, "head": 0.33, "stance": 0.55, "arm": 0.2, "off": 0.2}, "out"],
		[0.7, {"sq": -0.46, "lean": 0.77, "rise": -0.2, "head": 0.385, "stance": 0.5, "arm": 0.1, "off": 0.1}, "io"],
		[1.0, {"sq": -0.1, "lean": 0.22}, "io"]],
	"vt_aim": [
		[0.4, {"lean": -0.33, "rise": 0.1, "head": -0.605, "sq": 0.12, "arm": -0.3, "off": -0.3, "stance": 0.3}, "io"],
		[1.0, {"lean": -0.374, "rise": 0.12, "head": -0.66, "sq": 0.14, "arm": -0.32, "off": -0.32, "stance": 0.32}, "io"]],
	"vt_tongue": [
		[0.2, {"lean": 0.55, "lunge": 0.44, "head": 0.605, "sq": -0.12, "stance": 0.4, "arm": -0.4, "off": -0.4}, "out"],
		[0.8, {"lean": 0.605, "lunge": 0.495, "head": 0.66, "sq": -0.14, "stance": 0.42}, "io"],
		[1.0, {}, "io"]],
	"vt_slam": [
		[0.35, {"arm": -2.8, "off": -2.8, "lean": -0.33, "sq": 0.14, "rise": 0.1, "head": -0.33, "stance": 0.25}, "io"],
		[0.7, {"arm": 0.2, "off": 0.2, "lean": 0.66, "sq": -0.22, "rise": -0.06, "lunge": 0.44, "head": 0.33, "stance": 0.45}, "out"],
		[1.0, {"arm": 0.1, "off": 0.1, "lean": 0.495, "lunge": 0.33}, "io"]],
	"vt_croak": [
		[0.4, {"lean": -0.45, "rise": 0.16, "head": -0.8, "sq": 0.2, "arm": -1.0, "off": -1.0, "stance": 0.35}, "io"],
		[1.0, {"lean": -0.5, "rise": 0.2, "head": -0.9, "sq": 0.26, "arm": -1.2, "off": -1.2, "stance": 0.38}, "io"]],
	# Splicerling (evolved Leechling): a spliced leech. The coil is deeper (it is charging), the drain pulses harder.
	"sl_coil": [
		[0.4, {"sq": -0.3, "lean": -0.392, "rise": -0.06, "head": -0.224, "lunge": -0.168}, "io"],
		[1.0, {"sq": -0.38, "lean": -0.47, "rise": -0.08, "head": -0.28, "lunge": -0.202}, "io"]],
	"sl_hop": [
		[0.2, {"sq": 0.25, "lean": 0.56, "air": 0.55, "lunge": 0.448, "head": 0.336}, "out"],
		[0.7, {"sq": 0.1, "lean": 0.616, "air": 0.7, "lunge": 0.504, "head": 0.392}, "io"],
		[1.0, {"sq": -0.3, "lean": 0.336, "air": 0.0}, "in"]],
	"sl_cling": [
		[0.3, {"sq": -0.18, "lean": 0.784, "lunge": 0.224, "head": 0.448, "rise": -0.02}, "io"],
		[0.65, {"sq": -0.22, "lean": 0.806, "lunge": 0.246, "head": 0.504, "rise": -0.02}, "io"],
		[1.0, {"sq": -0.18, "lean": 0.784, "lunge": 0.224, "head": 0.448}, "io"]],
	"sl_drain": [
		[0.3, {"sq": 0.28, "lean": 0.784, "lunge": 0.224, "head": 0.56}, "out"],
		[1.0, {"sq": -0.18, "lean": 0.784, "lunge": 0.224, "head": 0.448}, "io"]],
	"sl_jolt": [
		[0.3, {"sq": 0.2, "lean": 0.448, "roll": 0.5, "head": 0.336, "twist": 0.4}, "out"],
		[1.0, {"sq": -0.18, "lean": 0.784, "lunge": 0.224, "head": 0.448}, "io"]],
	"sl_fling": [
		[0.15, {"sq": 0.3, "lean": 0.448, "air": 0.9, "roll": 0.5, "head": 0.336}, "out"],
		[0.8, {"sq": -0.1, "air": 0.2, "roll": 1.2, "tumble": TAU}, "linear"],
		[1.0, {"sq": -0.3, "air": 0.0, "roll": 0.2}, "in"]],
	# Cablestalker (evolved Rootstalker): cable arms. The rake is shorter and quicker, the drag hauls harder.
	"cs_ready": [
		[0.4, {"arm": -2.0, "off": -1.4, "lean": -0.22, "head": -0.275, "sq": 0.08, "rise": 0.04, "twist": -0.25, "stance": 0.3}, "io"],
		[1.0, {"arm": -2.2, "off": -1.55, "lean": -0.264, "head": -0.33, "sq": 0.1, "rise": 0.05, "twist": -0.3, "stance": 0.32}, "io"]],
	"cs_rake": [
		[0.25, {"arm": 0.5, "off": -1.0, "lean": 0.44, "lunge": 0.33, "head": 0.275, "sq": -0.1, "twist": 0.4, "stance": 0.4}, "out"],
		[0.6, {"arm": 0.7, "off": -0.8, "lean": 0.385, "lunge": 0.308, "head": 0.22, "twist": 0.45, "stance": 0.38}, "out"],
		[1.0, {"arm": -0.6, "off": -0.6, "lean": 0.055, "head": -0.055, "twist": 0.1}, "io"]],
	"cs_drag": [
		[0.2, {"arm": -2.3, "off": -2.3, "lean": -0.275, "head": -0.33, "sq": 0.14, "rise": 0.06, "stance": 0.3}, "in"],
		[0.45, {"arm": 0.6, "off": 0.6, "lean": 0.605, "lunge": 0.495, "head": 0.385, "sq": -0.16, "stance": 0.5}, "out"],
		[0.75, {"arm": 0.4, "off": 0.4, "lean": 0.55, "lunge": 0.44, "head": 0.33, "sq": -0.12, "stance": 0.48}, "out"],
		[1.0, {}, "io"]],
	"cs_burst": [
		[0.25, {"sq": 0.28, "rise": 0.14, "lean": -0.33, "head": -0.495, "arm": -2.6, "off": -2.6, "stance": 0.3}, "out"],
		[0.6, {"sq": -0.1, "lean": 0.165, "head": 0.22, "arm": -0.8, "off": -0.8, "stance": 0.4}, "io"],
		[0.85, {"sq": 0.04, "lean": 0.055, "roll": 0.08}, "io"],
		[1.0, {}, "io"]],
	"cs_sink": [
		[0.3, {"sq": 0.1, "rise": 0.04, "lean": -0.165, "head": -0.275, "arm": -1.2, "off": -1.2}, "io"],
		[1.0, {"sq": -0.3, "lean": 0.55, "head": 0.55, "arm": 0.6, "off": 0.6, "stance": 0.4}, "in"]],

	# --- Thornwarden (step 149): a rooted giant. Its maul-arm hauled up over the shoulder (the
	# readable cock), a heavy downward smash; both root-hands driven into the floor for the thorn
	# lines (held) and ripped up as they burst; a stamp that sends the ring; heaving its roots free
	# (held, leaning back), the bowed charge, and stuck to the knees, arms flailing (held).
	"tw_ready": [
		[0.4, {"arm": -2.6, "arm_yaw": -0.4, "off": -0.6, "lean": -0.25, "sq": -0.1, "twist": -0.3, "head": 0.15, "stance": 0.3}, "io"],
		[1.0, {"arm": -2.75, "arm_yaw": -0.45, "off": -0.7, "lean": -0.3, "sq": -0.13, "twist": -0.34, "head": 0.18, "stance": 0.32}, "io"]],
	"tw_smash": [
		[0.3, {"arm": -0.2, "arm_yaw": 0.3, "off": -0.3, "lean": 0.55, "sq": 0.16, "lunge": 0.35, "twist": 0.25, "head": 0.2, "stance": 0.4}, "in"],
		[0.55, {"arm": -0.1, "arm_yaw": 0.3, "off": -0.2, "lean": 0.5, "sq": 0.1, "lunge": 0.35, "twist": 0.2, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],
	"tw_root": [
		[0.35, {"arm": -0.9, "off": -0.9, "lean": 0.55, "sq": 0.2, "lunge": 0.15, "head": 0.25, "stance": 0.5}, "io"],
		[1.0, {"arm": -0.8, "off": -0.8, "lean": 0.6, "sq": 0.24, "lunge": 0.17, "head": 0.3, "stance": 0.52}, "io"]],
	"tw_rip": [
		[0.25, {"arm": -2.4, "off": -2.4, "lean": -0.3, "sq": -0.15, "rise": 0.06, "head": -0.3, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],
	"tw_stamp": [
		[0.4, {"arm": -1.6, "off": -1.6, "arm_yaw": -1.0, "rise": 0.12, "lean": -0.15, "sq": -0.12, "head": -0.15, "stance": 0.2}, "io"],
		[1.0, {"arm": -1.7, "off": -1.7, "arm_yaw": -1.1, "rise": 0.14, "lean": -0.18, "sq": -0.14, "head": -0.18, "stance": 0.22}, "io"]],
	"tw_heave": [
		[0.35, {"arm": -2.2, "off": -2.2, "lean": -0.4, "sq": -0.18, "rise": 0.08, "head": -0.35, "stance": 0.45, "twist": 0.1}, "io"],
		[1.0, {"arm": -2.3, "off": -2.3, "lean": -0.45, "sq": -0.2, "rise": 0.1, "head": -0.38, "stance": 0.47, "twist": -0.1}, "io"]],
	"tw_charge": [
		[0.1, {"arm": -0.6, "off": -0.6, "lean": 0.6, "lunge": 0.3, "head": 0.3, "stance": 0.35}, "out"],
		[0.9, {"arm": -0.7, "off": -0.7, "lean": 0.6, "lunge": 0.3, "head": 0.3, "stance": 0.35}, "linear"],
		[1.0, {"lean": 0.3}, "io"]],
	"tw_stuck": [
		[0.2, {"sq": 0.3, "rise": -0.35, "lean": 0.35, "arm": -1.8, "off": -0.4, "head": 0.4, "stance": 0.6}, "out"],
		[1.0, {"sq": 0.32, "rise": -0.37, "lean": 0.3, "arm": -0.6, "off": -1.9, "head": 0.35, "stance": 0.6}, "io"]],
	"tw_block": [   # hunches behind its bark: shoulders in, head down, a half-turn of the plated side
		[0.25, {"lean": 0.18, "sq": -0.12, "twist": 0.35, "head": -0.3, "arm": -0.5, "off": -0.5, "stance": 0.15}, "out"],
		[1.0, {}, "io"]],

	# --- Patient Nine (step 246): a long-limbed grafted hopper. Its claw cocked high and wide (held), a
	# raking swipe; a deep coil before every leap (held: the dive and each pounce), the leap itself, a
	# burst out of the tank mouth; stuck half out of the tank, flailing (held); hunched over the tank,
	# head down, gulping in slow heaves (held); toppled on its side, legs kicking.
	"pn_ready": [
		[0.4, {"arm": -2.4, "arm_yaw": -0.6, "off": -1.0, "lean": -0.2, "sq": -0.12, "twist": -0.35, "head": 0.1, "stance": 0.3}, "io"],
		[1.0, {"arm": -2.55, "arm_yaw": -0.65, "off": -1.1, "lean": -0.24, "sq": -0.15, "twist": -0.4, "head": 0.12, "stance": 0.32}, "io"]],
	"pn_swipe": [
		[0.22, {"arm": -0.6, "arm_yaw": 0.5, "off": -0.4, "lean": 0.45, "sq": 0.12, "lunge": 0.45, "twist": 0.35, "head": 0.2, "stance": 0.4}, "in"],
		[0.5, {"arm": -0.4, "arm_yaw": 0.45, "off": -0.3, "lean": 0.35, "lunge": 0.4, "twist": 0.25, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],
	"pn_crouch": [
		[0.35, {"sq": -0.3, "lean": 0.3, "rise": -0.08, "head": 0.2, "lunge": -0.15, "arm": -0.5, "off": -0.5, "stance": 0.4}, "io"],
		[1.0, {"sq": -0.34, "lean": 0.34, "rise": -0.1, "head": 0.24, "lunge": -0.18, "arm": -0.6, "off": -0.6, "stance": 0.42}, "io"]],
	"pn_leap": [
		[0.15, {"sq": 0.22, "lean": -0.2, "air": 0.5, "head": -0.15, "arm": -2.0, "off": -2.0}, "out"],
		[0.7, {"sq": 0.12, "lean": 0.35, "air": 0.6, "head": 0.2, "arm": -2.3, "off": -2.3}, "io"],
		[0.9, {"sq": -0.25, "lean": 0.3, "air": 0.0, "arm": -0.5, "off": -0.5}, "in"],
		[1.0, {"sq": -0.1}, "out"]],
	"pn_burst": [
		[0.2, {"sq": 0.25, "lean": 0.6, "lunge": 0.6, "air": 0.3, "head": 0.35, "arm": -1.6, "off": -1.6, "stance": 0.5}, "out"],
		[0.6, {"sq": -0.15, "lean": 0.35, "lunge": 0.4, "air": 0.0, "arm": -0.7, "off": -0.7}, "in"],
		[1.0, {}, "io"]],
	"pn_stuck": [
		[0.2, {"sq": 0.25, "rise": -0.4, "lean": 0.4, "arm": -2.0, "off": -0.5, "head": 0.45, "stance": 0.6}, "out"],
		[0.6, {"sq": 0.28, "rise": -0.42, "lean": 0.32, "arm": -0.5, "off": -2.0, "head": 0.3, "stance": 0.6}, "io"],
		[1.0, {"sq": 0.27, "rise": -0.41, "lean": 0.38, "arm": -1.9, "off": -0.6, "head": 0.42, "stance": 0.6}, "io"]],
	"pn_gulp": [
		[0.3, {"lean": 0.55, "sq": -0.18, "head": 0.55, "rise": -0.05, "arm": -1.2, "off": -1.2, "stance": 0.35}, "io"],
		[0.6, {"lean": 0.6, "sq": -0.08, "head": 0.4, "rise": -0.02, "arm": -1.3, "off": -1.3, "stance": 0.35}, "io"],
		[1.0, {"lean": 0.55, "sq": -0.2, "head": 0.58, "rise": -0.06, "arm": -1.2, "off": -1.2, "stance": 0.35}, "io"]],
	"pn_topple": [
		[0.2, {"roll": 0.9, "rise": -0.35, "sq": 0.2, "head": -0.3, "arm": -1.0, "off": 0.6}, "out"],
		[0.8, {"roll": 0.95, "rise": -0.38, "sq": 0.18, "head": -0.25, "arm": -0.3, "off": 1.0}, "io"],
		[1.0, {}, "io"]],

	# --- Step 311 (PLAN-region4 R4-06): Ascended batch 1, each its parent's moves retimed and reshaped.
	# Cloudmaw (evolved Siltmaw): longer and lighter, it rises high on its cloud collar before it bites (the held
	# gape), and its breach throws the whole head up and back before it settles.
	"cm_gape": [
		[0.35, {"lean": -0.17, "head": -0.55, "sq": 0.1, "rise": 0.12, "arm": -0.8, "off": -0.8}, "io"],
		[1.0, {"lean": -0.19, "head": -0.6, "sq": 0.12, "rise": 0.14, "arm": -0.9, "off": -0.9}, "io"]],
	"cm_bite": [
		[0.25, {"lean": 0.28, "lunge": 0.25, "head": 0.58, "sq": 0.1, "rise": 0.06, "arm": 0.35, "off": 0.35}, "out"],
		[0.55, {"lean": 0.22, "lunge": 0.2, "head": 0.42, "sq": 0.03, "arm": 0.2, "off": 0.2}, "out"],
		[1.0, {"lean": -0.08, "head": -0.22, "sq": 0.06, "arm": -0.4, "off": -0.4}, "io"]],
	"cm_snap": [
		[0.2, {"lean": -0.14, "head": -0.45, "sq": 0.18, "twist": -0.3, "rise": 0.1, "arm": -1.0, "off": -1.0}, "in"],
		[0.45, {"lean": 0.4, "lunge": 0.34, "head": 0.8, "sq": -0.1, "twist": 0.34, "roll": 0.14, "arm": 0.55, "off": 0.55}, "out"],
		[0.7, {"lean": 0.34, "lunge": 0.3, "head": 0.7, "sq": -0.12, "twist": 0.28, "roll": 0.1}, "out"],
		[1.0, {}, "io"]],
	"cm_burst": [
		[0.25, {"sq": 0.3, "rise": 0.3, "lean": -0.2, "head": -0.7, "arm": -1.8, "off": -1.8}, "out"],
		[0.55, {"sq": -0.14, "rise": 0.16, "lean": 0.1, "head": 0.3, "arm": -0.5, "off": -0.5}, "io"],
		[0.8, {"sq": 0.04, "roll": 0.12, "head": -0.05}, "io"],
		[1.0, {}, "io"]],
	"cm_sink": [
		[0.3, {"sq": 0.1, "rise": 0.12, "lean": -0.08, "head": -0.35, "arm": -0.5, "off": -0.5}, "io"],
		[1.0, {"sq": -0.34, "lean": 0.17, "head": 0.7, "arm": 0.7, "off": 0.7}, "in"]],

	# Starshell Sentinel (evolved Brinecrab): the claw is lifted higher and the body sits lower behind the shell. When
	# the Starhook tears the shell off (sh_torn, held) it rocks back with the claw thrown wide and its shoulders bare.
	"sh_ready": [
		[0.35, {"off": -1.4, "off_yaw": -0.55, "twist": 0.2, "lean": -0.1, "sq": 0.1, "stance": 0.2}, "io"],
		[1.0, {"off": -1.55, "off_yaw": -0.6, "twist": 0.24, "lean": -0.12, "sq": 0.12, "stance": 0.22}, "io"]],
	"sh_snip": [
		[0.3, {"off": 0.3, "off_yaw": 0.5, "twist": -0.28, "lean": 0.18, "lunge": 0.24, "sq": -0.06, "stance": 0.24}, "out"],
		[0.55, {"off": 0.18, "off_yaw": 0.4, "twist": -0.22, "lean": 0.14, "lunge": 0.2, "stance": 0.24}, "out"],
		[1.0, {}, "io"]],
	"sh_block": [
		[0.25, {"arm": -0.4, "lean": -0.14, "lunge": -0.1, "sq": -0.06, "roll": 0.04}, "out"],
		[1.0, {}, "io"]],
	"sh_slam": [
		[0.3, {"arm": -0.9, "arm_yaw": -0.22, "lean": -0.25, "rise": 0.12, "sq": 0.14, "twist": -0.16, "head": -0.16, "stance": 0.28}, "io"],
		[0.62, {"arm": -1.05, "arm_yaw": -0.28, "lean": -0.3, "rise": 0.14, "sq": 0.16, "twist": -0.2, "head": -0.2, "stance": 0.3}, "io"],
		[0.7, {"arm": 0.9, "arm_yaw": 0.05, "lean": 0.32, "rise": -0.09, "sq": -0.2, "lunge": 0.32, "twist": 0.08, "head": 0.16, "stance": 0.38}, "out"],
		[1.0, {"arm": 0.75, "lean": 0.28, "rise": -0.07, "sq": -0.14, "lunge": 0.3, "head": 0.13, "stance": 0.38}, "out"]],
	"sh_stuck": [
		[0.0, {"arm": 0.75, "lean": 0.28, "rise": -0.07, "sq": -0.14, "lunge": 0.3, "head": 0.13, "stance": 0.38}, "io"],
		[0.3, {"arm": 0.62, "lean": 0.2, "rise": -0.04, "sq": -0.07, "lunge": 0.24, "roll": 0.09, "stance": 0.38}, "io"],
		[0.55, {"arm": 0.76, "lean": 0.29, "rise": -0.07, "sq": -0.15, "lunge": 0.3, "roll": -0.05, "stance": 0.38}, "io"],
		[0.8, {"arm": -0.55, "lean": -0.16, "rise": 0.05, "sq": 0.1, "lunge": -0.05, "stance": 0.26}, "out"],
		[1.0, {}, "io"]],
	"sh_crouch": [
		[0.4, {"sq": 0.22, "rise": -0.09, "arm": -0.65, "arm_yaw": -0.32, "off": -1.1, "lean": -0.11, "stance": 0.32}, "io"],
		[1.0, {"sq": 0.28, "rise": -0.11, "arm": -0.75, "arm_yaw": -0.38, "off": -1.2, "lean": -0.13, "stance": 0.36}, "io"]],
	"sh_scuttle": [
		[0.3, {"roll": 0.22, "sq": 0.1, "stance": 0.38, "arm": -0.45, "off": -0.65}, "out"],
		[1.0, {"roll": 0.22, "sq": 0.1, "stance": 0.38, "arm": -0.45, "off": -0.65}, "io"]],
	"sh_sweep": [
		[0.3, {"arm": -1.0, "arm_yaw": -1.0, "twist": -0.5, "lean": -0.16, "sq": 0.13, "stance": 0.32}, "io"],
		[0.55, {"arm": 0.22, "arm_yaw": 1.1, "twist": 0.55, "lean": 0.24, "lunge": 0.22, "sq": -0.11, "stance": 0.38}, "out"],
		[1.0, {"arm": 0.16, "arm_yaw": 1.0, "twist": 0.5, "lean": 0.2, "lunge": 0.2, "stance": 0.38}, "out"]],
	"sh_swept": [
		[0.0, {"arm": 0.16, "arm_yaw": 1.0, "twist": 0.5, "lean": 0.2, "lunge": 0.2, "stance": 0.38}, "io"],
		[0.5, {"arm": 0.1, "arm_yaw": 0.9, "twist": 0.44, "lean": 0.16, "lunge": 0.16, "roll": 0.07, "stance": 0.36}, "io"],
		[0.85, {"arm": -0.32, "arm_yaw": 0.22, "twist": 0.1, "lean": -0.05, "stance": 0.26}, "out"],
		[1.0, {}, "io"]],
	"sh_torn": [
		[0.25, {"lean": -0.34, "rise": 0.12, "sq": 0.18, "head": -0.35, "arm": -1.1, "arm_yaw": -0.6, "off": -1.0, "twist": 0.2}, "out"],
		[0.6, {"lean": -0.26, "rise": 0.06, "sq": 0.1, "head": -0.25, "arm": -0.8, "arm_yaw": -0.5, "off": -0.7, "roll": 0.06}, "io"],
		[1.0, {"lean": -0.2, "rise": 0.04, "sq": 0.08, "head": -0.2, "arm": -0.6, "arm_yaw": -0.4, "off": -0.5}, "io"]],

	# Skyrake (evolved Gullrake): it climbs higher before it marks its line (the held rear), dives flatter and faster
	# with the talons forward, and lands in a deeper crouch (the punish).
	"sk_rear": [
		[0.4, {"lean": -0.48, "rise": 0.5, "head": -0.4, "sq": 0.16, "arm": -1.1, "off": -1.1, "wing": 0.7, "sweep": -0.1}, "io"],
		[1.0, {"lean": -0.52, "rise": 0.55, "head": -0.45, "sq": 0.18, "arm": -1.2, "off": -1.2, "wing": 0.8, "sweep": -0.15}, "io"]],
	"sk_rake": [
		[0.15, {"lean": 0.34, "rise": -0.7, "sq": 0.22, "head": 0.18, "lunge": 0.18, "arm": -1.3, "off": -1.3, "wing": 0.35, "sweep": -0.6}, "out"],
		[0.85, {"lean": 0.32, "rise": -0.74, "sq": 0.2, "head": 0.15, "lunge": 0.12, "arm": -1.4, "off": -1.4, "wing": 0.3, "sweep": -0.6}, "linear"],
		[1.0, {"lean": 0.12, "rise": -0.78, "sq": -0.1, "shut": 0.8, "tail": 0.9}, "io"]],
	"sk_land": [
		[0.0, {"lean": 0.12, "rise": -0.78, "sq": -0.1, "shut": 0.8, "tail": 0.9}, "io"],
		[0.6, {"lean": 0.12, "rise": -0.84, "sq": -0.18, "head": 0.28, "roll": 0.07, "shut": 1.0, "tail": 1.0}, "io"],
		[1.0, {}, "in"]],

	# --- Step 304 (PLAN-region4 R4-07): Ascended batch 2, each its parent's moves retimed and reshaped, with its new move.
	# Aurorawing (evolved Sporewing): lighter and quicker, a clean glide where the Sporewing lurched. The spit snaps (no
	# sway); the dive is a straight lance with a small roll; to draw its curtains it climbs, spreads its wings and sweeps
	# them in a slow arc (au_draw, held), then folds.

	"au_spit": [
		[0.3, {"lean": -0.25, "head": -0.4, "rise": 0.06, "twist": 0.15, "sq": 0.08}, "io"],
		[0.45, {"lean": 0.25, "head": 0.38, "lunge": 0.15, "twist": -0.12, "sq": -0.06}, "out"],
		[1.0, {}, "io"]],

	"au_rear": [
		[0.4, {"lean": -0.45, "rise": 0.286, "head": -0.25, "sq": 0.16, "roll": 0.032, "wing": 0.75, "sweep": -0.15}, "io"],
		[0.7, {"lean": -0.48, "rise": 0.308, "head": -0.28, "sq": 0.18, "roll": -0.032, "wing": 0.8, "sweep": -0.15}, "io"],
		[1.0, {"lean": -0.5, "rise": 0.33, "head": -0.3, "sq": 0.2, "roll": 0, "wing": 0.85, "sweep": -0.2}, "io"]],

	"au_feint": [
		[0.2, {"lean": -0.45, "rise": 0.26, "head": -0.25, "sq": 0.16, "roll": 0.032, "wing": 0.75, "sweep": -0.15}, "io"],
		[0.42, {"lean": -0.1, "rise": 0.08, "head": -0.05, "sq": -0.06, "roll": -0.02, "wing": 0.1, "sweep": 0}, "io"],
		[0.62, {"lean": -0.48, "rise": 0.28, "head": -0.28, "sq": 0.18, "roll": 0.032, "wing": 0.8, "sweep": -0.15}, "io"],
		[1.0, {"lean": -0.52, "rise": 0.31, "head": -0.31, "sq": 0.2, "roll": -0.016, "wing": 0.85, "sweep": -0.2}, "io"]],

	"au_dive": [
		[0.15, {"lean": 0.88, "sq": 0.18, "rise": -0.26, "head": 0.2, "roll": 0.063, "wing": 0.1, "sweep": -0.75}, "out"],
		[0.4, {"lean": 0.858, "sq": 0.16, "rise": -0.28, "head": 0.18, "roll": -0.063, "wing": 0.1, "sweep": -0.75}, "io"],
		[0.65, {"lean": 0.858, "sq": 0.16, "rise": -0.28, "head": 0.18, "roll": 0.063, "wing": 0.1, "sweep": -0.75}, "io"],
		[0.88, {"lean": 0.825, "sq": 0.15, "rise": -0.27, "head": 0.18, "roll": -0.042, "wing": 0.1, "sweep": -0.75}, "io"],
		[1.0, {}, "io"]],
	"au_draw": [
		[0.2, {"rise": 0.5, "lean": -0.25, "sq": 0.12, "head": -0.25, "roll": -0.35}, "io"],
		[0.5, {"rise": 0.55, "lean": -0.2, "sq": 0.16, "head": -0.15, "roll": 0.4}, "io"],
		[0.75, {"rise": 0.55, "lean": -0.2, "sq": 0.16, "head": -0.15, "roll": -0.4}, "io"],
		[0.9, {"rise": 0.5, "lean": -0.15, "sq": 0.1, "head": -0.1, "roll": 0.0}, "io"],
		[1.0, {}, "io"]],

	# Zenith Marshal (evolved Bogmarshal): upright where the Bogmarshal sank into the mud, a ceremonial staff, lean and sink
	# trimmed to 70-80%, the order and horn lifted higher (the banner is the move).

	"zm_ready": [
		[0.35, {"twist": -0.55, "arm": -0.9, "arm_yaw": -1.1, "lean": -0.108, "sq": -0.088, "stance": 0.315, "head": -0.1}, "io"],
		[1.0, {"twist": -0.6, "arm": -0.95, "arm_yaw": -1.2, "lean": -0.126, "sq": -0.104, "stance": 0.333, "head": -0.12}, "io"]],

	"zm_sweep": [
		[0.3, {"twist": 0.75, "arm": -0.7, "arm_yaw": 1.1, "lean": 0.162, "lunge": 0.18, "sq": 0.12, "stance": 0.36, "staff": -2.0}, "out"],
		[0.6, {"twist": 0.9, "arm": -0.6, "arm_yaw": 1.4, "lean": 0.126, "lunge": 0.15, "stance": 0.315, "staff": -1.9}, "out"],
		[1.0, {"twist": 0.45, "arm": -0.7, "arm_yaw": 1.0, "lean": 0.054, "stance": 0.27, "staff": -0.8}, "io"]],

	"zm_sweep2": [
		[0.3, {"twist": -0.75, "arm": -0.7, "arm_yaw": -1.1, "lean": 0.162, "lunge": 0.2, "sq": 0.12, "stance": 0.36, "staff": -2.0}, "out"],
		[0.6, {"twist": -0.9, "arm": -0.6, "arm_yaw": -1.3, "lean": 0.126, "lunge": 0.16, "stance": 0.315, "staff": -1.9}, "out"],
		[1.0, {"twist": -0.2, "arm": -0.7, "lean": -0.072, "lunge": -0.06, "sq": -0.072, "stance": 0.315}, "io"]],

	"zm_thrust": [
		[0.2, {"lean": -0.162, "lunge": -0.12, "arm": -0.6, "sq": -0.096, "twist": 0.2, "staff": -2.0}, "in"],
		[0.35, {"lean": 0.252, "lunge": 0.32, "arm": -1.45, "sq": 0.168, "twist": -0.1, "stance": 0.405, "staff": -2.9}, "out"],
		[0.6, {"lean": 0.216, "lunge": 0.3, "arm": -1.4, "sq": 0.088, "stance": 0.405, "staff": -2.85}, "out"],
		[1.0, {}, "io"]],

	"zm_order": [
		[0.35, {"arm": 0.55, "rise": 0.14, "head": -0.32, "lean": -0.144, "sq": 0.136, "off": 0.35, "stance": 0.27, "twist": 0.12}, "io"],
		[1.0, {"arm": 0.6, "rise": 0.168, "head": -0.36, "lean": -0.162, "sq": 0.152, "off": 0.4, "stance": 0.288, "twist": 0.14}, "io"]],

	"zm_throw": [
		[0.4, {"off": 0.9, "off_yaw": 0.6, "twist": 0.5, "lean": -0.198, "sq": -0.072, "stance": 0.315}, "in"],
		[0.55, {"off": -2.2, "off_yaw": -0.3, "twist": -0.45, "lean": 0.216, "lunge": 0.18, "sq": 0.12, "stance": 0.36}, "out"],
		[0.75, {"off": -1.6, "twist": -0.5, "lean": 0.18, "lunge": 0.15, "stance": 0.315}, "out"],
		[1.0, {}, "io"]],

	"zm_horn": [
		[0.35, {"off": -1.75, "off_yaw": -0.9, "head": -0.45, "lean": -0.27, "rise": 0.112, "sq": 0.136, "arm": 0.3}, "io"],
		[1.0, {"off": -1.8, "off_yaw": -0.95, "head": -0.5, "lean": -0.306, "rise": 0.14, "sq": 0.16, "arm": 0.35}, "io"]],

	"zm_burrow": [
		[0.35, {"arm": 0.7, "rise": 0.196, "head": -0.3, "lean": -0.165, "sq": 0.08, "off": 0.45, "stance": 0.288, "twist": 0.1}, "io"],
		[0.55, {"arm": 0.75, "rise": 0.224, "head": -0.34, "lean": -0.195, "sq": 0.096, "off": 0.5, "stance": 0.306, "twist": -0.1}, "io"],
		[0.75, {"arm": 0.72, "rise": 0.224, "head": -0.34, "lean": -0.195, "sq": 0.096, "off": 0.5, "stance": 0.306, "twist": 0.1}, "io"],
		[1.0, {"arm": 0.78, "rise": 0.252, "head": -0.36, "lean": -0.21, "sq": 0.112, "off": 0.52, "stance": 0.324, "twist": -0.08}, "io"]],

	"zm_slam": [
		[0.3, {"arm": -1.5, "rise": -0.06, "head": 0.3, "lean": 0.3, "lunge": 0.25, "sq": 0.2, "off": -0.6, "stance": 0.36}, "out"],
		[0.6, {"arm": -1.45, "head": 0.2, "lean": 0.255, "lunge": 0.2, "sq": 0.16, "stance": 0.342}, "io"],
		[1.0, {}, "io"]],

	# Starmote (evolved Splicerling): a tight, bright mote. The coil is shallower and the hop higher; the flare (tm_flare, held)
	# swells it round and rigid as the red ring fills.

	"tm_coil": [
		[0.4, {"sq": -0.24, "lean": -0.353, "rise": -0.06, "head": -0.224, "lunge": -0.168}, "io"],
		[1.0, {"sq": -0.304, "lean": -0.423, "rise": -0.08, "head": -0.28, "lunge": -0.202}, "io"]],

	"tm_hop": [
		[0.2, {"sq": 0.2, "lean": 0.504, "air": 0.66, "lunge": 0.448, "head": 0.336}, "out"],
		[0.7, {"sq": 0.08, "lean": 0.554, "air": 0.84, "lunge": 0.504, "head": 0.392}, "io"],
		[1.0, {"sq": -0.24, "lean": 0.302, "air": 0}, "in"]],

	"tm_cling": [
		[0.3, {"sq": -0.144, "lean": 0.706, "lunge": 0.224, "head": 0.448, "rise": -0.02}, "io"],
		[0.65, {"sq": -0.176, "lean": 0.725, "lunge": 0.246, "head": 0.504, "rise": -0.02}, "io"],
		[1.0, {"sq": -0.144, "lean": 0.706, "lunge": 0.224, "head": 0.448}, "io"]],

	"tm_drain": [
		[0.3, {"sq": 0.224, "lean": 0.706, "lunge": 0.224, "head": 0.56}, "out"],
		[1.0, {"sq": -0.144, "lean": 0.706, "lunge": 0.224, "head": 0.448}, "io"]],

	"tm_jolt": [
		[0.3, {"sq": 0.16, "lean": 0.403, "roll": 0.5, "head": 0.336, "twist": 0.4}, "out"],
		[1.0, {"sq": -0.144, "lean": 0.706, "lunge": 0.224, "head": 0.448}, "io"]],

	"tm_fling": [
		[0.15, {"sq": 0.24, "lean": 0.403, "air": 0.9, "roll": 0.5, "head": 0.336}, "out"],
		[0.8, {"sq": -0.08, "air": 0.2, "roll": 1.2, "tumble": TAU}, "linear"],
		[1.0, {"sq": -0.24, "air": 0.0, "roll": 0.2}, "in"]],
	"tm_flare": [
		[0.4, {"sq": 0.35, "rise": 0.12, "lean": -0.1, "head": 0.1, "lunge": -0.05}, "io"],
		[1.0, {"sq": 0.5, "rise": 0.18, "lean": -0.12, "head": 0.12, "roll": 0.12}, "io"]],

	# --- Step 312 (PLAN-region4 R4-08): Ascended batch 3, each its parent's moves reshaped, never the same keys.
	# Comet Toad (evolved Voltoad): a taller crouch and a harder, longer reach: it wants height for the drop (the held crouch is its
	# comet tell), and its flop lands rigid with the arms thrown wide. Voidstalker (evolved Cablestalker): longer and lower, a twist
	# through the rake as it turns from the moonlight; the drag haul is smoother. Prism Sentry (evolved Sentry): the lens swings on its
	# post while it tracks, held steady for the lock, then the whole housing kicks back.

	"cx_ready": [
		[0.4, {"arm": -2.64, "off": -1.32, "lean": -0.297, "sq": 0.11, "rise": 0.084, "head": -0.22, "stance": 0.25}, "io"],
		[1.0, {"arm": -2.86, "off": -1.43, "lean": -0.356, "sq": 0.132, "rise": 0.112, "head": -0.275, "stance": 0.28}, "io"]],

	"cx_swipe": [
		[0.25, {"arm": -0.66, "off": -0.66, "lean": 0.535, "sq": -0.132, "lunge": 0.44, "head": 0.22, "twist": 0.3, "stance": 0.35}, "out"],
		[0.6, {"arm": -0.44, "off": -0.55, "lean": 0.416, "lunge": 0.385, "twist": 0.25}, "out"],
		[1.0, {}, "io"]],

	"cx_crouch": [
		[0.4, {"sq": -0.425, "lean": 0.198, "rise": -0.189, "head": 0.303, "stance": 0.45, "arm": -0.5, "off": -0.5}, "io"],
		[1.0, {"sq": -0.525, "lean": 0.238, "rise": -0.243, "head": 0.363, "stance": 0.5, "arm": -0.55, "off": -0.55}, "io"]],

	"cx_leap": [
		[0.15, {"sq": 0.242, "lean": -0.297, "air": 0.8, "head": -0.275, "arm": -1.76, "off": -1.76, "stance": 0.2}, "out"],
		[0.6, {"sq": 0.132, "lean": 0.119, "air": 1.2, "head": 0.11, "arm": -1.1, "off": -1.1}, "io"],
		[0.88, {"sq": -0.22, "lean": 0.653, "air": 0, "head": 0.33, "arm": -0.44, "off": -0.44, "stance": 0.4}, "in"],
		[1.0, {"sq": -0.495, "lean": 0.832, "rise": -0.28, "stance": 0.5}, "out"]],

	"cx_flop": [
		[0.15, {"sq": -0.55, "lean": 0.825, "rise": -0.22, "head": 0.33, "stance": 0.55, "arm": -0.5, "off": -0.5}, "out"],
		[0.7, {"sq": -0.506, "lean": 0.77, "rise": -0.2, "head": 0.385, "stance": 0.5, "arm": -0.25, "off": -0.25}, "io"],
		[1.0, {"sq": -0.11, "lean": 0.22}, "io"]],

	"cx_aim": [
		[0.4, {"lean": -0.356, "rise": 0.14, "head": -0.605, "sq": 0.132, "arm": -0.33, "off": -0.33, "stance": 0.3}, "io"],
		[1.0, {"lean": -0.404, "rise": 0.168, "head": -0.66, "sq": 0.154, "arm": -0.352, "off": -0.352, "stance": 0.32}, "io"]],

	"cx_tongue": [
		[0.2, {"lean": 0.594, "lunge": 0.44, "head": 0.605, "sq": -0.132, "stance": 0.4, "arm": -0.44, "off": -0.44}, "out"],
		[0.8, {"lean": 0.653, "lunge": 0.495, "head": 0.66, "sq": -0.154, "stance": 0.42}, "io"],
		[1.0, {}, "io"]],

	"cx_slam": [
		[0.35, {"arm": -3.08, "off": -3.08, "lean": -0.356, "sq": 0.154, "rise": 0.14, "head": -0.33, "stance": 0.25}, "io"],
		[0.7, {"arm": 0.22, "off": 0.22, "lean": 0.713, "sq": -0.242, "rise": -0.084, "lunge": 0.44, "head": 0.33, "stance": 0.45}, "out"],
		[1.0, {"arm": 0.11, "off": 0.11, "lean": 0.535, "lunge": 0.33}, "io"]],

	"vd_ready": [
		[0.4, {"arm": -2, "off": -1.4, "lean": -0.246, "head": -0.303, "sq": 0.072, "rise": 0.04, "twist": -0.5, "stance": 0.3}, "io"],
		[1.0, {"arm": -2.2, "off": -1.55, "lean": -0.296, "head": -0.363, "sq": 0.09, "rise": 0.05, "twist": -0.6, "stance": 0.32}, "io"]],

	"vd_rake": [
		[0.25, {"arm": 0.5, "off": -1, "lean": 0.493, "lunge": 0.38, "head": 0.303, "sq": -0.09, "twist": 0.8, "stance": 0.4}, "out"],
		[0.6, {"arm": 0.7, "off": -0.8, "lean": 0.431, "lunge": 0.354, "head": 0.242, "twist": 0.9, "stance": 0.38}, "out"],
		[1.0, {"arm": -0.6, "off": -0.6, "lean": 0.062, "head": -0.061, "twist": 0.2}, "io"]],

	"vd_drag": [
		[0.2, {"arm": -2.3, "off": -2.3, "lean": -0.308, "head": -0.363, "sq": 0.126, "rise": 0.06, "stance": 0.3}, "in"],
		[0.45, {"arm": 0.6, "off": 0.6, "lean": 0.678, "lunge": 0.569, "head": 0.424, "sq": -0.144, "stance": 0.5}, "out"],
		[0.75, {"arm": 0.4, "off": 0.4, "lean": 0.616, "lunge": 0.506, "head": 0.363, "sq": -0.108, "stance": 0.48}, "out"],
		[1.0, {}, "io"]],

	"vd_burst": [
		[0.25, {"sq": 0.252, "rise": 0.14, "lean": -0.37, "head": -0.544, "arm": -2.6, "off": -2.6, "stance": 0.3}, "out"],
		[0.6, {"sq": -0.09, "lean": 0.185, "head": 0.242, "arm": -0.8, "off": -0.8, "stance": 0.4}, "io"],
		[0.85, {"sq": 0.036, "lean": 0.062, "roll": 0.08}, "io"],
		[1.0, {}, "io"]],

	"vd_sink": [
		[0.3, {"sq": 0.09, "rise": 0.04, "lean": -0.185, "head": -0.303, "arm": -1.2, "off": -1.2}, "io"],
		[1.0, {"sq": -0.27, "lean": 0.616, "head": 0.605, "arm": 0.6, "off": 0.6, "stance": 0.4}, "in"]],

	"pm_aim": [
		[0.4, {"head": -0.18, "arm": -0.287, "off": -0.575, "lean": 0.044}, "io"],
		[1.0, {"head": -0.24, "arm": -0.345, "off": -0.69, "lean": 0.055}, "io"]],

	"pm_lock": [
		[0.3, {"head": -0.3, "arm": -0.402, "sq": 0.04, "off": -0.805}, "io"],
		[0.85, {"head": -0.336, "arm": -0.437, "sq": 0.06, "off": -0.862}, "io"],
		[0.9, {"arm": 0.805, "lean": -0.176, "head": 0.24, "sq": -0.08, "lunge": -0.1}, "out"],
		[1.0, {"arm": 0.575, "lean": -0.11, "head": 0.18}, "out"]],

	"pm_recoil": [
		[0.0, {"arm": 0.575, "lean": -0.11, "head": 0.18}, "io"],
		[0.5, {"arm": 0.402, "head": 0.12, "off": 0.345}, "io"],
		[1.0, {}, "io"]],

	"pm_deploy": [
		[0.4, {"sq": -0.35, "rise": -0.3, "head": 0.36}, "in"],
		[0.75, {"sq": 0.15, "rise": 0.05, "head": -0.24}, "out"],
		[1.0, {}, "io"]],

	# --- Jobs of a kind's own (step 580, KindJob): poses no attack has, shared with the evolved kind.
	# Dare: two thumps of the ground with the head thrown up between them.
	"jb_dare": [
		[0.14, {"sq": -0.2, "rise": -0.05, "head": 0.2, "arm": 0.3, "off": 0.3}, "io"],
		[0.32, {"sq": 0.2, "air": 0.3, "head": -0.5, "lean": -0.15, "arm": -1.9, "off": -1.9}, "out"],
		[0.46, {"sq": -0.24, "air": 0.0, "head": 0.1, "stance": 0.3}, "in"],
		[0.64, {"sq": 0.2, "air": 0.3, "head": -0.5, "lean": -0.15, "roll": 0.18, "arm": -1.9, "off": -1.9}, "out"],
		[0.78, {"sq": -0.24, "air": 0.0, "head": 0.1, "stance": 0.3}, "in"],
		[1.0, {}, "io"]],
	# Stare-down: sat back on its haunches, chest up, head level (held).
	"jb_stare": [
		[0.3, {"lean": -0.32, "rise": -0.14, "head": 0.3, "sq": 0.06, "stance": 0.1}, "io"],
		[1.0, {"lean": -0.35, "rise": -0.15, "head": 0.34, "sq": 0.07, "stance": 0.1}, "io"]],
	# Press: claw shut in front, whole body behind it (held while it walks).
	"jb_press": [
		[0.3, {"arm": -1.35, "arm_yaw": 0.55, "off": -1.2, "off_yaw": 0.4, "lean": 0.3, "lunge": 0.14, "sq": -0.08}, "io"],
		[1.0, {"arm": -1.45, "arm_yaw": 0.6, "off": -1.3, "off_yaw": 0.45, "lean": 0.34, "lunge": 0.18, "sq": -0.1}, "io"]],
	# Brace: legs tucked, the shell down on the ground like a wall (held).
	"jb_brace": [
		[0.25, {"rise": -0.16, "sq": -0.18, "head": 0.65, "lean": 0.16, "stance": -0.35, "arm": 0.7, "off": 0.7}, "io"],
		[1.0, {"rise": -0.18, "sq": -0.2, "head": 0.7, "lean": 0.18, "stance": -0.38, "arm": 0.75, "off": 0.75}, "io"]],
	# Plant shield: lifted, then driven into the floor.
	"jb_plant": [
		[0.5, {"arm": -1.2, "rise": 0.12, "sq": 0.12, "lean": -0.15, "stance": 0.2}, "io"],
		[0.62, {"arm": -0.15, "rise": -0.14, "sq": -0.2, "lean": 0.22, "lunge": 0.12, "stance": 0.4}, "in"],
		[1.0, {"arm": -0.1, "rise": -0.1, "sq": -0.12, "lean": 0.16, "stance": 0.35}, "io"]],
	# Spotlight: head low and still, following its beam (held).
	"jb_scan": [
		[0.3, {"head": 0.28, "lean": 0.14, "arm": 0.15, "off": 0.15}, "io"],
		[1.0, {"head": 0.32, "lean": 0.16, "arm": 0.2, "off": 0.2}, "io"]],
	# Bud: bows right over and presses it into the soil.
	"jb_bud": [
		[0.35, {"lean": 0.5, "head": 0.45, "sq": -0.2, "rise": -0.12, "arm": -0.5, "off": -0.5}, "io"],
		[0.7, {"lean": 0.55, "head": 0.5, "sq": -0.28, "rise": -0.16, "arm": -0.6, "off": -0.6}, "io"],
		[1.0, {}, "io"]],
	# Gather the ember: arms out to it, swaying (held).
	"jb_gather": [
		[0.3, {"arm": -1.6, "off": -1.6, "arm_yaw": -0.35, "off_yaw": -0.35, "lean": 0.2, "head": 0.3, "rise": 0.1}, "io"],
		[1.0, {"arm": -1.7, "off": -1.7, "arm_yaw": -0.4, "off_yaw": -0.4, "lean": 0.24, "head": 0.34, "rise": 0.12}, "io"]],
	# Mouthful: cheeks bulging, leaning back under the weight (held); then the spit, straight up and forward.
	"jb_cheeks": [
		[0.25, {"sq": 0.2, "lean": -0.28, "head": -0.2, "arm": 0.4, "off": 0.4, "stance": 0.3}, "io"],
		[1.0, {"sq": 0.26, "lean": -0.32, "head": -0.24, "arm": 0.45, "off": 0.45, "stance": 0.34}, "io"]],
	"jb_spit": [
		[0.25, {"sq": -0.28, "lean": -0.4, "head": -0.6, "lunge": 0.12, "rise": 0.08}, "out"],
		[0.6, {"sq": -0.1, "lean": -0.25, "head": -0.4}, "io"],
		[1.0, {}, "io"]],
	# The friend it spat out: over your head in an arc, tumbling, down on its feet.
	"jb_flung": [
		[0.5, {"air": 2.7, "tumble": 3.4, "sq": 0.12, "arm": -2.4, "off": -2.4}, "out"],
		[0.94, {"air": 0.0, "tumble": 6.2832, "sq": -0.2, "arm": -0.6, "off": -0.6}, "in"],
		[1.0, {"tumble": 6.2832, "sq": -0.3}, "out"]],
	"jb_flung_high": [
		[0.5, {"air": 5.5, "tumble": 6.2832, "sq": 0.15, "arm": -2.4, "off": -2.4}, "out"],
		[0.96, {"air": 0.0, "tumble": 12.5664, "sq": -0.25, "arm": -0.6, "off": -0.6}, "in"],
		[1.0, {"tumble": 12.5664, "sq": -0.35}, "out"]],
	# Snatch: a dip and up with it.
	"jb_carry": [
		[0.35, {"rise": -0.4, "lean": 0.35, "head": 0.5}, "io"],
		[1.0, {}, "out"]],
	# Gust: reared back with the wings held high, trembling, then both thrown forward as it ends (held).
	"jb_gust": [
		[0.3, {"lean": -0.42, "rise": 0.18, "head": 0.2, "wing": 0.8, "sq": 0.12}, "io"],
		[1.0, {"lean": -0.5, "rise": 0.24, "head": 0.25, "wing": 1.0, "sq": 0.16}, "io"]],
	# Thorn bed: the seed head shaken over its shoulder.
	"jb_shake": [
		[0.2, {"head": -0.6, "lean": -0.12, "roll": 0.2, "arm": -0.6, "off": 0.3}, "io"],
		[0.36, {"head": -0.7, "lean": -0.14, "roll": -0.22, "arm": 0.3, "off": -0.6}, "io"],
		[0.52, {"head": -0.7, "lean": -0.14, "roll": 0.22, "arm": -0.6, "off": 0.3}, "io"],
		[0.68, {"head": -0.7, "lean": -0.14, "roll": -0.22, "arm": 0.3, "off": -0.6}, "io"],
		[0.84, {"head": -0.6, "roll": 0.12, "sq": -0.1}, "io"],
		[1.0, {}, "io"]],
	# Pour: the urn tipped right over, held, and set down.
	"jb_tip": [
		[0.3, {"lean": 0.55, "head": 0.3, "lunge": 0.1, "sq": -0.08, "stance": 0.3}, "io"],
		[0.8, {"lean": 0.72, "head": 0.35, "lunge": 0.14, "sq": -0.1, "stance": 0.34}, "io"],
		[1.0, {}, "io"]],
	# Slack tide: wings wide and low, turning slowly on the spot.
	"jb_slack": [
		[0.4, {"rise": 0.25, "lean": 0.12, "wing": -0.45, "twist": 0.4, "head": 0.2}, "io"],
		[0.85, {"rise": 0.3, "lean": 0.15, "wing": -0.55, "twist": -0.4, "head": 0.24}, "io"],
		[1.0, {}, "io"]],
	# Dim star: the antlers dipped to the ground and lifted off it.
	"jb_star": [
		[0.45, {"lean": 0.4, "head": 0.75, "sq": -0.12, "stance": 0.3}, "io"],
		[0.8, {"lean": -0.2, "head": -0.5, "rise": 0.05, "sq": 0.08}, "out"],
		[1.0, {}, "io"]],
}

const CONTACT := {"bf_bite": 0.25, "gh_bite_slow": 0.5, "gh_bite": 0.25, "gh_bite2": 0.22, "rc_stomp": 0.72, "gh_leap": 0.85, "rc_jab": 0.2, "mb_spit": 0.5, "mb_puff": 0.8,
	"mb_plant": 0.6, "sw_spit": 0.45, "hx_bolt": 0.5, "hx_ward": 0.85, "wd_bolt": 0.5, "mn_pulse": 0.5, "ov_lash": 0.3, "ov_cast": 0.55, "gd_bolt": 0.5, "rd_pulse": 0.5, "lev_sweep": 0.55,
	"lev_snap": 0.42, "lev_spit": 0.5, "lev_lunge": 0.6,
	"wc_sweep": 0.3, "wc_sweep2": 0.3, "wc_thrust": 0.35, "wc_throw": 0.55,
	"bm_sweep": 0.3, "bm_sweep2": 0.3, "bm_thrust": 0.35, "bm_throw": 0.55, "bm_slam": 0.3,
	"sm_bite": 0.25, "sm_snap": 0.45, "rl_lash": 0.7, "rl_throw": 0.55,
	"bc_snip": 0.3, "bc_slam": 0.7, "bc_sweep": 0.55, "sn_lock": 0.9, "bw_bash": 0.3, "bw_pound": 0.7, "cu_bash": 0.3, "sg_swing": 0.9, "gr_rake": 0.15, "tp_snap": 0.3, "tp_jet": 0.12, "tp_burst": 0.12,
	"rc_burst": 0.25, "mb_pop": 0.3,
	"sp_spit": 0.45, "au_spit": 0.45, "cm_bite": 0.25, "cm_snap": 0.45, "sh_snip": 0.3, "sh_slam": 0.7, "sh_sweep": 0.55, "sk_rake": 0.15, "zm_sweep": 0.3, "zm_sweep2": 0.3, "zm_thrust": 0.35, "zm_throw": 0.55, "zm_slam": 0.3, "hs_snap": 0.3, "hs_spit": 0.12, "hs_burst": 0.12,
	"gt_swipe": 0.25, "gt_slam": 0.7, "tw_smash": 0.3, "tw_rip": 0.25,
	"rs_rake": 0.25, "rs_drag": 0.45, "vt_swipe": 0.25, "vt_slam": 0.7, "cs_rake": 0.22, "cs_drag": 0.4, "gm_flop": 0.15, "gm_lash": 0.25, "gm_stomp": 0.55, "gm_bite": 0.2,
	"cx_swipe": 0.25, "cx_slam": 0.7, "vd_rake": 0.22, "vd_drag": 0.4, "pm_lock": 0.9, "pn_swipe": 0.22, "pn_burst": 0.2, "sz_slam": 0.15, "so_land": 0.15, "as_stamp": 0.15, "zv_strike": 0.15,
	"dl_swipe": 0.25, "td_spit": 0.45, "ss_swing": 0.3, "ss_bolt": 0.5}

const HOLDS := ["jb_stare", "jb_press", "jb_brace", "jb_scan", "jb_gather", "jb_cheeks", "jb_gust", "vs_ready", "vs_spread", "vs_spent", "vs_draw", "vs_call", "vs_tuck", "vs_dive", "vs_fallen", "vs_rear", "vs_stuck", "vs_fold", "lw_scent", "lw_cock", "lw_raise", "lw_brace", "bf_coil", "cu_ready", "cu_plant", "cu_vent", "gh_coil", "rc_lower", "rc_curl", "sw_rear", "mb_root", "hx_tether", "sg_shield", "sg_brace", "wc_ready", "wc_order", "wc_horn", "ov_ready", "ov_order", "sm_gape", "bc_ready", "bc_crouch", "sn_aim", "bw_ready", "bw_brace", "gr_rear", "tp_ready", "tp_aim", "lev_call", "lev_rear", "rc_fuse", "mb_wilt", "sp_rear", "hs_ready", "hs_aim", "hs_dig", "bm_ready", "bm_order", "bm_horn", "bm_burrow", "gt_ready", "gt_crouch", "gt_aim", "lt_coil", "lt_cling", "rs_ready", "vt_ready", "vt_crouch", "vt_aim", "vt_croak", "sl_coil", "sl_cling", "au_rear", "au_draw", "cm_gape", "sh_ready", "sh_crouch", "sh_torn", "sk_rear", "zm_ready", "zm_order", "zm_horn", "zm_burrow", "tm_coil", "tm_cling", "tm_flare", "cs_ready", "cx_ready", "cx_crouch", "cx_aim", "vd_ready", "pm_aim", "tw_ready", "tw_root", "tw_stamp", "tw_heave", "tw_stuck", "gm_swell", "gm_aim", "gm_lodged", "gm_rain", "gm_sunk", "pn_ready", "pn_crouch", "pn_stuck", "pn_gulp", "sz_flare", "sz_sweep", "sz_vent", "sz_coil", "sz_pinned", "so_flare", "so_sweep", "so_pant", "so_crouch", "so_glare", "as_starfall", "as_kneel", "as_lines", "as_coil", "as_pinned", "be_charge", "kx_crouch", "kx_dash", "zv_raise", "zv_cast", "zv_lock", "dl_ready", "dl_crouch", "td_pulse", "td_pull", "ss_ready", "ss_link"]

## On-death moves: the only ones a corpse plays after "die" (see DeathEffects).
const DEATH := ["rc_fuse", "rc_burst", "mb_wilt", "mb_pop"]

## Each kind's basic wind-up (held) and blow, and its ranged shot.
const BASIC := {
	"Gristlehop": {"windup": "gh_coil", "strike": "gh_bite"},
	"Brood Frog": {"windup": "bf_coil", "strike": "bf_bite"},
	"Rustcarapace": {"windup": "rc_lower", "strike": "rc_jab"},
	"Mirebulb": {"shot": "mb_spit"},
	"Stormwing": {"shot": "sw_spit"},
	"Hexlantern": {"shot": "hx_bolt"},
	"Warden": {"shot": "wd_bolt"},
	"Mender": {"shot": "mn_pulse"},
	"Sluiceguard": {"windup": "sg_swing", "strike": "sg_follow"},
	"Warcaller": {"windup": "wc_ready", "strike": "wc_sweep"},
	"Bogmarshal": {"windup": "bm_ready", "strike": "bm_sweep"},
	"Overseer": {"windup": "ov_ready", "strike": "ov_lash"},
	"Guard Drone": {"shot": "gd_bolt"},
	"Repair Drone": {"shot": "rd_pulse"},
	"Siltmaw": {"windup": "sm_gape", "strike": "sm_bite", "emerge": "sm_burst"},
	"Reedlash": {"shot": "rl_throw", "emerge": "rl_sprout"},
	"Brinecrab Sentinel": {"windup": "bc_ready", "strike": "bc_snip"},
	"Sentry": {"emerge": "sn_deploy"},
	"Bulwark": {"windup": "bw_ready", "strike": "bw_bash", "block": "bw_block", "emerge": "bw_boot"},
	"Custodian": {"windup": "cu_ready", "strike": "cu_bash", "block": "bw_block"},
	"Tidepot": {"windup": "tp_ready", "strike": "tp_snap", "emerge": "tp_unfold"},
	"Sporewing": {"shot": "sp_spit"},
	"Hollowstump": {"windup": "hs_ready", "strike": "hs_snap", "emerge": "hs_unfold"},
	"Gloomtoad": {"windup": "gt_ready", "strike": "gt_swipe"},
	"Leechling": {"windup": "lt_coil", "strike": "lt_hop"},
	"Rootstalker": {"windup": "rs_ready", "strike": "rs_rake", "emerge": "rs_burst", "sink": "rs_sink"},
	"Voltoad": {"windup": "vt_ready", "strike": "vt_swipe"},
	"Splicerling": {"windup": "sl_coil", "strike": "sl_hop"},
	"Aurorawing": {"shot": "au_spit"},
	"Cloudmaw": {"windup": "cm_gape", "strike": "cm_bite", "emerge": "cm_burst", "sink": "cm_sink"},
	"Starshell Sentinel": {"windup": "sh_ready", "strike": "sh_snip", "block": "sh_block"},
	"Zenith Marshal": {"windup": "zm_ready", "strike": "zm_sweep"},
	"Starmote": {"windup": "tm_coil", "strike": "tm_hop"},
	"Cablestalker": {"windup": "cs_ready", "strike": "cs_rake", "emerge": "cs_burst", "sink": "cs_sink"},
	"Comet Toad": {"windup": "cx_ready", "strike": "cx_swipe"},
	"Voidstalker": {"windup": "vd_ready", "strike": "vd_rake", "emerge": "vd_burst", "sink": "vd_sink"},
	"Prism Sentry": {"emerge": "pm_deploy"},
	"Thornwarden": {"windup": "tw_ready", "strike": "tw_smash", "block": "tw_block"},
	"Patient Nine": {"windup": "pn_ready", "strike": "pn_swipe"},
	"Dawn Lion": {"windup": "dl_ready", "strike": "dl_swipe"},
	"Tidemoth": {"shot": "td_spit"},
	"Starstag": {"windup": "ss_ready", "strike": "ss_swing", "shot": "ss_bolt"},
}


static func basic(kind: String, what: String, fallback: String) -> String:
	return BASIC.get(kind, {}).get(what, fallback)
