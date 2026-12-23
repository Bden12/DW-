class_name PersonMoves
extends RefCounted
## What each person does with themselves (step 301): how they stand, what they fiddle with, how they
## greet you. Data only; PersonModel plays it.
##
## A pose is a set of channels; anything left out comes from HANG (arms down, at ease):
##   rh / lh   wrist position, metres from the chest joint (x right, y up, -z forward)
##   re / le   where the elbow points; rf / lf finger direction; rp / lp the way the palm faces
##   rc / lc   finger curl, 0 open .. 1 fist
##   rw        1 = the right hand is held in the room (a planted staff), not carried with the chest
##   lean, side, twist (rad: + forward, + to the right, + to the left), drop (m), shrug (m)
##   hp, hy, hr  head pitch (+ up), yaw (+ left), roll; brow (+ raised), jaw (0..1 open)
##   look      1 = watch your own right hand, -1 = the left one; gaze 0..1 = interest in the player
##   toss      m: the thing in the hand up in the air
## A move is [seconds, keys], a key [time 0..1, {channels}, named pose it starts from (optional)].
## Between keys everything eases, and PersonModel lets hands, trunk and head arrive at their own
## pace, so nothing moves as one block.

const HANG := {
	"rh": Vector3(0.225, -0.275, -0.05), "re": Vector3(0.5, 0.0, 1.0), "rf": Vector3(0.05, -1.0, -0.16), "rp": Vector3(-1.0, -0.05, 0.2), "rc": 0.4,
	"lh": Vector3(-0.225, -0.275, -0.05), "le": Vector3(-0.5, 0.0, 1.0), "lf": Vector3(-0.05, -1.0, -0.16), "lp": Vector3(1.0, -0.05, 0.2), "lc": 0.4,
	"rw": 0.0, "lean": 0.0, "side": 0.0, "twist": 0.0, "drop": 0.0, "shrug": 0.0, "hp": 0.0, "hy": 0.0, "hr": 0.0,
	"brow": 0.0, "jaw": 0.0, "look": 0.0, "gaze": 1.0, "toss": 0.0}

# Ways of holding the hands, for stands.
const R_HIP := {"rh": Vector3(0.215, -0.185, -0.01), "re": Vector3(1.0, 0.1, 0.45), "rf": Vector3(-0.45, -0.45, -0.75), "rp": Vector3(-0.8, -0.35, 0.5), "rc": 0.35}
const L_HIP := {"lh": Vector3(-0.215, -0.185, -0.01), "le": Vector3(-1.0, 0.1, 0.45), "lf": Vector3(0.45, -0.45, -0.75), "lp": Vector3(0.8, -0.35, 0.5), "lc": 0.35}
const STAFF := {"rw": 1.0, "rh": Vector3(0.29, -0.09, -0.2), "re": Vector3(0.6, -0.8, 0.5), "rf": Vector3(-0.12, 0.0, -1.0), "rp": Vector3(-1.0, 0.0, 0.12), "rc": 1.0}
const L_STRAP := {"lh": Vector3(-0.07, 0.04, -0.165), "le": Vector3(-0.7, -0.9, 0.1), "lf": Vector3(0.6, 0.75, 0.1), "lp": Vector3(0.2, -0.1, 1.0), "lc": 0.85}
const L_BEHIND := {"lh": Vector3(-0.07, -0.18, 0.18), "le": Vector3(-1.0, 0.0, 0.4), "lf": Vector3(0.9, -0.45, 0.1), "lp": Vector3(0.0, 0.1, 1.0), "lc": 0.3}
const CROSSED := {
	"rh": Vector3(-0.105, -0.03, -0.215), "re": Vector3(0.8, -0.75, -0.3), "rf": Vector3(-0.95, 0.12, 0.2), "rp": Vector3(0.15, -0.35, 1.0), "rc": 0.35,
	"lh": Vector3(0.095, -0.085, -0.245), "le": Vector3(-0.8, -0.75, -0.3), "lf": Vector3(0.95, -0.05, 0.25), "lp": Vector3(0.15, 0.35, 1.0), "lc": 0.4}
const DISK_HOLD := {"rh": Vector3(0.2, -0.07, -0.25), "re": Vector3(0.5, -1.0, 0.5), "rf": Vector3(-0.25, 0.1, -1.0), "rp": Vector3(-0.1, 1.0, 0.1), "rc": 0.12}
const CHIP_HOLD := {"rh": Vector3(0.13, -0.05, -0.25), "re": Vector3(0.7, -1.0, 0.3), "rf": Vector3(-0.45, 0.35, -0.8), "rp": Vector3(-0.35, 0.75, 0.5), "rc": 0.3}
const BLADE_LOW := {"rh": Vector3(0.24, -0.22, -0.13), "re": Vector3(0.7, -0.2, 1.0), "rf": Vector3(-0.1, -0.95, -0.3), "rp": Vector3(-1.0, 0.05, 0.1), "rc": 1.0}
const HAMMER := {"rh": Vector3(0.2, 0.075, -0.25), "re": Vector3(0.8, -1.0, 0.1), "rf": Vector3(-0.25, 0.8, -0.6), "rp": Vector3(-0.95, -0.2, 0.1), "rc": 1.0}
const ORB := {
	"rh": Vector3(0.125, -0.17, -0.285), "re": Vector3(0.8, -0.9, 0.4), "rf": Vector3(-0.3, 0.1, -1.0), "rp": Vector3(-0.65, 0.75, 0.0), "rc": 0.18,
	"lh": Vector3(-0.125, -0.17, -0.285), "le": Vector3(-0.8, -0.9, 0.4), "lf": Vector3(0.3, 0.1, -1.0), "lp": Vector3(0.65, 0.75, 0.0), "lc": 0.18}
const PRAYER := {
	"rh": Vector3(0.034, -0.02, -0.275), "re": Vector3(1.0, -0.6, 0.1), "rf": Vector3(-0.08, 1.0, -0.35), "rp": Vector3(-1.0, -0.05, 0.0), "rc": 0.0,
	"lh": Vector3(-0.034, -0.02, -0.275), "le": Vector3(-1.0, -0.6, 0.1), "lf": Vector3(0.08, 1.0, -0.35), "lp": Vector3(1.0, -0.05, 0.0), "lc": 0.0}
const ON_BELLY := {
	"rh": Vector3(0.13, -0.15, -0.27), "re": Vector3(1.0, -0.5, 0.4), "rf": Vector3(-0.95, -0.1, -0.25), "rp": Vector3(-0.1, 0.0, 1.0), "rc": 0.2,
	"lh": Vector3(-0.12, -0.18, -0.28), "le": Vector3(-1.0, -0.5, 0.4), "lf": Vector3(0.95, 0.0, -0.25), "lp": Vector3(0.1, 0.0, 1.0), "lc": 0.2}
const LEDGER := {"lh": Vector3(-0.13, -0.1, -0.25), "le": Vector3(-0.7, -1.0, 0.4), "lf": Vector3(0.55, 0.1, -0.8), "lp": Vector3(0.15, 0.85, 0.5), "lc": 0.15}
const QUILL := {"rh": Vector3(0.1, 0.02, -0.28), "re": Vector3(1.0, -0.7, 0.3), "rf": Vector3(-0.6, -0.35, -0.6), "rp": Vector3(-0.5, -0.75, 0.3), "rc": 0.5}
const RUB := {
	"rh": Vector3(0.05, -0.07, -0.25), "re": Vector3(1.0, -0.6, 0.3), "rf": Vector3(-0.5, 0.35, -0.8), "rp": Vector3(-0.85, -0.3, 0.3), "rc": 0.35,
	"lh": Vector3(-0.05, -0.09, -0.25), "le": Vector3(-1.0, -0.6, 0.3), "lf": Vector3(0.5, 0.35, -0.8), "lp": Vector3(0.85, 0.3, 0.3), "lc": 0.35}
const L_LAMP := {"lh": Vector3(-0.25, -0.17, -0.2), "le": Vector3(-0.8, -0.7, 0.7), "lf": Vector3(-0.05, -1.0, -0.15), "lp": Vector3(1.0, 0.0, 0.1), "lc": 0.95}

# Poses moves pass through.
const L_WAVE := {"lh": Vector3(-0.33, 0.31, -0.13), "le": Vector3(-0.7, -1.0, 0.1), "lf": Vector3(-0.15, 1.0, -0.1), "lp": Vector3(0.1, 0.05, -1.0), "lc": 0.05}
const R_WAVE := {"rh": Vector3(0.33, 0.31, -0.13), "re": Vector3(0.7, -1.0, 0.1), "rf": Vector3(0.15, 1.0, -0.1), "rp": Vector3(-0.1, 0.05, -1.0), "rc": 0.05}
const L_UP := {"lh": Vector3(-0.22, 0.6, 0.0), "lf": Vector3(0.1, 1.0, 0.1), "le": Vector3(-1.0, 0.0, 0.3), "lc": 1.0}
const CHIP_EYE := {"rh": Vector3(0.07, 0.17, -0.31), "rf": Vector3(-0.35, 0.8, -0.25), "rp": Vector3(-0.2, 0.2, 1.0), "re": Vector3(0.9, -1.0, 0.0), "look": 1.0, "gaze": 0.0}
const L_CHIN := {"lh": Vector3(-0.06, 0.235, -0.215), "lf": Vector3(0.4, 0.85, 0.35), "lp": Vector3(0.4, -0.2, 0.9), "le": Vector3(-0.7, -1.0, 0.0), "lc": 0.6, "gaze": 0.0}
const L_BEARD := {"lh": Vector3(-0.07, 0.2, -0.25), "lf": Vector3(0.4, 0.7, 0.3), "lp": Vector3(0.3, 0.1, 1.0), "le": Vector3(-0.8, -1.0, 0.0), "lc": 0.5, "gaze": 0.3}
const R_LIP := {"rh": Vector3(0.12, 0.25, -0.21), "rf": Vector3(-0.5, 0.75, 0.2), "rp": Vector3(-0.5, -0.2, 0.9), "re": Vector3(0.8, -1.0, 0.0), "rc": 0.7, "gaze": 0.4}
const FIST_OUT := {"rh": Vector3(0.1, 0.06, -0.34), "rf": Vector3(-0.9, 0.2, -0.1), "rp": Vector3(0.0, 0.0, 1.0), "re": Vector3(1.0, -0.4, 0.0), "rc": 1.0}
const FIST_IN := {"rh": Vector3(0.0, 0.065, -0.215), "rf": Vector3(-0.9, 0.2, 0.1), "rp": Vector3(0.0, 0.0, 1.0), "re": Vector3(1.0, -0.4, 0.0), "rc": 1.0}
const BLADE_UP := {"rh": Vector3(0.16, 0.08, -0.29), "rf": Vector3(-0.85, 0.3, -0.3), "rp": Vector3(0.1, 0.3, 0.95), "re": Vector3(0.9, -1.0, 0.2), "look": 1.0, "gaze": 0.0}
const L_TEST := {"lh": Vector3(-0.1, 0.14, -0.32), "lf": Vector3(0.75, 0.5, -0.2), "lp": Vector3(0.4, -0.5, 0.6), "le": Vector3(-0.9, -0.9, 0.0), "lc": 0.4}
const L_HAT := {"lh": Vector3(-0.2, 0.45, -0.2), "lf": Vector3(0.45, 0.6, -0.1), "lp": Vector3(0.6, -0.6, 0.5), "le": Vector3(-1.0, -0.6, 0.0), "lc": 0.6}
const L_BROW := {"lh": Vector3(-0.2, 0.43, -0.22), "lf": Vector3(0.9, 0.3, 0.1), "lp": Vector3(0.1, -0.2, -1.0), "le": Vector3(-1.0, -0.4, -0.2), "lc": 0.6, "gaze": 0.1}
const L_SHADE := {"lh": Vector3(-0.14, 0.445, -0.25), "lf": Vector3(0.85, 0.3, -0.1), "lp": Vector3(0.1, -1.0, 0.1), "le": Vector3(-1.0, -0.4, 0.0), "lc": 0.1, "gaze": 0.0}
const L_SWAT := {"lh": Vector3(-0.26, 0.28, -0.2), "lf": Vector3(0.0, 1.0, 0.0), "lp": Vector3(1.0, 0.0, 0.1), "le": Vector3(-0.8, -1.0, 0.0), "lc": 0.1, "gaze": 0.0}
const R_SCRATCH := {"rh": Vector3(0.22, 0.44, -0.07), "rf": Vector3(-0.5, 0.6, 0.4), "rp": Vector3(-0.8, -0.3, -0.1), "re": Vector3(1.0, -0.4, 0.0), "rc": 0.5, "gaze": 0.2}
const R_OFFER := {"rh": Vector3(0.2, 0.1, -0.36), "rf": Vector3(-0.1, 0.3, -1.0), "rp": Vector3(-0.1, 1.0, 0.2), "re": Vector3(0.8, -1.0, 0.2), "rc": 0.0}
const R_COME := {"rh": Vector3(0.18, 0.13, -0.3), "rf": Vector3(-0.1, 0.9, -0.5), "rp": Vector3(-0.1, 0.4, 0.9), "re": Vector3(0.8, -1.0, 0.2), "rc": 0.8}
const SWEEP := {"rh": Vector3(0.02, -0.08, -0.3), "rf": Vector3(-0.8, -0.1, -0.4), "rp": Vector3(0.1, 0.5, 0.9), "re": Vector3(1.0, -0.4, 0.0), "rc": 0.1,
	"lh": Vector3(-0.34, -0.1, 0.12), "lf": Vector3(-0.7, -0.5, 0.3), "lp": Vector3(0.1, -0.6, -0.5), "lc": 0.1}
const ORB_HIGH := {"rh": Vector3(0.17, 0.12, -0.31), "rf": Vector3(-0.15, 0.7, -0.6), "lh": Vector3(-0.17, 0.12, -0.31), "lf": Vector3(0.15, 0.7, -0.6), "look": 1.0}
const R_MUSE := {"rh": Vector3(0.1, 0.16, -0.29), "rf": Vector3(-0.5, 0.7, 0.1), "rp": Vector3(-0.5, 0.1, 0.8), "gaze": 0.0}


## stands: ways of standing it drifts between; idles: moves it plays now and then; hello: on your
## approach; posture: always added; float: what the Float bone does ("hand", "orb", "orbit");
## calm: bigger = slower, quieter; lid: how far the eyes rest shut (rad); beat: talks with a free left hand.
const PEOPLE := {
	&"keeper_disk": {"stands": [[DISK_HOLD, L_HIP], [DISK_HOLD], [DISK_HOLD, L_STRAP]], "idles": ["toss", "toss2", "stretch", "bounce", "look_round"],
		"hello": "wave", "float": "hand", "calm": 0.75, "lid": 0.0, "beat": true},
	&"keeper_chip": {"stands": [[CHIP_HOLD, L_BEHIND], [CHIP_HOLD, L_HIP]], "idles": ["inspect_chip", "inspect_chip", "tap_chin", "look_round"],
		"hello": "wave_small", "posture": {"lean": -0.02}, "calm": 1.0, "lid": 0.05, "beat": true},
	&"keeper_armory": {"stands": [[R_HIP, L_HIP], [CROSSED], [R_HIP]], "idles": ["moustache", "roll_shoulders", "thump", "look_round"],
		"hello": "salute", "posture": {"lean": -0.03}, "calm": 1.2, "lid": 0.12, "beat": true},
	&"keeper_arms": {"stands": [[BLADE_LOW, L_HIP], [BLADE_LOW]], "idles": ["inspect_blade", "inspect_blade", "look_round", "hat"],
		"hello": "hat", "posture": {"side": 0.02}, "calm": 1.0, "lid": 0.16, "beat": true},
	&"keeper_forge": {"stands": [[HAMMER, L_HIP], [HAMMER]], "idles": ["wipe_brow", "heft", "roll_shoulders", "look_round"],
		"hello": "wave", "posture": {"lean": 0.03}, "calm": 1.2, "lid": 0.1, "beat": true},
	&"keeper_shrine": {"stands": [[ORB]], "idles": ["raise_orb", "gaze_orb"],
		"hello": "bow_soft", "posture": {"hp": -0.03}, "float": "orb", "calm": 1.6, "lid": 0.2},
	&"keeper_modes": {"stands": [[ON_BELLY], [PRAYER], [ON_BELLY]], "idles": ["chuckle", "bow", "breathe_deep", "look_round"],
		"hello": "bow", "float": "orbit", "calm": 1.4, "lid": 0.22, "beat": true},
	&"keeper_shard": {"stands": [[LEDGER, QUILL]], "idles": ["write", "write", "ponder"],
		"hello": "nod_up", "posture": {"lean": 0.1, "hp": 0.06, "drop": 0.008}, "calm": 1.3, "lid": 0.16},
	&"keeper_curio": {"stands": [[RUB], [RUB], [R_HIP]], "idles": ["rub", "beckon", "peek", "look_round"],
		"hello": "flourish", "posture": {"lean": 0.16, "hp": 0.12, "drop": 0.02}, "calm": 0.85, "lid": 0.0, "beat": true},
	&"scout": {"stands": [[STAFF, L_HIP], [STAFF], [STAFF, L_STRAP]], "idles": ["shade_eyes", "look_round", "stretch_neck", "shade_eyes"],
		"hello": "wave", "calm": 0.95, "lid": 0.04, "beat": true},
	&"scout_wren": {"stands": [[STAFF], [STAFF, L_STRAP], [STAFF, L_HIP]], "idles": ["shade_eyes", "look_round", "swat", "stretch_neck"],
		"hello": "nod_up", "calm": 1.1, "lid": 0.12, "beat": true},
	&"scout_imre": {"stands": [[STAFF, L_STRAP], [STAFF]], "idles": ["look_round", "stroke_beard", "stretch_neck"],
		"hello": "wave_small", "posture": {"lean": 0.04, "hp": 0.02}, "calm": 1.2, "lid": 0.14, "beat": true},
	&"traveler": {"stands": [[L_LAMP, R_HIP], [L_LAMP]], "idles": ["lift_lamp", "scratch_head", "lift_lamp", "look_round"],
		"hello": "wave_r", "posture": {"lean": 0.06, "hp": 0.04}, "calm": 1.0, "lid": 0.08},
	&"marrow": {"stands": [[L_LAMP, R_HIP], [L_LAMP]], "idles": ["lift_lamp", "wipe_brow_r", "lift_lamp", "roll_shoulders"],
		"hello": "nod_up", "posture": {"lean": 0.11, "hp": 0.08, "drop": 0.012}, "calm": 1.35, "lid": 0.14},
	&"pell": {"stands": [[L_LAMP, R_HIP], [L_LAMP]], "idles": ["look_round", "scratch_head", "lift_lamp", "look_round"],
		"hello": "wave_r", "posture": {"lean": 0.03}, "calm": 0.8, "lid": 0.0},
}


const MOVES := {
	# Shared by many.
	"look_round": [3.6, [[0.12, {"hy": 0.15, "gaze": 0.0}], [0.3, {"hy": 0.75, "twist": 0.22, "gaze": 0.0}],
		[0.45, {"hy": 0.7, "hp": 0.08, "twist": 0.24, "gaze": 0.0, "brow": 0.4}], [0.65, {"hy": -0.65, "twist": -0.2, "gaze": 0.0}],
		[0.82, {"hy": -0.6, "hp": -0.06, "twist": -0.2, "gaze": 0.0}], [1.0, {}]]],
	"stretch_neck": [2.8, [[0.25, {"hr": 0.3, "hp": -0.05, "gaze": 0.1, "shrug": 0.01}], [0.45, {"hr": 0.32, "hy": 0.2, "gaze": 0.1}],
		[0.65, {"hr": -0.28, "gaze": 0.1, "shrug": 0.012}], [0.82, {"hr": -0.26, "gaze": 0.2}], [1.0, {}]]],
	"roll_shoulders": [2.6, [[0.2, {"shrug": 0.035, "lean": 0.05, "hp": -0.08, "gaze": 0.4}], [0.42, {"shrug": 0.03, "lean": -0.09, "hp": 0.12, "hr": 0.12, "gaze": 0.3}],
		[0.6, {"shrug": -0.008, "lean": -0.05, "hr": -0.14, "gaze": 0.4}], [1.0, {}]]],
	"stretch": [3.4, [[0.18, {"lh": Vector3(-0.26, 0.2, -0.1), "lf": Vector3(-0.1, 1.0, 0.0), "lc": 0.6, "gaze": 0.3}],
		[0.42, {"lean": -0.12, "side": 0.1, "hp": 0.25, "hr": 0.1, "jaw": 0.8, "brow": 0.6, "drop": -0.008, "gaze": 0.0}, L_UP],
		[0.62, {"lean": -0.13, "side": 0.12, "hp": 0.27, "hr": 0.12, "jaw": 0.7, "brow": 0.6, "gaze": 0.0}, L_UP], [0.82, {"drop": 0.012, "lean": 0.05}], [1.0, {}]]],
	"nod_up": [1.6, [[0.2, {"hp": 0.16, "brow": 0.9}], [0.45, {"hp": -0.2, "lean": 0.05}], [0.68, {"hp": 0.04, "brow": 0.4}], [1.0, {}]]],
	"cheer": [2.2, [[0.14, {"drop": 0.05, "lean": 0.1}], [0.32, {"drop": -0.012, "lean": -0.12, "hp": 0.2, "jaw": 1.0, "brow": 1.0}, L_UP],
		[0.5, {"lh": Vector3(-0.22, 0.42, -0.12), "drop": 0.03, "jaw": 0.8, "brow": 1.0}, L_UP], [0.66, {"drop": -0.012, "lean": -0.1, "hp": 0.18, "jaw": 1.0, "brow": 1.0}, L_UP], [1.0, {}]]],
	# The disk runner.
	"bounce": [1.8, [[0.14, {"drop": 0.03, "lean": 0.04}], [0.28, {"drop": -0.012, "side": 0.06, "hr": 0.1}], [0.44, {"drop": 0.028}],
		[0.58, {"drop": -0.012, "side": -0.06, "hr": -0.1}], [0.74, {"drop": 0.026}], [1.0, {}]]],
	"toss": [1.5, [[0.16, {"rh": Vector3(0.2, -0.13, -0.25), "drop": 0.018, "look": 1.0}], [0.3, {"rh": Vector3(0.2, 0.0, -0.27), "toss": 0.16, "look": 1.0, "drop": -0.004}],
		[0.5, {"rh": Vector3(0.2, -0.06, -0.26), "toss": 0.4, "look": 1.0, "hp": 0.14, "brow": 0.5}], [0.72, {"rh": Vector3(0.2, -0.04, -0.26), "look": 1.0}],
		[0.82, {"rh": Vector3(0.2, -0.12, -0.25), "drop": 0.014, "rc": 0.35}], [1.0, {}]]],
	"toss2": [2.6, [[0.1, {"rh": Vector3(0.2, -0.13, -0.25), "look": 1.0, "drop": 0.018}], [0.18, {"rh": Vector3(0.2, 0.0, -0.27), "toss": 0.14, "look": 1.0}],
		[0.3, {"toss": 0.3, "look": 1.0, "hp": 0.1}], [0.42, {"rh": Vector3(0.2, -0.12, -0.25), "look": 1.0, "drop": 0.014}],
		[0.52, {"rh": Vector3(0.2, 0.02, -0.27), "toss": 0.2, "look": 1.0}], [0.68, {"toss": 0.56, "look": 1.0, "hp": 0.26, "brow": 0.7, "lean": -0.05}],
		[0.84, {"rh": Vector3(0.2, -0.14, -0.25), "look": 1.0, "drop": 0.024}], [1.0, {}]]],
	# The circuitwright.
	"inspect_chip": [4.2, [[0.16, {}, CHIP_EYE], [0.32, {"hr": 0.14, "lean": 0.05, "brow": -0.5}, CHIP_EYE],
		[0.55, {"rf": Vector3(-0.1, 0.9, -0.2), "rp": Vector3(-0.6, 0.1, 0.8), "hr": 0.16, "lean": 0.06, "brow": -0.5}, CHIP_EYE],
		[0.74, {"rp": Vector3(0.1, 0.2, 1.0), "hr": 0.02, "brow": 0.7}, CHIP_EYE], [1.0, {"hp": -0.08}]]],
	"tap_chin": [3.4, [[0.16, {"hy": 0.3, "hp": 0.16}, L_CHIN], [0.3, {"lh": Vector3(-0.06, 0.25, -0.2), "lc": 0.7, "hy": 0.32, "hp": 0.18}, L_CHIN], [0.4, {"hy": 0.34, "hp": 0.18}, L_CHIN],
		[0.5, {"lh": Vector3(-0.06, 0.25, -0.2), "lc": 0.7, "hy": 0.34, "hp": 0.18}, L_CHIN], [0.72, {"lh": Vector3(-0.14, 0.2, -0.27), "lf": Vector3(0.0, 1.0, -0.1), "brow": 1.0, "hp": 0.05, "gaze": 0.4}, L_CHIN], [1.0, {}]]],
	# The armourer.
	"moustache": [3.0, [[0.2, {"hr": -0.06}, R_LIP], [0.4, {"rh": Vector3(0.175, 0.27, -0.2), "rc": 0.9, "hr": -0.1, "brow": 0.5}, R_LIP], [0.52, {}, R_LIP],
		[0.7, {"rh": Vector3(0.185, 0.28, -0.2), "rc": 0.9, "hr": -0.1, "brow": 0.8, "lean": -0.04}, R_LIP], [1.0, {}]]],
	"thump": [2.2, [[0.2, {}, FIST_OUT], [0.3, {"lean": -0.06, "hp": 0.06}, FIST_IN], [0.46, {}, FIST_OUT], [0.56, {"lean": -0.07, "hp": 0.08}, FIST_IN], [1.0, {}]]],
	"salute": [2.0, [[0.22, {"hp": 0.05, "brow": 0.8}, FIST_OUT], [0.34, {"lean": -0.05, "brow": 0.8}, FIST_IN], [0.62, {"lean": 0.08, "hp": -0.22}, FIST_IN], [1.0, {}]]],
	# The arms dealer.
	"inspect_blade": [4.4, [[0.15, {"rh": Vector3(0.17, 0.04, -0.3), "rf": Vector3(-0.8, 0.2, -0.5)}, BLADE_UP],
		[0.32, {"hr": 0.12, "lh": Vector3(-0.1, 0.14, -0.32), "lf": Vector3(0.75, 0.5, -0.2), "lp": Vector3(0.4, -0.5, 0.6), "le": Vector3(-0.9, -0.9, 0.0)}, BLADE_UP],
		[0.58, {"hr": 0.1, "lh": Vector3(-0.03, 0.36, -0.34), "lf": Vector3(0.75, 0.5, -0.2), "lp": Vector3(0.4, -0.5, 0.6), "le": Vector3(-0.9, -0.9, 0.0), "brow": 0.6}, BLADE_UP],
		[0.76, {"rh": Vector3(0.2, 0.0, -0.31), "rf": Vector3(-0.5, 0.0, -0.8), "rp": Vector3(-0.8, 0.3, 0.4), "re": Vector3(0.9, -0.8, 0.4), "hp": 0.05, "brow": 0.9}], [1.0, {}]]],
	"hat": [2.2, [[0.24, {"hp": 0.05}, L_HAT], [0.46, {"lh": Vector3(-0.18, 0.4, -0.28), "lc": 0.75, "hp": -0.32, "lean": 0.1, "twist": -0.1, "brow": 0.6}, L_HAT], [0.66, {"hp": 0.06}, L_HAT], [1.0, {}]]],
	# The smith.
	"wipe_brow": [3.2, [[0.2, {"hp": -0.1}, L_BROW], [0.44, {"lh": Vector3(-0.02, 0.45, -0.25), "hp": -0.04, "hr": -0.1}, L_BROW],
		[0.56, {"lh": Vector3(-0.3, 0.12, -0.28), "lf": Vector3(-0.4, -0.8, -0.3), "lp": Vector3(0.4, 0.0, 0.9), "lc": 0.1, "hp": 0.08, "shrug": 0.02, "jaw": 0.4}], [0.72, {"shrug": -0.012, "drop": 0.012, "jaw": 0.3}], [1.0, {}]]],
	"heft": [2.2, [[0.2, {"rh": Vector3(0.21, 0.0, -0.27), "drop": 0.028, "side": -0.05, "look": 0.5}], [0.36, {"rh": Vector3(0.2, 0.2, -0.24), "drop": -0.01, "side": 0.05, "shrug": 0.02, "look": 0.4}],
		[0.54, {"rh": Vector3(0.2, 0.05, -0.25), "drop": 0.03, "shrug": -0.005}], [0.7, {"hp": 0.05}], [1.0, {}]]],
	# The shrine keeper.
	"raise_orb": [5.5, [[0.3, {"hp": 0.1, "lean": -0.05, "gaze": 0.2, "brow": 0.4}, ORB_HIGH], [0.52, {"hp": 0.14, "lean": -0.06, "gaze": 0.0, "brow": 0.5}, ORB_HIGH], [0.8, {"hp": -0.04}], [1.0, {}]]],
	"gaze_orb": [4.0, [[0.3, {"look": 1.0, "hr": 0.12, "gaze": 0.0, "hp": -0.05}], [0.7, {"look": 1.0, "hr": 0.14, "side": 0.03, "gaze": 0.0}], [1.0, {}]]],
	"bow_soft": [2.6, [[0.35, {"lean": 0.2, "hp": -0.3, "drop": 0.012}], [0.55, {"lean": 0.22, "hp": -0.32, "drop": 0.014}], [0.85, {"hp": 0.04, "brow": 0.3}], [1.0, {}]]],
	# The monk.
	"bow": [2.6, [[0.18, {}, PRAYER], [0.42, {"lean": 0.36, "hp": -0.2, "drop": 0.015}, PRAYER], [0.58, {"lean": 0.37, "hp": -0.22, "drop": 0.015}, PRAYER], [0.82, {"brow": 0.8, "hp": 0.05}], [1.0, {}]]],
	"chuckle": [2.4, [[0.14, {"lean": -0.06, "hp": 0.16, "jaw": 0.6, "brow": 0.7, "shrug": 0.015}], [0.26, {"hp": 0.06, "jaw": 0.3, "brow": 0.7}], [0.38, {"lean": -0.05, "hp": 0.13, "jaw": 0.6, "shrug": 0.015, "brow": 0.7}],
		[0.5, {"hp": 0.04, "jaw": 0.25, "brow": 0.6}], [0.62, {"lean": -0.03, "hp": 0.09, "jaw": 0.4, "shrug": 0.01, "brow": 0.5}], [1.0, {}]]],
	"breathe_deep": [4.6, [[0.38, {"lean": -0.08, "hp": 0.12, "shrug": 0.03, "drop": -0.006, "gaze": 0.1}], [0.5, {"lean": -0.08, "hp": 0.12, "shrug": 0.03, "gaze": 0.1}],
		[0.82, {"lean": 0.03, "hp": -0.08, "shrug": -0.01, "drop": 0.012, "gaze": 0.2}], [1.0, {}]]],
	# The Shardkeeper.
	"write": [4.6, [[0.1, {"look": -1.0, "hp": -0.05, "gaze": 0.0, "rh": Vector3(0.02, 0.02, -0.27)}], [0.2, {"look": -1.0, "gaze": 0.0, "rh": Vector3(0.05, 0.03, -0.28)}],
		[0.3, {"look": -1.0, "gaze": 0.0, "rh": Vector3(0.03, 0.01, -0.265)}], [0.4, {"look": -1.0, "gaze": 0.0, "rh": Vector3(0.075, 0.03, -0.275)}], [0.5, {"look": -1.0, "gaze": 0.0, "rh": Vector3(0.02, 0.01, -0.255)}],
		[0.6, {"look": -1.0, "gaze": 0.0, "rh": Vector3(0.055, 0.02, -0.265)}], [0.7, {"look": -1.0, "gaze": 0.0, "rh": Vector3(0.085, 0.01, -0.255)}], [0.84, {"rh": Vector3(0.13, 0.09, -0.3), "hp": 0.03, "brow": 0.5}], [1.0, {}]]],
	"ponder": [4.0, [[0.2, {"hy": 0.35, "hp": 0.2, "brow": 0.6}, R_MUSE], [0.6, {"hy": 0.4, "hp": 0.22, "hr": 0.1, "brow": 0.4}, R_MUSE], [0.78, {"look": -1.0, "brow": 1.0, "gaze": 0.0}], [1.0, {}]]],
	# The Curio Trader.
	"rub": [2.6, [[0.12, {"rh": Vector3(0.05, -0.04, -0.27), "lh": Vector3(-0.05, -0.11, -0.24), "hr": 0.1}, RUB], [0.26, {"rh": Vector3(0.05, -0.1, -0.24), "lh": Vector3(-0.05, -0.05, -0.27), "hr": 0.1}, RUB],
		[0.4, {"rh": Vector3(0.05, -0.04, -0.27), "lh": Vector3(-0.05, -0.11, -0.24), "hr": -0.08, "lean": 0.04}, RUB], [0.54, {"rh": Vector3(0.05, -0.1, -0.24), "lh": Vector3(-0.05, -0.05, -0.27), "hr": -0.08, "lean": 0.05}, RUB],
		[0.7, {"rh": Vector3(0.05, -0.04, -0.27), "lh": Vector3(-0.05, -0.11, -0.24), "shrug": 0.025}, RUB], [1.0, {}]]],
	"beckon": [2.4, [[0.2, {"lean": 0.08}, R_OFFER], [0.34, {"hr": 0.12}, R_COME], [0.48, {"hr": 0.12}, R_OFFER], [0.62, {"hr": 0.1}, R_COME], [1.0, {}]]],
	"peek": [2.8, [[0.2, {"hy": 0.9, "twist": 0.35, "lean": 0.08, "gaze": 0.0, "drop": 0.02}], [0.42, {"hy": 0.95, "twist": 0.4, "gaze": 0.0, "drop": 0.02}], [0.62, {"hy": -0.5, "twist": -0.15, "gaze": 0.0}], [1.0, {}]]],
	"flourish": [2.6, [[0.2, {"rh": Vector3(0.3, 0.2, -0.28), "lean": -0.12, "hp": 0.1}, R_OFFER], [0.42, {"lean": 0.26, "hp": -0.18, "drop": 0.03}, SWEEP], [0.62, {"lean": 0.28, "hp": -0.16, "drop": 0.032}, SWEEP], [1.0, {}]]],
	# Scouts and the traveller.
	"shade_eyes": [4.0, [[0.16, {"hy": 0.3, "lean": 0.05}, L_SHADE], [0.4, {"hy": 0.5, "twist": 0.25, "lean": 0.06, "brow": -0.4}, L_SHADE], [0.7, {"hy": -0.45, "twist": -0.2, "lean": 0.07, "brow": -0.4}, L_SHADE], [1.0, {}]]],
	"swat": [1.8, [[0.2, {"hy": 0.3, "look": -0.6}, L_SWAT], [0.34, {"lh": Vector3(-0.1, 0.3, -0.27), "lf": Vector3(0.5, 0.8, 0.0), "hy": -0.1, "hr": -0.1}, L_SWAT],
		[0.5, {"lh": Vector3(-0.3, 0.24, -0.22), "lf": Vector3(-0.3, 0.9, 0.0), "hy": 0.2}, L_SWAT], [1.0, {}]]],
	"stroke_beard": [3.2, [[0.18, {"lh": Vector3(-0.07, 0.23, -0.24), "hp": 0.06}, L_BEARD], [0.38, {"lh": Vector3(-0.07, 0.15, -0.27), "lc": 0.75, "hp": 0.08}, L_BEARD], [0.54, {"lh": Vector3(-0.07, 0.23, -0.24), "hr": 0.08}, L_BEARD],
		[0.74, {"lh": Vector3(-0.07, 0.15, -0.27), "lc": 0.75, "brow": -0.4}, L_BEARD], [1.0, {}]]],
	"lift_lamp": [4.2, [[0.18, {"lh": Vector3(-0.25, 0.2, -0.34), "hy": 0.35, "gaze": 0.0}, L_LAMP], [0.4, {"lh": Vector3(-0.3, 0.24, -0.32), "hy": 0.6, "twist": 0.25, "lean": 0.06, "gaze": 0.0, "brow": 0.5}, L_LAMP],
		[0.66, {"lh": Vector3(-0.14, 0.22, -0.38), "hy": -0.45, "twist": -0.25, "lean": 0.06, "gaze": 0.0, "brow": 0.5}, L_LAMP], [1.0, {}]]],
	"wipe_brow_r": [2.6, [[0.22, {"rh": Vector3(0.17, 0.42, -0.21), "rf": Vector3(-0.9, 0.3, 0.1), "rp": Vector3(-0.1, -0.2, 1.0), "hp": 0.06}, R_SCRATCH], [0.45, {"rh": Vector3(0.05, 0.43, -0.23), "rf": Vector3(-0.9, 0.3, 0.1), "rp": Vector3(-0.1, -0.2, 1.0), "hr": -0.08}, R_SCRATCH], [0.62, {"shrug": 0.02, "lean": -0.03, "hp": 0.1}], [1.0, {}]]],
	"scratch_head": [2.8, [[0.2, {"hr": -0.12}, R_SCRATCH], [0.32, {"rh": Vector3(0.21, 0.48, -0.05), "rc": 0.75, "hr": -0.14}, R_SCRATCH], [0.44, {"hr": -0.14, "brow": -0.5}, R_SCRATCH],
		[0.56, {"rh": Vector3(0.21, 0.48, -0.05), "rc": 0.75, "hr": -0.1}, R_SCRATCH], [0.74, {"shrug": 0.03, "brow": 0.8}], [1.0, {}]]],
}

static var _built := {}


## A move as [seconds, [[time, {channels}], ...]] with its named poses merged in; [] if there is none.
static func move(name: String) -> Array:
	if _built.has(name):
		return _built[name]
	var out := []
	match name:
		"wave": out = [2.0, _wave(L_WAVE, "l", 1.0)]
		"wave_r": out = [2.0, _wave(R_WAVE, "r", 1.0)]
		"wave_small": out = [1.7, _wave(L_WAVE.merged({"lh": Vector3(-0.26, 0.16, -0.22)}, true), "l", 0.6)]
		_:
			if MOVES.has(name):
				var keys := []
				for k: Array in MOVES[name][1]:
					keys.append([k[0], (k[1] as Dictionary).merged(k[2]) if k.size() > 2 else k[1]])
				out = [MOVES[name][0], keys]
	_built[name] = out
	return out


## A raised hand rocking from the wrist.
static func _wave(pose: Dictionary, side: String, amp: float) -> Array:
	var keys := []
	var s := 1.0 if side == "r" else -1.0
	for i in 5:
		var d := pose.duplicate()
		var k := (1.0 if i % 2 == 0 else -1.0) * amp * s
		d[side + "f"] = Vector3(0.1 * s + 0.5 * k, 1.0, -0.1)
		d[side + "h"] = (pose[side + "h"] as Vector3) + Vector3(0.028 * k, 0.0, 0.0)
		d.merge({"side": -0.05 * s, "hr": 0.08 * s, "brow": 0.8, "jaw": 0.35 if i < 3 else 0.0})
		keys.append([0.2 + 0.14 * i, d])
	keys.append([1.0, {}])
	return keys


## One full pose out of a stand's pieces.
static func stand(pieces: Array) -> Dictionary:
	var out := HANG.duplicate()
	for p: Dictionary in pieces:
		out.merge(p, true)
	return out
