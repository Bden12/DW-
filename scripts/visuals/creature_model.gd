class_name CreatureModel
extends Node3D
## A creature's look (docs/art): either a stand-in built from primitive parts (ModelLibrary
## recipes) with procedural animation, or a real model dropped in at res://art/models/<id>.glb
## (or .tscn) that plays named animations. Game code only talks to this class:
##   trigger(action, duration, from), flash(on), impact(), and it reads the owner's velocity for
##   idle / move.
## Origin = between the feet, -Z = forward, 1 unit = 1 m (the same contract for real models).
##
## The procedural animation (docs/art/README.md §7, Animation) follows the classic principles:
## - Locomotion is driven by distance, not time: each foot is planted while it's on the ground
##   (no foot sliding), cadence and stride grow with speed, and past the walk-run change
##   (Froude number ~0.5) the gait becomes a run with a moment in the air each step.
## - The body bobs with the steps (inverted pendulum when walking: lowest at contact, highest at
##   passing; spring-mass when running: lowest mid-stance), hips swing and twist over the
##   planted foot, arms counter-swing, and it leans into speed, acceleration and turns.
## - Secondary motion: the head steadies against the body and leads turns; tails lag and
##   follow through on springs; stopping or starting overshoots and settles.
## - Actions are keyed poses with easing: anticipation (wind-up, squash) → a fast strike
##   (stretch) to the contact pose → follow-through past it → an eased recovery. Every action
##   starts from whatever pose the body is in, so nothing pops.
## - Hits flinch away from the attacker and shake in place during hitstop; deaths pop up,
##   fall, bounce once and settle.

## A foot (or a hopper's two feet, or a body) touched down: where, and how hard (about 0.5-1.2).
signal stepped(at: Vector3, weight: float)

const ACTIONS := ["attack", "attack2", "charge", "strike", "shoot", "windup", "recover", "cast", "hit", "special", "die"]
## How long each one-shot pose lasts by default (seconds); trigger() can override it.
const ACTION_TIME := {"attack": 0.3, "attack2": 0.3, "charge": 0.5, "strike": 0.35, "shoot": 0.22,
	"windup": 0.55, "recover": 0.22, "cast": 0.45, "hit": 0.4, "special": 0.7, "die": 0.9,
	"guard": 60.0, "parry": 0.3}
## Actions a flinch can't interrupt.
const UNINTERRUPTIBLE := ["attack", "attack2", "charge", "strike", "shoot", "windup", "cast", "special", "guard", "parry"]
## Held poses of the shared set (reached in 0.3 s, then held for as long as the action lasts).
const HOLDS := ["guard"]

## Keyed poses: [time 0..1, {channel: value}, easing into this key]. The pose before the first
## key is wherever the body was when the action began. Channels (all default 0):
##   lunge (m forward), rise (m up), lean (rad, + = forward), roll (rad), twist (rad, + = left),
##   sq (+ stretch / - squash), tuck (0-1, legs with knees: one up, one trailing, as in a jump), arm / off (weapon / other arm pitch, - = raise forward),
##   fall (rad: the whole body tips back over its heels),
##   arm_yaw (weapon arm sweep, + = toward the left), head (pitch, + = down), stance (legs apart).
## Weapon move sets add off_yaw, blade, spin and air (MoveSets).
## Easing: "in" accelerates (wind-ups, falls), "out" decelerates (strikes: fast start, then settle),
## "io" both (recoveries).
const KEYS := {
	# Forehand slash, right to left: the blade sweeps flat across the front. A short cock to the
	# right (hips turn with it), a whip across, a follow-through past the target.
	"attack": [
		[0.16, {"arm": -0.25, "arm_yaw": -1.2, "twist": -0.4, "sq": -0.08, "lunge": -0.05, "lean": -0.06, "stance": 0.12, "off": 0.3}, "io"],
		[0.32, {"arm": -0.5, "arm_yaw": 1.0, "twist": 0.45, "sq": 0.1, "lunge": 0.3, "lean": 0.22, "stance": 0.3, "off": -0.6}, "out"],
		[0.66, {"arm": -0.4, "arm_yaw": 1.4, "twist": 0.55, "lunge": 0.34, "lean": 0.18, "stance": 0.3, "off": -0.5}, "out"],
		[1.0, {}, "io"]],
	# Backhand, left to right (the second hit of a combo).
	"attack2": [
		[0.16, {"arm": -0.35, "arm_yaw": 1.3, "twist": 0.4, "sq": -0.08, "lunge": -0.04, "lean": -0.05, "stance": 0.12, "off": -0.4}, "io"],
		[0.32, {"arm": -0.55, "arm_yaw": -1.0, "twist": -0.45, "sq": 0.1, "lunge": 0.3, "lean": 0.22, "stance": 0.3, "off": 0.5}, "out"],
		[0.66, {"arm": -0.45, "arm_yaw": -1.35, "twist": -0.55, "lunge": 0.34, "lean": 0.18, "stance": 0.3, "off": 0.4}, "out"],
		[1.0, {}, "io"]],
	# Overhead finisher / charged blow: wound up behind the head, a stretch as it comes over,
	# then a slam that ends with the blade pointing at the ground in front, and a squash.
	"charge": [
		[0.26, {"arm": -2.9, "off": -1.6, "lean": -0.28, "sq": -0.13, "rise": -0.04, "lunge": -0.08, "head": -0.2, "stance": 0.2}, "io"],
		[0.36, {"arm": -1.5, "off": -0.6, "lean": 0.2, "sq": 0.16, "rise": 0.05, "lunge": 0.25, "stance": 0.35}, "in"],
		[0.44, {"arm": 0.45, "off": 0.4, "lean": 0.5, "sq": -0.15, "rise": -0.05, "lunge": 0.45, "head": 0.15, "stance": 0.4}, "out"],
		[0.72, {"arm": 0.4, "off": 0.3, "lean": 0.42, "sq": -0.06, "lunge": 0.45, "head": 0.1, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],
	# An enemy's blow after its wind-up: straight to contact from the held anticipation (a claw
	# or ram: arms thrown forward).
	"strike": [
		[0.22, {"arm": -1.5, "arm_yaw": 0.5, "off": -1.2, "lean": 0.45, "sq": 0.14, "lunge": 0.4, "twist": 0.3, "head": 0.1, "stance": 0.35}, "out"],
		[0.32, {"arm": -1.2, "arm_yaw": 0.7, "off": -1.0, "lean": 0.4, "sq": -0.1, "lunge": 0.42, "twist": 0.35, "stance": 0.35}, "out"],
		[0.6, {"arm": -1.1, "arm_yaw": 0.7, "off": -0.9, "lean": 0.35, "lunge": 0.4, "twist": 0.3, "stance": 0.35}, "out"],
		[1.0, {}, "io"]],
	# Firing: brace, a sharp recoil that kicks the arm up, back.
	"shoot": [
		[0.12, {"arm": -0.15, "off": -0.9, "lean": 0.08, "sq": -0.04}, "out"],
		[0.3, {"arm": -0.6, "off": -1.1, "lean": -0.18, "lunge": -0.12, "sq": 0.05, "head": -0.1}, "out"],
		[1.0, {}, "io"]],
	# Held anticipation before a blow: crouch, draw back, arms cocked high (it trembles).
	"windup": [
		[0.35, {"arm": -2.5, "arm_yaw": -0.6, "off": -2.0, "lean": -0.22, "sq": -0.14, "lunge": -0.12, "twist": -0.3, "head": 0.1, "stance": 0.25}, "io"],
		[1.0, {"arm": -2.6, "arm_yaw": -0.7, "off": -2.1, "lean": -0.26, "sq": -0.17, "lunge": -0.14, "twist": -0.34, "head": 0.12, "stance": 0.28}, "io"]],
	# Guard: a braced crouch behind both arms brought up in front (the shield's around it).
	"guard": [
		[0.4, {"arm": -1.3, "arm_yaw": 0.5, "off": -1.4, "lean": 0.12, "sq": -0.1, "lunge": -0.06, "head": 0.18, "stance": 0.32, "twist": 0.1}, "out"],
		[1.0, {"arm": -1.35, "arm_yaw": 0.55, "off": -1.45, "lean": 0.14, "sq": -0.11, "lunge": -0.07, "head": 0.2, "stance": 0.34, "twist": 0.1}, "io"]],
	# Parry: a sharp shove out from the guard as the blow meets the shield, then back behind it.
	"parry": [
		[0.15, {"arm": -1.8, "arm_yaw": 0.2, "off": -1.9, "lean": 0.3, "sq": 0.12, "lunge": 0.22, "head": 0.05, "stance": 0.4}, "out"],
		[0.5, {"arm": -1.6, "arm_yaw": 0.3, "off": -1.7, "lean": 0.24, "sq": 0.04, "lunge": 0.18, "stance": 0.4}, "out"],
		[1.0, {"arm": -1.35, "arm_yaw": 0.55, "off": -1.45, "lean": 0.14, "sq": -0.11, "lunge": -0.07, "head": 0.2, "stance": 0.34, "twist": 0.1}, "io"]],
	# Ease back to rest from whatever pose it's in (a charge let go too early).
	"recover": [[1.0, {}, "io"]],
	# Emergence (SpawnStyle): hunched and clawing at the surface, then heaving itself up and out
	# with its arms high, then a shake as it finds its feet. The climb itself is the body's own
	# tween (Enemy.emerge); this is the effort.
	"emerge": [
		[0.3, {"sq": -0.2, "lean": 0.4, "head": 0.35, "arm": -0.9, "off": -0.9, "stance": 0.3}, "out"],
		[0.65, {"sq": 0.12, "lean": -0.15, "head": -0.3, "arm": -1.7, "off": -1.6, "stance": 0.25, "rise": 0.05}, "io"],
		[0.85, {"sq": -0.06, "lean": 0.08, "roll": 0.08, "stance": 0.2}, "io"],
		[1.0, {}, "io"]],
	# Gather up and in, then release forward.
	"cast": [
		[0.38, {"arm": -2.5, "off": -2.5, "lean": -0.25, "sq": 0.12, "rise": 0.05, "head": -0.4}, "io"],
		[0.52, {"arm": -1.45, "off": -1.45, "lean": 0.16, "sq": -0.07, "lunge": 0.12, "head": 0.05}, "out"],
		[0.75, {"arm": -1.35, "off": -1.35, "lean": 0.12, "lunge": 0.1}, "out"],
		[1.0, {}, "io"]],
	# Rear up, slam down, hold the impact.
	"special": [
		[0.4, {"arm": -2.7, "off": -2.7, "lean": -0.45, "sq": 0.18, "rise": 0.15, "head": -0.35, "stance": 0.2}, "io"],
		[0.52, {"arm": -0.7, "off": -0.7, "lean": 0.42, "sq": -0.2, "rise": -0.04, "lunge": 0.2, "head": 0.2, "stance": 0.4}, "in"],
		[0.8, {"arm": -0.8, "off": -0.8, "lean": 0.35, "sq": -0.08, "lunge": 0.2, "head": 0.15, "stance": 0.4}, "out"],
		[1.0, {}, "io"]],
	# Flinch away from the blow (lean/roll are turned toward the attacker in _evaluate), overshoot back.
	"hit": [
		[0.12, {"lean": -0.3, "lunge": -0.3, "sq": -0.14, "head": -0.4, "arm": -0.7, "off": -0.7, "twist": 0.2}, "out"],
		[0.35, {"lean": -0.24, "lunge": -0.26, "sq": -0.08, "head": -0.3, "arm": -0.5, "off": -0.5, "twist": 0.15}, "out"],
		[0.6, {"lean": 0.08, "lunge": 0.02, "sq": 0.04, "head": 0.08}, "io"],
		[1.0, {}, "io"]],
	# Knocked up and back, a fall that speeds up (the whole body tips over its heels), one
	# bounce, then it settles flat.
	"die": [
		[0.22, {"fall": 0.25, "lean": -0.3, "rise": 0.14, "sq": 0.12, "head": -0.4, "arm": -1.6, "off": -1.6}, "out"],
		[0.52, {"fall": 1.5, "lean": -0.15, "rise": 0.0, "sq": -0.22, "head": 0.3, "arm": -2.2, "off": -2.2}, "in"],
		[0.66, {"fall": 1.32, "lean": -0.1, "rise": 0.06, "sq": -0.04, "head": -0.1, "arm": -2.0, "off": -2.0}, "out"],
		[0.8, {"fall": 1.5, "rise": 0.0, "sq": -0.16, "head": 0.2, "arm": -2.3, "off": -2.3}, "in"],
		[1.0, {"fall": 1.5, "sq": -0.12, "head": 0.15, "arm": -2.3, "off": -2.3}, "out"]],
}
## Each action's contact frame (share of its time): hitstop holds this pose.
const CONTACT := {"parry": 0.15, "attack": 0.32, "attack2": 0.32, "charge": 0.44, "strike": 0.22, "shoot": 0.12,
	"cast": 0.52, "special": 0.52}

## Gait constants (see gait_cycle / cadence).
const WALK_DUTY := 0.62       # share of a cycle each foot is down when walking
const RUN_DUTY := 0.38        # ... when running (both feet off the ground between steps)
const WING_SHUT := -1.5        # rad: a folded wing hangs straight down from the shoulder ("fold")
const WING_LAID := Vector2(0.35, 1.0)      # rad: a bird's folded wing goes back this far at the shoulder and at the wrist ("shut")
const TIP_FLARE := 0.42        # rad: and its outer half stands out at the hem
const SHUTTER_SWING := 1.0     # rad: wing-case shutters from shut to wide open
const MAX_SWING := 0.8        # rad: how far a leg swings either side of straight down
const CLAW := Vector3(0.12, 0.55, 0.85)   # rad: a clawed arm's elbow at rest, at a run, and held up for a blow (step 611)
const HOP_REACH := 0.1        # leg lengths: how far ahead of the hip the middle of a hop's stance is
const HOP_FOLD := 0.68        # how far the leg folds in the air, of a run's
const HOCK_LOW := 0.22        # leg lengths: how far under the hip the hock stays off the ground
const SPRUNG := Vector2(-1.0, -1.05)    # leg lengths from the hip: the feet of a leap going up, and coming down
const REACHING := Vector2(0.85, -0.85)
const SLANT := 0.7            # leg lengths: how far a straight leg slants to its standing foot before the foot is dragged along
const FOLDED := 0.25          # of its height: the lowest a leg without a knee folds under a body that falls
const HOP_DOWN := Vector2(0.85, 0.4)   # a hop: the feet land at this point of the cycle and stay down for this share of it
const LUNGE_SINK := 0.2      # leg lengths: how far a big lunge lowers the hips (step 614, player forms)
const BOUNCE := 0.065         # leg lengths: how far a run throws the body up and lets it down (step 553, bodies with knees)
const CROUCH := 0.05          # leg lengths: how much lower the hips ride at a run
const CARRY := 0.45           # rad: how far up a held weapon points at a run
const WEAPON_ARM := 0.45      # how much of its swing an arm keeps when it carries something
const MIN_CADENCE := 1.6      # steps per second at the slowest shuffle
## Step 357 (playtest 4 B1): seconds a body may fall off the floor and still sound a footstep (a step
## off a ledge still lands; rising, as in a jump, is quiet at once); after that the gait keeps cycling for the pose but makes no sound, and
## the landing plays its own sound once (PlayerController._land).
const STEP_COYOTE := 0.12

var id: StringName = &""
## The body whose velocity drives idle / move (usually the owning Combatant).
var mover: Node3D
## Flyers hover and flap instead of stepping.
var flyer := false
## How it gets about: "walk" (legs alternate; four legs trot in diagonal pairs), "hop" (both feet
## together), "waddle" (no legs: rocks along), "fly". Empty = decided from its parts.
var gait := ""
## A heavy body on short legs (Magmaul) would patter: at a run it bounds instead, with less of each
## cycle on the ground and a wider swing (so fewer, longer steps at the same speed), and `heft` times
## the bob, roll and squash.
var run_duty := RUN_DUTY
var run_swing := MAX_SWING
var walk_swing := MAX_SWING       # a leg with a knee keeps its foot flat, so it reaches less far than a stick
var land_from := 0.32            # how high a leap still is ("air") as the feet of a jointed leg start down for the ground: more for a high one
var heft := 1.0
## Kick up dust where feet land when running (the player).
var dust := false
## True when a real model (glTF / scene) was loaded instead of the stand-in.
var imported := false
var anim_player: AnimationPlayer

# Pivots the procedural animation moves (all optional; a recipe decides what exists).
var hips: Node3D
var head: Node3D
var tail: Array[Node3D] = []
var skin: SkinRig                  # a skinned model: its bones copy the joints (Cindrel)
## How much of the tail's own sway shows (a tail that carries a weight barely wags). Its keyed pose: "tail" tips the whole of it forward over the
## back at its root, "curl" bends every joint after the root the same way (rad; step 438).
var tail_sway := 1.0
var legs: Array[Node3D] = []      # alternating right/left; with four, front pair first
## Legs with a knee and a foot, one per leg: the player forms' (step 553) and the enemies' that have been given them (step 610).
var knees: Array[LegIk] = []
var splays: Array[SplayLeg] = []       # legs that go out and down with a knee on top (step 616), in the order of `legs`
## The whole body runs like a player form's: bounce, turning shoulders, arms, tail, a carried weapon. An enemy with knees keeps its
## own way of going; only its legs change (_own_leg).
var strides := false
var arms: Array[Node3D] = []      # arms[0] is the weapon arm
var elbows: Array[ElbowIk] = []   # the player forms' (step 556), in the order of `arms`
var wings: Array[Node3D] = []
## The outer halves of `wings`, hinged at the wrist (step 445, Vesper): they trail the beat, and with the "fold" channel (0 spread .. 1 shut) both halves
## come down round the body and flare at the hem, so it hangs like a bell. "wing" lifts (+) or drops (-) the spread wings (rad).
var wing_tips: Array[Node3D] = []
## Wing cases that work as shutters (the Glimmerwick, GDD 20): 0 shut .. 1 wide open. Below 0 the wings flap.
var shutters := -1.0
var glows: Array[StandardMaterial3D] = []
var fores: Array[SplayLeg] = []    # the forelegs of a four-legged one, whose `arms` they are (step 620)
var fore_down := 0.0               # a hopper's front feet: down from the landing for this share of the hop (step 624)
var fore_dip := 0.0                # rad: how far it goes down onto them
var fore_low := 0.0                # m: how far they hang off the ground when it stands
var neck: Node3D                   # takes half of what the head turns
var arm_swing: Array[float] = []    # how much of the walk's swing each arm takes (1 without)
var sits := false                  # it sinks as it walks until every leg reaches its whole step (legs that are straight as modelled)
var rotor: Node3D                  # turns all the time (step 620)
var staff: Node3D                  # what the right hand holds, turned by the wrist ("staff": step 619)
var base: Node3D                   # stays on the ground while the body bends up out of it (worms, reeds: step 617)
var rump: Node3D                   # the back half of a leech, bending behind the front
var hem: Node3D                    # the foot of a robe, trailing
var lashes: Array[Node3D] = []     # the outer half of each whip (`arms`)
var _lash_at: Array[float] = [0.0, 0.0]
var _hem_x := Spring.new()
var _hem_z := Spring.new()
var _rump_y := Spring.new()
var extra_joints := {}            # name -> Node3D: joints only one kind has (the Wickgulper's "Jaw", "Stalk"), which its own code moves
## Step 451 (the Lantern Deep): 0..1, how far the dark hides it: its eyes burn and nothing else on it glows (`set_veil`).
var veil := 0.0
var _glints: Array[MeshInstance3D] = []
var _eyed := false
var _mats: Array[StandardMaterial3D] = []
var _base_colors: Array[Color] = []
var _flashing := false

var _t := 0.0
var _action := ""
var _action_t := 0.0
var _action_len := 0.3
var _from: Dictionary = {}       # the pose an action started from
var _pose: Dictionary = {}       # the action pose this frame
var _hit_dir := Vector2(0, -1)   # where the last blow came from (local x, z)
var _speed := 0.0
var _vel_local := Vector3.ZERO
var _dead := false
var _gait_hips := Transform3D.IDENTITY      # where getting about alone puts the hips (player forms): the rest is an action's
var _hips_rest := Vector3.ZERO
var _arm_rest: Array[Vector3] = []
var _leg_rest: Array[Vector3] = []
var _leg_len := 0.5
var _phase := 0.0                 # gait cycle position (1.0 = two steps, or one hop)
var _last_yaw := 0.0
var _yaw_rate := 0.0
var _run := 0.0                   # 0 walk → 1 run, smoothed
var _air := 0.0                   # 0 grounded → 1 airborne (jump pose), smoothed
var _air_up := 0.0                # airborne: +1 rising fast … -1 falling fast
var _was_air := false
var _air_t := 0.0                 # seconds continuously airborne
var _feet_quiet := false          # in the air: rising (a jump, a pull) or past STEP_COYOTE
var _shake_until := 0
var _bite := {}                   # the swing that hit something (bite)
var _recoil := Vector3.ZERO       # world metres (recoil)
var _recoil_t := 10.0             # s into it; 10 = none
var _recoil_applied := Vector3.ZERO
var _accel_lean := Spring.new()
var _bank := Spring.new()
var _settle := Spring.new()
var _head_yaw := Spring.new()
var _head_pitch := Spring.new()
var _tail_springs: Array = []
var _was_moving := false
var _lift_applied := 0.0
## An action leaves the legs running at full stride (a scene's runner): normally they shorten up and plant for a blow.
var legs_run_on := false
var _act_w := 0.0                 # 0 getting about → 1 in an action, eased (bodies with knees)
var _weapon_r: Node3D
var _vanishing := false
var _tumble_z_applied := 0.0
var _weapon_l: Node3D


## A damped spring (semi-implicit Euler, sub-stepped so large frames stay stable).
class Spring:
	var x := 0.0
	var v := 0.0

	func step(target: float, stiffness: float, damping: float, dt: float) -> float:
		var n := maxi(1, ceili(dt / 0.02))
		var h := dt / n
		for i in n:
			v += (stiffness * (target - x) - damping * v) * h
			x += v * h
		return x

	func kick(dv: float) -> void:
		v += dv


func _ready() -> void:
	# Parts are posed every rendered frame in _process; physics interpolation would blend those poses
	# with the last physics tick's and smear the model while it runs and jumps. The body it hangs
	# from is still interpolated, so the model moves smoothly with it.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if hips:
		_hips_rest = hips.position
	_arm_rest.clear()
	for a in arms:
		_arm_rest.append(a.rotation)
	_leg_rest.clear()
	for l in legs:
		_leg_rest.append(l.position)
	if not legs.is_empty():
		_leg_len = maxf(legs[0].position.y, 0.15)
	elif hips:
		_leg_len = maxf(_hips_rest.y, 0.3)
	if gait == "":
		gait = "fly" if flyer else ("walk" if not legs.is_empty() else "waddle")
	_tail_springs.clear()
	for i in tail.size():
		_tail_springs.append([Spring.new(), Spring.new()])
	if is_instance_valid(mover):
		_last_yaw = mover.global_rotation.y if mover.is_inside_tree() else mover.rotation.y
	for i in range(_base_colors.size(), _mats.size()):
		_base_colors.append(_mats[i].albedo_color)


## Registers a material so hit flashes and tints reach it.
func track(m: StandardMaterial3D) -> void:
	_mats.append(m)
	if m.emission_enabled:
		glows.append(m)


## How far the dark hides it (DeepVeil). Set at once, so one that is standing still, or asleep and not processing, changes too.
func set_veil(k: float) -> void:
	if is_equal_approx(k, veil):
		return
	veil = k
	if not _eyed:
		_eyed = true
		var eyes := _mats.filter(func(m: StandardMaterial3D) -> bool: return m.resource_name == "eye")
		_glints = DarkEyes.build(self, eyes[0].albedo_color if not eyes.is_empty() else Color.WHITE)
	for g in glows:      # one with no eyes keeps its glow: something must show
		g.emission_energy_multiplier = 1.0 if _glints.is_empty() else 1.0 - veil
	DarkEyes.show(_glints, veil)


## Plays a one-shot pose. duration < 0 uses ACTION_TIME; `from` (a world position) aims a flinch.
func trigger(action: String, duration: float = -1.0, from: Variant = null) -> void:
	# Once dead only an on-death move plays (EnemyMoves.DEATH: a corpse's fuse and burst).
	if _dead and not (action in EnemyMoves.DEATH):
		return
	# A flinch never cuts off a swing or a cast.
	if action == "hit" and (_action in UNINTERRUPTIBLE or MoveSets.KEYS.has(_action) or EnemyMoves.KEYS.has(_action)):
		return
	if action == "die":
		_dead = true
	if action == "hit" and from is Vector3:
		var xf := global_transform if is_inside_tree() else transform
		var local: Vector3 = xf.affine_inverse() * (from as Vector3)
		var d := Vector2(local.x, local.z)
		if d.length() > 0.01:
			_hit_dir = d.normalized()
	_from = _pose.duplicate()
	for i in elbows.size():
		_bend_from[i] = elbows[i].bend
	if _from.has("spin"):   # a turn cut short carries on from the nearest way round
		_from["spin"] = wrapf(_from["spin"], -PI, PI)
	if _from.get("arm", 0.0) > PI:   # an arm that went right round (the Flail's wheel) is back where it was
		_from["arm"] = wrapf(_from["arm"], -PI, PI)
	if _from.has("tumble"):  # whole turns of a roll look the same: don't unwind them
		_from["tumble"] = wrapf(_from["tumble"], -PI, PI)
	_bite = {}
	_action = action
	_action_t = 0.0
	_action_len = duration if duration > 0.0 else ACTION_TIME.get(action, MoveSets.length(action, 0.0))
	if imported and anim_player and anim_player.has_animation(action):
		anim_player.play(action)


## Seconds from the start of an action to its contact frame (hitstop waits for it).
static func contact_time(action: String, duration: float = -1.0) -> float:
	var length: float = duration if duration > 0.0 else ACTION_TIME.get(action, MoveSets.length(action, 0.0))
	return length * CONTACT.get(action, MoveSets.CONTACT.get(action, EnemyMoves.CONTACT.get(action, 0.0)))


## An action's keyed poses (the shared ones here, or a weapon family's in MoveSets).
static func keys_of(action: String) -> Array:
	return KEYS.get(action, MoveSets.KEYS.get(action, EnemyMoves.KEYS.get(action, EvolutionMoves.KEYS.get(action, []))))


## Held poses: reached in 0.3 s, then held (trembling) however long the action lasts.
static func is_hold(action: String) -> bool:
	return action in HOLDS or action in MoveSets.HOLDS or action in EnemyMoves.HOLDS


## The swing playing now has hit something: it bites (step 618, BlowFeel). Its length doesn't change and the next action clears it.
func bite(family: String, big: bool) -> void:
	if _action == "" or not BlowFeel.bites(family):
		return
	var b: Array = BlowFeel.BITE[family]
	var more := BlowFeel.BIG if big else 1.0
	var keys := keys_of(_action)
	var at := _action_t / maxf(_action_len, 0.001)
	_bite = {"at": _action_t, "hold": b[0] * more, "slow": b[1], "done": _action_t + (_action_len - _action_t) * BlowFeel.DONE,
		"kick": BlowFeel.kick_from(eval_keys(keys, maxf(at - 0.03, 0.0), _from), eval_keys(keys, at, _from), b[2] * more)}


## A blow knocks the whole drawn body `metres` along `dir` (world) and it springs back (step 618). The biggest one running wins.
func recoil(dir: Vector3, metres: float) -> void:
	dir.y = 0.0
	if metres <= 0.0 or dir.length_squared() < 0.0001 or (_recoil_t < 10.0 and _recoil.length() * BlowFeel.recoil_at(_recoil_t) > metres):
		return
	_recoil = dir.normalized() * metres
	_recoil_t = 0.0


func _apply_recoil(delta: float) -> void:
	if _recoil_t >= 10.0:
		return
	var off := Vector3.ZERO
	var w := BlowFeel.recoil_at(_recoil_t)
	_recoil_t += delta
	if w > 0.0:
		var p := get_parent_node_3d()
		off = (p.global_transform.basis.inverse() * _recoil if p and p.is_inside_tree() else _recoil) * w
	else:
		_recoil_t = 10.0
	position += off - _recoil_applied
	_recoil_applied = off


## A hit lands: shake in place for `seconds` of real time (it keeps shaking through hitstop).
func impact(seconds: float = 0.12) -> void:
	_shake_until = Sim.ms() + int(seconds * 1000.0)


## Back to the idle pose (e.g. a knocked-out player getting up).
func reset() -> void:
	_dead = false
	_action = ""
	_action_t = 0.0
	_pose = {}
	_from = {}


## Already at `speed` (m/s, straight ahead), a foot landing now: for a scene that cuts to somebody running.
func in_stride(speed: float) -> void:
	_speed = speed
	_vel_local = Vector3(0, 0, -speed)
	_phase = 0.0
	_was_moving = true
	_run = gait_cycle(speed, _leg_len, run_duty, run_swing, walk_swing).run
	_accel_lean.x = clampf(speed / 6.0, 0.0, 1.0)
	_accel_lean.v = 0.0
	_settle.x = 0.0
	_settle.v = 0.0


## The current one-shot pose ("" when idle / moving).
func current_action() -> String:
	return _action


## White hit flash on every part (an overlay on imported models).
func flash(on: bool) -> void:
	if on == _flashing:
		return
	_flashing = on
	if imported:
		for mi in find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = _flash_overlay() if on else null
		return
	if _base_colors.size() < _mats.size():
		for i in range(_base_colors.size(), _mats.size()):
			_base_colors.append(_mats[i].albedo_color)
	for i in _mats.size():
		_mats[i].albedo_color = Color.WHITE if on else _base_colors[i]
	for mi in find_children("*", "MeshInstance3D", true, false):   # painted coats take the overlay
		if (mi as MeshInstance3D).has_meta(&"coat"):
			(mi as MeshInstance3D).material_overlay = _flash_overlay() if on else null


static var _overlay: StandardMaterial3D

static func _flash_overlay() -> StandardMaterial3D:
	if _overlay == null:
		_overlay = StandardMaterial3D.new()
		_overlay.albedo_color = Color(1, 1, 1, 0.7)
		_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _overlay


## Puts a weapon (a Node3D, origin at the grip, -Z along the blade) in the right hand.
func hold(weapon: Node3D) -> void:
	_weapon_r = _put_in("hand_r", "Weapon", weapon)


## A second weapon in the other hand (Twinblades), or null to empty it.
func hold_off(weapon: Node3D) -> void:
	_weapon_l = _put_in("hand_l", "WeaponOff", weapon)


## Actions in which a two-handed weapon's off hand lets go (the free arm does its own move).
const GRIP_RELEASE := ["cast", "special", "hit", "die", "tool_raise", "tool_throw", "tool_fly", "tool_hang", "tool_yank", "tool_aim",
	"fin_sheath", "fin_catch", "fin_snuff"]
const MAX_BACK_LEAN := 0.3        # rad: the most an action leans the body back (see _animate)
const FLOOR_GAP := 0.03           # m: how close a swing's tip may come to the floor
var _grip_w := 0.0                # 0..1: how far the off hand is on the weapon's second grip
var _arm_in_w := 0.0              # 1 at rest, aiming, firing and wind-ups; 0 in a swing
var _hand_l: Node3D
var _bend_from := [0.0, 0.0]      # each elbow's bend as an action started
var _arm_x := [0.0, 0.0]          # each arm's keyed pitch, before its elbow bent


## A two-handed weapon (ModelLibrary.TWO_HAND_GRIP; the weapon carries "off_grip") is held in
## both hands. After the arms are posed, the off arm turns at the shoulder so its hand lands on
## the grip segment (the point of it the arm can reach). An arm with an elbow bends to it
## (_grip_with_elbow). Where the point is still out of reach, the weapon arm also turns in toward the off
## hand, bringing the grip in front of the chest; long arms keep their keyed swing. The weapon
## arm turns in freely standing, moving, aiming, firing and in a held wind-up; in a swing it
## turns in at most the family's swing budget (TWO_HAND_GRIP), so the keyed path (the approved silhouettes) still reads.
## What that leaves out of reach is brought in with the wrist holding the weapon to its keyed line (_bring_in, step 641).
func _two_hand_grip(delta: float) -> void:
	var on := arms.size() >= 2 and is_instance_valid(_weapon_r) and not is_instance_valid(_weapon_l) \
		and _weapon_r.has_meta("off_grip") and not _dead and _action not in GRIP_RELEASE
	_grip_w = lerpf(_grip_w, 1.0 if on else 0.0, MoveFeel.smooth(14.0, delta))
	var swing := _action != "" and not (_action in MoveSets.HOLDS or _action == "shoot" or _action.ends_with("_shot"))
	# Let go of the turned-in rest pose within the wind-up (step 394), or it drags the blow off its line.
	_arm_in_w = lerpf(_arm_in_w, 1.0 if on and not swing else 0.0, MoveFeel.smooth(28.0 if swing else 10.0, delta))
	if _grip_w < 0.01 or not is_instance_valid(_weapon_r) or not _weapon_r.has_meta("off_grip"):
		return
	# How far the weapon arm may turn in: freely at rest, a little in a swing.
	var max_in := lerpf(float(_weapon_r.get_meta("off_grip")[2]), PI, _arm_in_w)
	if not is_instance_valid(_hand_l):
		_hand_l = find_child("hand_l", true, false) as Node3D
		if _hand_l == null:
			return
	if elbows.size() >= 2:
		_grip_with_elbow(max_in)
		return
	for k in 5:
		var p := _grip_point()
		var sl := arms[1].global_position
		var reach := _hand_l.global_position.distance_to(sl)
		# Weapon arm in (or out, for a long arm and a short gun): move the grip point to the off
		# arm's reach, no further than needed.
		var gap := p.distance_to(sl) - reach
		if absf(gap) > 0.01 and k < 4 and max_in > 0.001:
			var sr := arms[0].global_position
			var t := sl + (p - sl).normalized() * reach
			max_in -= _turn_arm(arms[0], p - sr, t - sr, _grip_w, max_in)
			p = _grip_point()
		# Off arm: point the hand at the grip.
		_turn_arm(arms[1], _hand_l.global_position - sl, p - sl, _grip_w)


## The same for an arm with an elbow: the off arm bends until its hand is on the grip. Only what it can't reach (too far, or too close
## to its shoulder) is left for the weapon arm to bring to it. Measured in the hips' space, where the body's squash doesn't stretch an arm.
func _grip_with_elbow(max_in: float) -> void:
	var off := elbows[1]
	var body := off.arm.get_parent_node_3d().global_transform
	var far := off.reach(off.straight()) * 0.985
	var near := off.reach(1.8)
	var free := off.bend
	var sl := arms[1].position
	for k in 8:
		var p := _elbow_grip(body, sl, far * 0.86)
		var d := p.distance_to(sl)
		if (d > far or d < near) and max_in > 0.001:
			var sr := arms[0].position
			max_in -= _turn_arm(arms[0], body.basis * (p - sr), body.basis * (sl + (p - sl).normalized() * clampf(d, near, far) - sr), _grip_w, max_in)
			continue
		break
	_bring_in()
	_reach_grip(free)


## Step 641: both hands stay on through a swing. The weapon arm comes in just far enough for the off hand to reach the grip, and
## the wrist turns back by as much, so the weapon keeps the direction and edge the pose gave it and only its grip moves.
func _bring_in() -> void:
	var off := elbows[1]
	var body := off.arm.get_parent_node_3d().global_transform
	var inv := body.affine_inverse()
	var far := off.reach(off.straight()) * 0.985
	var near := off.reach(1.8)
	var xf := inv * _weapon_r.global_transform
	var seg: Array = _weapon_r.get_meta("off_grip")
	var a := xf.basis * (seg[0] as Vector3)
	var b := xf.basis * (seg[1] as Vector3)
	var sr := arms[0].position
	var h := xf.origin - sr
	var r := h.length()
	var least := INF
	var turn := Quaternion.IDENTITY
	for k in 17:
		# The off shoulder as the weapon hand sees it, if the off hand held this point of the grip.
		var c := arms[1].position - sr - a.lerp(b, k / 16.0)
		var d := h.distance_to(c)
		if d >= near and d <= far:
			return
		var want := clampf(d, near, far)
		var to := acos(clampf((r * r + c.length_squared() - want * want) / (2.0 * r * c.length()), -1.0, 1.0))
		var by := h.angle_to(c) - to      # + = toward the off shoulder
		if absf(by) >= least:
			continue
		# Round through the front of the body, the more so the further it has to come: an arm flung out to the far side has no
		# nearest way in, and would flip from one to another.
		var by_way := h / r + Vector3.FORWARD * 2.5 * clampf(by / 0.8, 0.0, 1.0)
		var axis := c.cross(by_way)
		if axis.length() > 0.0001:
			least = absf(by)
			turn = Quaternion(h / r, c.normalized().rotated(axis.normalized(), to))
	var q := Basis(Quaternion.IDENTITY.slerp(turn, _grip_w))
	var held := (body.basis.inverse() * _weapon_r.global_basis)
	arms[0].basis = (q * arms[0].basis).orthonormalized()
	_weapon_r.global_basis = body.basis * held


## The off arm bends and turns until its hand is on the grip. `free` is its bend with nothing to hold.
func _reach_grip(free: float) -> void:
	var off := elbows[1]
	var body := off.arm.get_parent_node_3d().global_transform
	var sl := arms[1].position
	var p := _elbow_grip(body, sl, off.reach(off.straight()) * 0.985 * 0.86)
	off.rebend(lerpf(free, off.bend_for(p.distance_to(sl)), _grip_w))
	_turn_arm(arms[1], _hand_l.global_position - arms[1].global_position, body.basis * (p - sl), _grip_w)


## The point of the off-hand grip segment nearest to `want` from the off shoulder, in the hips' space.
func _elbow_grip(body: Transform3D, sl: Vector3, want: float) -> Vector3:
	var seg: Array = _weapon_r.get_meta("off_grip")
	var xf := body.affine_inverse() * _weapon_r.global_transform
	var a: Vector3 = xf * (seg[0] as Vector3)
	var b: Vector3 = xf * (seg[1] as Vector3)
	var best := a
	for k in 17:
		var p := a.lerp(b, k / 16.0)
		if absf(p.distance_to(sl) - want) < absf(best.distance_to(sl) - want):
			best = p
	return best


const COCKED := Vector2(1.15, 0.65)      # rad: an elbow drawn back before a blow, and with both hands on the weapon
const EASY := Vector2(0.28, 0.55) # rad: hanging at rest, and out of the way of a blow by the other arm
const RUNNING := Vector2(1.35, 0.95)     # rad: at a run, empty and with a weapon


## How far an elbow is bent at a run, `fwd` -1 (the arm behind) .. 1 (in front).
func _run_elbow(i: int, fwd: float) -> float:
	var held := _weapon_r if i == 0 else _weapon_l
	if not is_instance_valid(held):
		return (RUNNING.x + 0.22 * fwd) * lerpf(1.0, 0.75, clampf(heft - 1.0, 0.0, 1.0))
	if held.has_meta("tip") and _worn_long(held.get_meta("tip")):
		return 0.2
	return (RUNNING.y + 0.12 * fwd) * lerpf(1.0, 0.75, clampf(heft - 1.0, 0.0, 1.0))


## How far an elbow is bent now. A blow's comes from its timing: drawn in as it is cocked, thrown out so the arm is at its full
## reach on the contact frame, and loose again after the follow-through. Keys may say it instead (channels elbow, off_elbow).
func _elbow(i: int, moving: float, dt: float) -> float:
	var side := 1.0 if i == 0 else -1.0
	var said := "elbow" if i == 0 else "off_elbow"
	var to := EASY.x + 0.12 * moving
	to = lerpf(to, _run_elbow(i, -side * cos(TAU * _phase - 0.35)), _run * moving)
	to = lerpf(to, 0.75, _air)
	if _action != "":
		var cocked := COCKED.y if is_instance_valid(_weapon_r) and _weapon_r.has_meta("off_grip") else COCKED.x
		if _pose.has(said):
			return lerpf(float(_bend_from[i]), _pose[said], clampf(_action_t / 0.1, 0.0, 1.0))
		var keys := keys_of(_action)
		var hit_at := contact_time(_action, 1.0)
		var arm_ch := "arm" if i == 0 else "off"
		if is_hold(_action):
			to = cocked if not keys.is_empty() and float(keys[0][1].get(arm_ch, 0.0)) < -0.9 else EASY.y
		elif hit_at > 0.2 and _strikes(keys, hit_at, i):
			var p := clampf(_action_t / maxf(_action_len, 0.001), 0.0, 1.0)
			var back: float = minf(keys[0][0], hit_at * 0.7)
			if p < back:
				return lerpf(float(_bend_from[i]), cocked, smoothstep(0.0, back, p))
			if p < hit_at:
				var u := (p - back) / (hit_at - back)
				return cocked * (1.0 - u * u)
			return EASY.x * smoothstep(lerpf(hit_at, 1.0, 0.45), 1.0, p)
		elif _action != "die":
			to = EASY.y
	return lerpf(elbows[i].bend, to, MoveFeel.smooth(18.0, dt))


## Whether an arm is one that lands the blow: the other arm if it is out in front on the contact frame, the weapon arm unless only the other is.
static func _strikes(keys: Array, hit_at: float, i: int) -> bool:
	var at := eval_keys(keys, hit_at, {})
	var other: bool = at.get("off", 0.0) < -0.85
	return other if i == 1 else (not other or absf(at.get("arm", 0.0)) > 0.85)


## A swing's weapon stops at the floor instead of going through it, whatever the form's size: the wrist
## tilts it up until the tip rests on the ground the body stands on. Worn weapons (fists) have no wrist.
func _keep_off_floor(w: Node3D) -> void:
	if not is_instance_valid(w) or not w.is_inside_tree() or not w.has_meta("tip"):
		return
	var tip: Vector3 = w.get_meta("tip")
	if absf(tip.z) < 0.01:
		return
	var gs := global_transform.basis.get_scale().y
	var floor_y := global_position.y - _lift_applied * gs + FLOOR_GAP
	for k in 2:
		var grip := w.global_position
		var d := w.global_transform * tip - grip
		if grip.y + d.y >= floor_y or grip.y <= floor_y:
			return
		var flat := Vector3(d.x, 0, d.z)
		if flat.length() < 0.01:
			return
		var up := asin(clampf((floor_y - grip.y) / d.length(), -1.0, 1.0)) - asin(clampf(d.y / d.length(), -1.0, 1.0))
		var axis := (w.get_parent_node_3d().global_basis.inverse() * flat.cross(Vector3.UP)).normalized()
		w.basis = Basis(axis, up) * w.basis


## The point of the held weapon's off-hand grip segment whose distance from the off shoulder is
## nearest the off arm's reach.
func _grip_point() -> Vector3:
	var seg: Array = _weapon_r.get_meta("off_grip")
	var xf := _weapon_r.global_transform
	var a: Vector3 = xf * (seg[0] as Vector3)
	var b: Vector3 = xf * (seg[1] as Vector3)
	var sl := arms[1].global_position
	var reach := _hand_l.global_position.distance_to(sl)
	var best := a
	var best_err := INF
	for k in 9:
		var p := a.lerp(b, k / 8.0)
		var err := absf(p.distance_to(sl) - reach)
		if err < best_err:
			best_err = err
			best = p
	return best


## Turns an arm pivot so the world direction `from` comes round to `to` (by share w, at most
## max_angle), working in the parent's space so a squashed body never writes scale into the arm.
## Returns the angle turned.
func _turn_arm(arm: Node3D, from: Vector3, to: Vector3, w: float, max_angle: float = PI) -> float:
	var inv := arm.get_parent_node_3d().global_basis.inverse()
	var f := (inv * from).normalized()
	var t := (inv * to).normalized()
	if f.length() < 0.5 or t.length() < 0.5 or f.dot(t) < -0.999:
		return 0.0
	var full := Quaternion(f, t)
	var share := w * minf(1.0, max_angle / maxf(full.get_angle(), 0.0001))
	var q := Quaternion.IDENTITY.slerp(full, share)
	arm.basis = (Basis(q) * arm.basis).orthonormalized()
	return q.get_angle()


func _put_in(hand_name: String, node_name: String, weapon: Node3D) -> Node3D:
	var hand := find_child(hand_name, true, false) as Node3D
	var old := find_child(node_name, true, false)
	if old:
		old.get_parent().remove_child(old)
		ModelLibrary.discard(old)
	if weapon == null:
		return null
	if hand == null:
		weapon.free()
		return null
	weapon.name = node_name
	weapon.set_meta("tip", SwingPath.tip_of(weapon))
	weapon.scale = Vector3.ONE * ModelLibrary.weapon_scale(id)
	hand.add_child(weapon)
	return weapon


func _process(delta: float) -> void:
	_t += delta
	_apply_recoil(delta)
	_read_mover(delta)
	if _action != "":
		_action_t += delta
		if _action_t >= _action_len and not _dead:
			_action = ""
			_from = {}
	if imported:
		_pose = _evaluate()
		_drive_imported()
		return
	# Step 116 (X1): a model the camera can't see is posed at about 10 Hz with the time it
	# gathered (its phase, springs and footsteps carry on, nothing pops when it comes back).
	_lod_t -= delta
	if _lod_t <= 0.0:
		_lod_t = 0.2 + 0.1 * float(randi() % 7) / 7.0   # staggered between models
		_off_screen = _check_off_screen()
	if _off_screen:
		_lod_acc += delta
		if _lod_acc < OFFSCREEN_STEP:
			return
		delta = _lod_acc
	_lod_acc = 0.0
	_pose = _evaluate()
	_animate(delta)


const OFFSCREEN_STEP := 0.1       # seconds between poses of a model that is off screen
const NEAR_FULL_RATE := 14.0      # metres from the camera inside which a model is always posed fully
var _lod_t := 0.0
var _lod_acc := 0.0
var _off_screen := false


## True when the camera can't see this model: far from it, and none of a few points around its
## body is inside the view (margin for large bodies). No camera (headless tests): never.
func _check_off_screen() -> bool:
	if not is_inside_tree():
		return false
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var c := global_position
	if c.distance_to(cam.global_position) < NEAR_FULL_RATE:
		return false
	var r := 3.0 + 2.0 * global_transform.basis.get_scale().y
	for o in [Vector3(0, r * 0.5, 0), Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r), Vector3(0, r, 0)]:
		if cam.is_position_in_frustum(c + o):
			return false
	return true


func _read_mover(delta: float) -> void:
	if not is_instance_valid(mover) or not ("velocity" in mover):
		_speed = lerpf(_speed, 0.0, MoveFeel.smooth(10.0, delta))
		_vel_local = _vel_local.lerp(Vector3.ZERO, MoveFeel.smooth(10.0, delta))
		return
	var v: Vector3 = mover.velocity
	if mover is PlayerController and (mover as PlayerController).is_carried():
		v = Vector3(0.0, v.y, 0.0)   # riding (step 623): you stand, the leaf moves
	# Leaving the ground needs real vertical speed (no flicker on bumps); once up, it stays up until
	# the floor is touched (step 278: the hang at the apex, |vy| ~ 0, no longer read as a landing).
	var in_air: bool = mover is CharacterBody3D and not (mover as CharacterBody3D).is_on_floor() \
		and not flyer and (absf(v.y) > 0.3 or _was_air)
	_air = lerpf(_air, 1.0 if in_air else 0.0, MoveFeel.smooth(14.0 if in_air else 18.0, delta))
	_air_up = lerpf(_air_up, clampf(v.y / 5.0, -1.0, 1.0), MoveFeel.smooth(12.0, delta))
	if _was_air and not in_air and _air > 0.2:
		_settle.kick(1.8)     # landing: a soft rock forward
	_was_air = in_air
	_air_t = _air_t + delta if in_air else 0.0
	_feet_quiet = in_air and (v.y > 0.3 or _air_t > STEP_COYOTE)
	v.y = 0.0
	var k := MoveFeel.smooth(8.0, delta)
	_speed = lerpf(_speed, v.length(), k)
	var yaw: float = mover.global_rotation.y if mover.is_inside_tree() else mover.rotation.y
	var inv := Basis(Vector3.UP, -yaw)
	_vel_local = _vel_local.lerp(inv * v, k)
	if delta > 0.0:
		_yaw_rate = lerpf(_yaw_rate, wrapf(yaw - _last_yaw, -PI, PI) / delta, k)
	_last_yaw = yaw


func _drive_imported() -> void:
	if anim_player == null or _action != "":
		return
	var want := "move" if _speed > 0.5 else "idle"
	if anim_player.has_animation(want) and anim_player.current_animation != want:
		anim_player.play(want)


# --- Pure maths (unit-tested) ------------------------------------------------------------

static func ease_by(u: float, kind: String) -> float:
	u = clampf(u, 0.0, 1.0)
	match kind:
		"in":
			return u * u * u
		"out":
			return 1.0 - pow(1.0 - u, 3.0)
		"io":
			return u * u * (3.0 - 2.0 * u)
	return u


## The pose `p` (0..1) of the way through an action's keys, starting from pose `from`.
static func eval_keys(keys: Array, p: float, from: Dictionary) -> Dictionary:
	var prev_t := 0.0
	var prev: Dictionary = from
	for k in keys:
		var kt: float = k[0]
		if p <= kt:
			var u := ease_by((p - prev_t) / maxf(kt - prev_t, 0.0001), k[2])
			var out := {}
			for ch in prev:
				out[ch] = lerpf(prev[ch], k[1].get(ch, 0.0), u)
			for ch in k[1]:
				if not out.has(ch):
					out[ch] = lerpf(0.0, k[1][ch], u)
			return out
		prev_t = kt
		prev = k[1]
	return prev.duplicate()


## How fast and how far a gait steps at `speed` (m/s) on legs `leg` long (m):
## {"run": 0..1, "duty": share of a cycle a foot is down, "cadence": steps/s, "stride": m per step}.
## The walk turns into a run around Froude number v²/(g·leg) = 0.5, as animals do. The step is
## as long as a planted foot can sweep under the body (shorter when slow, so it doesn't creep).
## `run_d` / `run_s`: the duty and swing of a full run, for a model with its own (run_duty, run_swing); `walk_s`: the swing of a walk.
static func gait_cycle(speed: float, leg: float, run_d := RUN_DUTY, run_s := MAX_SWING, walk_s := MAX_SWING) -> Dictionary:
	var froude := speed * speed / (9.8 * maxf(leg, 0.05))
	var run := smoothstep(0.3, 0.7, froude)
	var duty := lerpf(WALK_DUTY, run_d, run)
	var reach := 2.0 * leg * sin(lerpf(walk_s, run_s, run)) * clampf(0.45 + 0.55 * sqrt(froude / 0.5), 0.45, 1.0)
	# A foot is down for duty x 2 steps; in that time the body passes over it: that's its sweep.
	var cadence := maxf(MIN_CADENCE * clampf(speed / 0.5, 0.0, 1.0), duty * 2.0 * speed / reach)
	return {"run": run, "duty": duty, "cadence": cadence, "stride": speed / maxf(cadence, 0.001)}


## A leg's swing angle (rad, + = foot forward) and lift (0..1) at cycle position `ph` (0..1):
## planted from contact (ph 0) for `duty` of the cycle, then it swings forward through the air.
## While planted the foot moves back under the body at exactly the body's speed.
static func leg_pose(ph: float, duty: float, sweep: float, leg: float) -> Vector2:
	ph = fposmod(ph, 1.0)
	var half := clampf(sweep * 0.5 / leg, -0.99, 0.99)
	if ph < duty:
		var x := lerpf(half, -half, ph / duty) * leg   # foot offset ahead of the hip
		return Vector2(asin(clampf(x / leg, -0.99, 0.99)), 0.0)
	var u := (ph - duty) / (1.0 - duty)
	var e := ease_by(u, "io")
	return Vector2(asin(lerpf(-half, half, e)), sin(u * PI))


# --- Procedural animation ----------------------------------------------------------------

func _evaluate() -> Dictionary:
	if _action == "":
		return {}
	var keys: Array = keys_of(_action)
	var p := clampf(_action_t / maxf(_action_len, 0.001), 0.0, 1.0)
	if is_hold(_action):
		# A wind-up reaches its pose in a fixed time and then holds it, however long it lasts.
		p = clampf(_action_t / 0.3, 0.0, 1.0)
	if not _bite.is_empty():
		p = clampf(BlowFeel.moment(_action_t, _bite.at, _bite.hold, _bite.slow, _bite.done) / maxf(_action_len, 0.001), 0.0, 1.0)
	var pose := eval_keys(keys, p, _from)
	if not _bite.is_empty() and _action_t < _bite.done:
		var k := BlowFeel.kick_at(_action_t - _bite.at, _bite.done - _bite.at)
		for ch: String in _bite.kick:
			pose[ch] = pose.get(ch, 0.0) + _bite.kick[ch] * k
	if _action == "hit":
		# Lean away from the blow: back from the front, sideways from the side.
		var lean: float = pose.get("lean", 0.0)
		pose["lean"] = lean * -_hit_dir.y
		pose["roll"] = pose.get("roll", 0.0) - lean * _hit_dir.x
		pose["lunge"] = pose.get("lunge", 0.0) * -_hit_dir.y
	return pose


func _ch(p_name: String) -> float:
	return _pose.get(p_name, 0.0)


func _animate(delta: float) -> void:
	var dt := clampf(delta, 0.0, 0.1)
	var gs := global_transform.basis.get_scale().y if is_inside_tree() else 1.0
	var leg_w := _leg_len * maxf(gs, 0.01)                # leg length in world metres
	var cyc := gait_cycle(_speed, leg_w, run_duty, run_swing, walk_swing)
	_run = lerpf(_run, cyc.run, clampf(6.0 * dt, 0.0, 1.0))
	var moving := smoothstep(0.15, 1.2, _speed)
	var acting := 0.0 if _action == "" else 1.0
	# Distance-driven phase: one cycle is two steps (one hop).
	var cadence: float = cyc.cadence
	var per_cycle := 2.0
	if gait == "hop":
		# A hop covers about four and a half leg lengths.
		cadence = maxf(1.5 * clampf(_speed / 0.5, 0.0, 1.0), _speed / (4.5 * leg_w))
		per_cycle = 1.0
	var dphase := cadence * dt / per_cycle * (1.0 if _speed > 0.05 else 0.0)
	_phase = fposmod(_phase + dphase, 1.0)

	# Start / stop: a jolt the settle spring rocks back from.
	var now_moving := _speed > 0.8
	if now_moving != _was_moving:
		_settle.kick(1.6 if not now_moving else -1.0)
		_was_moving = now_moving
	var settle := _settle.step(0.0, 140.0, 9.0, dt)

	var accel := _accel_lean.step(clampf(-_vel_local.z / 6.0, -1.0, 1.0), 60.0, 11.0, dt)
	var bank := _bank.step(clampf(-_yaw_rate * _speed * 0.035, -0.35, 0.35), 90.0, 13.0, dt)

	var bob := 0.0
	var lift_all := 0.0       # the whole model off the ground (hops)
	var sway := 0.0
	var roll := 0.0
	var twist := 0.0
	var sq := 1.0
	var lean := 0.0
	var leg_angles: Array[float] = []
	var leg_lifts: Array[float] = []
	var breathe := sin(_t * TAU / 2.8)

	match gait:
		"fly":
			bob = 0.1 * sin(_t * 2.6) + 0.04 * sin(_t * 5.3)
			lean = 0.3 * moving
			roll = bank * 2.0
		"hop":
			# One hop per cycle: crouch (squash) → launch (stretch) → arc → land (squash).
			var ph := _phase
			var air := clampf((ph - 0.25) / 0.6, 0.0, 1.0)
			# Ballistic height for the time in the air (g T² / 8), exaggerated 2.5x, capped.
			var t_air := 0.6 / maxf(cadence, 0.1)
			var height := minf(2.5 * 9.8 * t_air * t_air / 8.0 / maxf(gs, 0.01), 0.75 * _leg_len) * moving
			lift_all = height * sin(air * PI) if ph >= 0.25 and ph < 0.85 else 0.0
			var crouch := 0.0
			if ph < 0.25:
				crouch = sin(ph / 0.25 * PI)               # land and push off
			elif ph >= 0.85:
				crouch = 0.4 * sin((ph - 0.85) / 0.15 * PI * 0.5)
			sq = 1.0 - 0.16 * crouch * moving + 0.12 * moving * (sin(air * PI) if air > 0.0 and air < 0.5 else 0.0)
			lean = 0.15 * moving + 0.25 * moving * (air - 0.5) * (1.0 if ph >= 0.25 and ph < 0.85 else 0.0)
			bob -= 0.05 * _leg_len * crouch * moving
			var onto := _on_hands() * moving * (1.0 - acting)
			lean += fore_dip * onto
			bob -= fore_dip * 0.3 * _leg_len * onto
			for i in legs.size():
				# Legs tuck back after push-off and reach forward to land.
				var a := (-0.6 * sin(air * PI * 0.7) + 0.4 * smoothstep(0.55, 1.0, air)) * moving
				leg_angles.append(a)
				leg_lifts.append(0.25 * sin(air * PI) * moving)
			if moving > 0.3 and _crossed(ph, 0.02 if knees.is_empty() else HOP_DOWN.x, dphase):
				_step(1.1 * moving)
				if dust and moving > 0.5:
					_puff()
		"waddle":
			if moving > 0.3 and (_crossed(_phase, 0.0, dphase) or _crossed(_phase, 0.5, dphase)):
				_step(0.6 * moving)
			var ph := _phase * TAU
			roll = 0.12 * moving * sin(ph)
			bob = 0.04 * _leg_len * moving * absf(sin(ph))
			twist = 0.08 * moving * sin(ph)
			sq = 1.0 + 0.04 * moving * absf(cos(ph))
			lean = 0.12 * moving
		_:
			# Walk / run on alternating legs.
			var step := fposmod(_phase * 2.0, 1.0)         # 0 at each foot's contact
			var walk_bob := -cos(TAU * fposmod(step - 0.08, 1.0))      # low just after contact
			var run_mid: float = cyc.duty                   # mid-stance within a step
			var run_bob := -cos(TAU * (step - run_mid))
			var heavy := lerpf(1.0, heft, _run)
			var amp := lerpf(0.035, 0.05, _run) * _leg_len * 2.0 * heavy
			bob = amp * moving * lerpf(walk_bob, run_bob, _run) * 0.5
			sq = 1.0 - lerpf(0.0, 0.04, _run) * heavy * moving * maxf(0.0, -run_bob) * _run
			roll = 0.06 * moving * sin(_phase * TAU) * (1.0 - 0.5 * _run) * heavy  # over the planted foot
			sway = 0.025 * _leg_len * moving * sin(_phase * TAU)
			twist = lerpf(0.12, 0.14, _run) * moving * sin(_phase * TAU)           # hips with the leg
			lean = lerpf(0.06, 0.15, _run) * moving
			if strides:
				bob = _run_bounce(step - run_mid) * moving + walk_bob * 0.0175 * _leg_len * moving * (1.0 - _run)
				sq = 1.0 + 0.045 * heavy * moving * _run * cos(TAU * (step - run_mid - 0.5))
				# The shoulders turn against the legs; the hip joints go with them (below).
				twist = -lerpf(0.10, 0.24, _run) * moving * cos(TAU * _phase)
				lean = (lerpf(0.05, 0.17, _run) + 0.05 * _run * cos(TAU * (step - run_mid + 0.12))) * moving
			if not fores.is_empty():
				lean *= 0.25          # on four legs it runs level
			var sweep: float = cyc.stride * cyc.duty * 2.0 / maxf(gs, 0.01)        # local metres
			for i in legs.size():
				@warning_ignore("integer_division")
				var off := 0.0 if (i % 2 + i / 2) % 2 == 0 else 0.5   # right/left alternate; diagonals pair up
				var lp := leg_pose(_phase + off, cyc.duty, sweep, _leg_len)
				leg_angles.append(lp.x * moving)
				leg_lifts.append(lp.y * lerpf(0.12, 0.2, _run) * moving)
			if moving > 0.3 and _crossed(step, 0.0, dphase * 2.0):
				_step(lerpf(0.6, 1.0, _run) * moving)
				if dust and _run > 0.5 and moving > 0.5:
					_puff()

	# Jump: legs tuck and trail while rising, reach down to land; arms rise; body stretches.
	if _air > 0.01 and gait != "fly":
		var rise := clampf(_air_up, -1.0, 1.0)
		for i in leg_angles.size():
			@warning_ignore("integer_division")
			var fwd := 1.0 if (i % 2 + i / 2) % 2 == 0 else -1.0
			var tuck := lerpf(-0.9 * fwd * 0.5 - 0.3, 0.45 * fwd - 0.1, 0.5 - 0.5 * rise)
			leg_angles[i] = lerpf(leg_angles[i], tuck, _air)
			leg_lifts[i] = lerpf(leg_lifts[i], 0.35 * maxf(rise, 0.0), _air)
		bob = lerpf(bob, 0.02 * _leg_len * 2.0 * rise, _air)
		lean = lerpf(lean, 0.1 - 0.08 * rise, _air)
		sq = lerpf(sq, 1.0 + 0.05 * rise, _air)
		twist = lerpf(twist, 0.0, _air)
		roll = lerpf(roll, 0.0, _air)

	# Idle life: breathing, a slow weight shift, a glance about.
	var idle := 1.0 - moving
	if gait != "fly":
		sq *= 1.0 + 0.02 * breathe * idle
		sway += 0.015 * idle * sin(_t * 0.9)
		roll += 0.025 * idle * sin(_t * 0.9)
	lean += accel * (0.1 if strides else 0.25) + settle * 0.12

	# The action layer on top. A fall tips the whole model over its heels (its origin); anything
	# that isn't upright on two legs keels over onto its side instead.
	# A tumble rolls the whole body forward over itself (a curled beetle).
	if legs.size() == 2:
		rotation.x = _ch("fall") + _ch("tumble")
	else:
		rotation.z = -_ch("fall")
		rotation.x = _ch("tumble")
	# Vanish shrinks the whole model away (a blink); only touched while it's in use.
	var vanish := clampf(_ch("vanish"), 0.0, 0.98)
	if vanish > 0.0 or _vanishing:
		scale = Vector3.ONE * (1.0 - vanish)
		_vanishing = vanish > 0.0
	rotation.y = _ch("spin")
	lift_all += _ch("air")
	# A tumble turns about the body's middle, not the feet: shift the model to keep it there.
	var tum := _ch("tumble")
	var piv := _hips_rest.y
	lift_all += piv * (1.0 - cos(tum))
	var tum_z := -piv * sin(tum)
	position.z += tum_z - _tumble_z_applied
	_tumble_z_applied = tum_z
	position.y += lift_all - _lift_applied   # additive, so whoever placed the model keeps control
	_lift_applied = lift_all
	# The body is one rigid piece pivoting at the hips (no spine), so a deep backward lean folds it
	# at the waist over bent legs ("breaking its back"); recoil goes into lunge and head instead.
	var a_lean := maxf(_ch("lean"), -MAX_BACK_LEAN)
	var a_sq := _ch("sq")
	var lunge := _ch("lunge")
	if hips:
		var shake := Vector3.ZERO
		if Sim.ms() < _shake_until:
			var ms := Sim.ms()
			shake = Vector3(sin(ms * 0.13), sin(ms * 0.21) * 0.5, cos(ms * 0.17)) * 0.035 * _leg_len * 2.0
		if is_hold(_action):
			shake += Vector3(sin(_t * 61.0), 0, cos(_t * 53.0)) * 0.008 * clampf(_action_t / 0.2, 0.0, 1.0)
		var s := sq + a_sq
		s = clampf(s, 0.6, 1.4)
		if strides:
			var g := clampf(sq, 0.6, 1.4)
			_gait_hips = Transform3D(Basis.from_euler(Vector3(-lean, twist, roll + bank)) * Basis.from_scale(Vector3(1.0 / sqrt(g), g, 1.0 / sqrt(g))),
				_hips_rest + Vector3(sway, bob, 0.0))
		# A big lunge sits down into its stride.
		var sink := LUNGE_SINK * _leg_len * smoothstep(0.4, 1.4, lunge / _leg_len) * (1.0 - smoothstep(0.04, 0.3, _ch("air"))) if strides else 0.0
		hips.position = _hips_rest + Vector3(sway, bob + _ch("rise") - sink, -lunge) + shake
		hips.rotation = Vector3(-(lean + a_lean), twist + _ch("twist") * 0.6, roll + bank + _ch("roll"))
		hips.scale = Vector3(1.0 / sqrt(s), s, 1.0 / sqrt(s))
		if sits:
			hips.position.y -= _too_high(cyc.stride * cyc.duty / maxf(gs, 0.01)) * moving * (1.0 - _air) * (1.0 - smoothstep(0.0, 0.2, _ch("air")))
	if rotor:
		rotor.rotation.y = fposmod(rotor.rotation.y + 14.0 * dt, TAU)
	if head:
		# The head steadies against the body's pitch and leads turns; it lags a little (spring).
		var want_pitch := -(lean + a_lean) * 0.55 + _ch("head") + 0.05 * breathe * idle \
			+ 0.04 * sin(_t * 0.37) * idle
		var want_yaw := clampf(_yaw_rate * 0.12, -0.5, 0.5) + 0.18 * idle * sin(_t * 0.43) * sin(_t * 0.17) \
			- _ch("twist") * 0.4
		head.rotation.x = -_head_pitch.step(want_pitch, 120.0, 14.0, dt)   # + pitch = face up
		head.rotation.y = _head_yaw.step(want_yaw, 80.0, 11.0, dt)
		if strides:     # the eyes stay on the road while the shoulders turn, and it nods as each foot takes the weight
			head.rotation.y -= twist * 0.85
			head.rotation.x += 0.055 * _run * moving * cos(TAU * (_phase * 2.0 - cyc.duty - 0.2))
		if neck:
			neck.rotation = head.rotation * 0.5
			head.rotation *= 0.5
	# Tails: each segment chases a wag plus the body's turn, a beat behind the one before.
	for i in tail.size():
		var sp: Array = _tail_springs[i] if i < _tail_springs.size() else [Spring.new(), Spring.new()]
		var wag := (0.22 + 0.25 * moving) * sin(_t * (2.2 + 5.0 * moving) - i * 0.8)
		var yaw_t := wag - _yaw_rate * 0.05 * (i + 1) - _ch("twist") * 0.3
		var pitch_t := -bob * 1.5 + (a_lean + lean) * 0.4 * (i + 1) * 0.5 - _ch("rise") * 1.5
		if strides:     # it swings with the stride, not on its own clock, and streams out behind
			var going := _run * moving
			yaw_t = lerpf(yaw_t, 0.24 * sin(TAU * _phase - i * 0.9) - _yaw_rate * 0.05 * (i + 1), going)
			pitch_t += going * (0.20 * sin(TAU * _phase * 2.0 - 0.6 - i * 1.0) - 0.05)
		tail[i].rotation.y = sp[0].step(yaw_t, 60.0 - i * 10.0, 6.0, dt) * tail_sway
		tail[i].rotation.x = sp[1].step(pitch_t, 70.0 - i * 10.0, 7.0, dt) * tail_sway - _ch("tail" if i == 0 else "curl")
	if rump:      # it gathers under it between hops, lies on the ground while the front rears, and swings out behind in a turn
		var gather := 0.5 + 0.5 * cos(TAU * (_phase - 0.05))
		rump.rotation.x = (0.6 * gather - 0.12) * moving * (1.0 - acting) - 0.8 * hips.rotation.x * (1.0 - smoothstep(0.0, 0.3, _ch("air")))
		rump.rotation.y = _rump_y.step((0.10 + 0.14 * moving) * sin(_t * (2.2 + 5.0 * moving) + 0.8) - _yaw_rate * 0.06 - _ch("twist") * 0.3, 70.0, 7.0, dt)
	if hem:      # hangs down whichever way the body leans, a beat late, and streams behind a drift
		var back := (_vel_local / 6.0).limit_length(0.45) if _speed > 0.05 else Vector3.ZERO
		hem.rotation.x = _hem_x.step(back.z - 0.75 * hips.rotation.x + 0.05 * sin(_t * 1.7), 45.0, 5.0, dt)
		hem.rotation.z = _hem_z.step(-back.x - 0.75 * hips.rotation.z + 0.04 * sin(_t * 1.3 + 1.0), 45.0, 5.0, dt)
	_act_w = lerpf(_act_w, acting, MoveFeel.smooth(22.0, dt))
	# Legs: the gait, then planted feet under a lunge, then a wider stance in a blow.
	var off_ground := 1.0 if flyer or gait == "fly" else maxf(smoothstep(0.04, 0.32, _ch("air")), _air)
	for i in legs.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		var ang: float = leg_angles[i] if i < leg_angles.size() else 0.0
		var lift: float = leg_lifts[i] if i < leg_lifts.size() else 0.0
		if not is_hold(_action):      # a held pose can be walked in (the bosses that come at you with a move ready)
			ang *= (1.0 - 0.6 * acting)
		# The step follows the direction of travel relative to facing: backwards steps the other
		# way round, sideways swings the legs out and in (planted feet, W7 strafe).
		var lat := 0.0
		if gait == "walk" and _speed > 0.3:
			var dirv := Vector2(_vel_local.x, -_vel_local.z).normalized()   # x = right, y = forward
			lat = ang * dirv.x
			ang *= dirv.y
		var plant := -asin(clampf(lunge / maxf(_leg_len, 0.1), -0.9, 0.9))
		ang += (plant if strides else plant * off_ground) + _ch("stance") * (1.0 if side > 0 else -1.0) * (1.0 if i < 2 else -1.0)
		if flyer:
			ang = 0.35 * moving
			lift = 0.0
		if i < splays.size():
			_splay_leg(i, cyc, moving, off_ground)
			continue
		if i < knees.size():
			if strides:
				_bend(i, cyc, moving, bob, sway)
			else:
				_own_leg(i, cyc, _speed / maxf(cadence * gs, 0.01) * HOP_DOWN.y, moving)
			continue
		_stick_leg(i, ang, lat, lift, off_ground)
	# Arms counter-swing the legs; the weapon arm (and the other one) follow the action.
	for i in arms.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		var rest: Vector3 = _arm_rest[i] if i < _arm_rest.size() else Vector3.ZERO
		var leg_a: float = leg_angles[i % 2] if leg_angles.size() > i % 2 else 0.0
		var swing := -leg_a * lerpf(0.8, 1.2, _run) if gait == "walk" else 0.0
		if gait != "walk" and gait != "fly":
			swing = 0.3 * moving * sin(_phase * TAU + (0.0 if side > 0 else PI))
		var loose: float = arm_swing[i] if i < arm_swing.size() else 1.0
		swing = (swing - 0.15 * _run * moving / maxf(1.0 - acting, 0.01)) * loose * (1.0 - acting)
		swing = lerpf(swing, -0.7 - 0.4 * maxf(_air_up, 0.0), _air * (1.0 - acting))
		# Channel "arm" is negative to raise the arm forward; a pivot's +X rotation does that.
		var x := rest.x + swing - (_ch("arm") if i == 0 else _ch("off"))
		var y := rest.y + (_ch("arm_yaw") if i == 0 else -_ch("off_yaw"))
		var z := rest.z
		if strides:
			var going := _run * moving * (1.0 - _air)
			var held := _weapon_r if i == 0 else _weapon_l
			var full := 1.0 if not is_instance_valid(held) else WEAPON_ARM
			var claws := is_instance_valid(held) and held.has_meta("tip") and _worn_long(held.get_meta("tip"))
			var run_x := rest.x + (0.24 if elbows.is_empty() else 0.26 + 0.28 * _run_elbow(i, 0.0)) - side * full * lerpf(0.62, 0.5, clampf(heft - 1.0, 0.0, 1.0)) * cos(TAU * _phase - 0.35)
			if claws:      # long claws would rake the ground: both arms swept back, the claws trailing
				run_x = rest.x - 0.85 - side * 0.16 * cos(TAU * _phase - 0.35)
			var w := going * (1.0 - _act_w)
			x = lerpf(x, run_x, w)
			z += side * (0.34 if claws else 0.16) * w                                   # clear of the body
			y += side * 0.30 * w * maxf(run_x - rest.x, 0.0)       # and in across the chest as it comes forward
		arms[i].rotation = Vector3(x, y, z)
		if i < fores.size():
			_foreleg(i, cyc, _speed / maxf(cadence * gs, 0.01) * HOP_DOWN.y, moving, off_ground)
		if i < lashes.size():
			lashes[i].rotation.x = _lash(i, x, dt)
		if i < elbows.size():
			_arm_x[i] = x
			elbows[i].pose(_elbow(i, moving, dt) if strides else _claw(i, moving, dt))
	if staff:      # as the arm holds it (`turned` undoes the elbow), "staff" tips its head: down and forward is -; carried upright
		staff.basis = elbows[0].turned.inverse() * Basis(Vector3.RIGHT, _ch("staff") - 0.75 * (arms[0].rotation.x if _action == "" else 0.0) * (1.0 - _act_w))
	# The held weapons tilt in the hand (a gun stays level as the arm comes up).
	# They also roll about their own length, so the cutting edge leads the blow (MoveSets "edge").
	for w in [_weapon_r, _weapon_l]:
		if is_instance_valid(w):
			w.rotation = Vector3(_ch("blade"), 0.0, _ch("edge") * (1.0 if w == _weapon_r else -1.0))
			if strides and w.has_meta("tip") and absf((w.get_meta("tip") as Vector3).z) > absf((w.get_meta("tip") as Vector3).y):
				# Carried on the move: the wrist keeps the point up and out of the ground whatever the arm does.
				var level: float = lean + a_lean - (_arm_x[0 if w == _weapon_r else 1] if not elbows.is_empty() else arms[0 if w == _weapon_r else 1].rotation.x)
				w.rotation.x += (level + CARRY * lerpf(0.3, 1.0, _run) + 0.07 * _run * sin(TAU * _phase * 2.0)) * moving * (1.0 - _act_w)
			# The elbow turned the hand; the wrist turns it back, so the weapon points where the pose says. Fists have no wrist.
			var k := 0 if w == _weapon_r else 1
			if k < elbows.size() and w.has_meta("tip") and absf((w.get_meta("tip") as Vector3).z) > 0.01:
				w.basis = elbows[k].turned.inverse() * w.basis
	_two_hand_grip(delta)
	if MoveSets.KEYS.has(_action) or (strides and moving > 0.05):
		var held := _weapon_r.basis if is_instance_valid(_weapon_r) else Basis.IDENTITY
		_keep_off_floor(_weapon_r)
		_keep_off_floor(_weapon_l)
		# The floor tilted a weapon held in both hands: the off hand goes with it.
		if _grip_w >= 0.01 and elbows.size() >= 2 and is_instance_valid(_hand_l) and is_instance_valid(_weapon_r) \
				and _weapon_r.has_meta("off_grip") and _weapon_r.basis != held:
			_bring_in()
			_reach_grip(elbows[1].bend)
	for i in wings.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		if shutters >= 0.0:   # hinged at the outer edge: they breathe a little, and rattle as it walks
			wings[i].rotation.z = -side * (SHUTTER_SWING * shutters + 0.02 * sin(_t * 1.6) + 0.015 * moving * sin(_t * 9.0 + i))
			continue
		# Fast, strong downstroke; slower recovery upstroke. Faster when moving or attacking.
		var rate := 7.0 + 5.0 * moving + 6.0 * acting
		var ph := fposmod(_t * rate / TAU, 1.0)
		var flap := -cos(ph / 0.4 * PI) if ph < 0.4 else cos((ph - 0.4) / 0.6 * PI)
		var fold := clampf(_ch("fold"), 0.0, 1.0)
		var shut := clampf(_ch("shut"), 0.0, 1.0)      # a bird's wing laid along its back
		var beat := 1.0 - clampf(fold + shut + (absf(_ch("wing")) + absf(_ch("sweep"))) * 0.7, 0.0, 0.95)   # held up, held out or shut, they stop beating
		wings[i].rotation.z = side * lerpf(0.55 * flap * beat + 0.35 * _ch("lean") * (1.0 - shut) + 0.15 + _ch("wing"), WING_SHUT, fold)
		wings[i].rotation.x = 0.15 * moving
		if i < wing_tips.size():
			wing_tips[i].rotation.z = side * lerpf(0.4 * sin(ph * TAU - 1.0) * beat - 0.12 + 0.3 * _ch("wing"), TIP_FLARE, fold)
			wing_tips[i].rotation.y = -side * WING_LAID.y * shut
			wings[i].rotation.y = side * (_ch("sweep") - WING_LAID.x * shut)
	var cast_glow := 2.5 * clampf(-_ch("off") / 2.5, 0.0, 1.0) if _action in ["cast", "special"] else 0.0
	var pulse := 1.0 + 0.35 * sin(_t * 3.0) + cast_glow
	for g in glows:
		g.emission_energy_multiplier = pulse * (1.0 if _glints.is_empty() else 1.0 - veil)
	if skin:
		skin.follow(self, dt)


## Something worn on the fist (no wrist to tilt it) that reaches well past it: the Talons.
static func _worn_long(tip: Vector3) -> bool:
	return absf(tip.z) < 0.35 * absf(tip.y) and absf(tip.y) > 0.45


## How far a run lifts the body (m, 0 in the middle), `at` = steps since the middle of a footfall: down as the leg takes the weight,
## thrown up as it pushes off.
func _run_bounce(at: float) -> float:
	return -cos(TAU * at) * BOUNCE * lerpf(1.0, heft, 0.35) * _leg_len * _run


## One leg with a knee: where its foot goes this frame. The hip joint goes wherever an action throws the body (step 614). A foot stays
## where it stands under a small lunge; under a big one the leading foot steps out with the body and the other trails on its toes.
func _bend(i: int, cyc: Dictionary, moving: float, bob: float, sway: float) -> void:
	var k := knees[i]
	var side := 1.0 if i % 2 == 0 else -1.0
	var ph := _phase + (0.0 if i % 2 == 0 else 0.5)
	var run := _run * moving
	var calm := 1.0 - (0.0 if legs_run_on else 0.6) * _act_w
	var tuck := clampf(_ch("tuck"), 0.0, 1.0)      # a leap: the legs of a jump, whether or not the body is in the air
	# The hips ride with the body, a little lower at a run, and go round with the legs.
	var drop := (CROUCH * _leg_len * run - bob) * (1.0 - _air)
	var turn := 0.05 * _leg_len * run * cos(TAU * ph) * calm
	k.leg.position = k.rest + Vector3(sway * run, -drop, -turn)
	var s := LegIk.stride(ph, cyc.duty, _run)
	var half: float = cyc.stride * cyc.duty / maxf(global_transform.basis.get_scale().y if is_inside_tree() else 1.0, 0.01)
	var dir := Vector2(0, 1)
	if _speed > 0.3:
		dir = Vector2(_vel_local.x, -_vel_local.z).normalized()
	var fwd := s.x * half * calm
	var at := Vector2(lerpf(k.ball.x, 0.0, _run) + fwd * dir.y, k.ball.y + s.y * _leg_len * calm)
	var tip := s.z * calm * (1.0 if dir.y > -0.3 else 0.3)
	# In the air: one knee up, the other leg trailing; both reach down to land.
	var up := lerpf(0.5 + 0.5 * clampf(_air_up, -1.0, 1.0), 0.85, tuck)
	var lead := i % 2 == 0
	var jump := Vector2((0.26 if lead else -0.34), (0.40 if lead else 0.16)).lerp(Vector2(0.16 if lead else -0.10, 0.07), 1.0 - up) * _leg_len
	var in_air := maxf(_air * (1.0 - _act_w * 0.6), tuck)
	at = k.ball.lerp(at, moving).lerp(Vector2(jump.x, k.ball.y + jump.y), in_air)
	tip = lerpf(tip * moving, 0.5 if lead else lerpf(0.4, 1.1, up), in_air)
	at += Vector2(-turn, drop)
	var ride := (hips.transform * (k.rest - _hips_rest)) - _gait_hips * (k.rest - _hips_rest)      # what the action alone does to the hip
	k.leg.position += ride
	var ground := (1.0 - in_air) * (1.0 - smoothstep(0.04, 0.3, _ch("air")))
	var stance := _ch("stance")
	var gone := -ride.z / _leg_len                                         # how far the body is thrown, in leg lengths
	var thrown := smoothstep(0.0, 0.1, maxf(absf(gone), absf(stance)))     # 0 = only getting about: the gait's own feet, untouched
	var leads := stance * side * (1.0 if gone >= 0.0 else -1.0) > 0.0
	at.x += sin(stance) * side * _leg_len * (1.0 - in_air)
	at.x += ride.z * ground * ((1.0 - smoothstep(0.3, 0.9, absf(gone))) if leads else 1.0)
	at.y -= ride.y * ground
	if not leads:
		tip = maxf(tip, 0.9 * smoothstep(0.25, 1.0, (k.ball.x - at.x) / _leg_len) * ground * thrown)
	at.x += k.short_of(at, tip) * ground * thrown      # past the leg's reach the foot is dragged along the ground, not lifted off it
	k.pose(at, tip)
	k.leg.rotation.z = atan2(fwd * dir.x * moving * (1.0 - in_air), _leg_len)


## A leg without a knee (step 615). Its top rides on the body wherever a blow throws it, and the leg slants down to a foot that stays
## where the gait put it: a shear, so the sole stays flat and it works for a leg of any shape. Off the ground it just hangs.
func _stick_leg(i: int, ang: float, lat: float, lift: float, off_ground: float) -> void:
	var leg := legs[i]
	var turned := Basis.from_euler(Vector3(ang, 0.0, lat)) * Basis.from_scale(Vector3(1, 1.0 - 0.35 * clampf(lift, 0.0, 1.0), 1))
	if leg.get_parent() != self or hips == null:
		leg.basis = turned
		return
	var rest := _leg_rest[i]
	var at := hips.transform * (rest - _hips_rest)
	var high := maxf(rest.y, 0.15)
	at.y = maxf(at.y, lerpf(FOLDED * high, at.y, off_ground))      # a body fallen to the floor lies on its folded legs, it doesn't push them through
	var off := (at - rest) * (1.0 - off_ground)
	var flat := Vector2(off.x, off.z).limit_length(SLANT * high)
	leg.transform = Transform3D(Basis(Vector3.RIGHT, Vector3(flat.x / high, 1.0 + off.y / high, flat.y / high), Vector3.BACK) * turned, at)


## How far the body must come down for each leg to reach `half` a step ahead and behind (step 619).
func _too_high(half: float) -> float:
	var over := 0.0
	for k in knees:
		over = maxf(over, (hips.transform * (k.rest - _hips_rest)).y - k.height(half) - (k.rest.y + k.ball.y))
	for k in splays:
		var hip := hips.transform * (k.rest - _hips_rest)
		over = maxf(over, hip.y - k.height(Vector2(k.at.x - hip.x, absf(k.at.z - hip.z) + half).length()) - k.at.y)
	for k in fores:
		var hip := hips.transform * k.rest
		var at := _hips_rest + k.at
		over = maxf(over, hip.y - k.height(Vector2(at.x - hip.x, absf(at.z - hip.z) + half).length()) - at.y)
	return minf(over, 0.4 * _leg_len)


## A splayed leg (step 616): its hip rides on the body and its foot stands still on the ground until it steps, whichever way the body
## goes. Off the ground it reaches for it; `tuck` (1 = a roll) pulls it in under the shell.
func _splay_leg(i: int, cyc: Dictionary, moving: float, off_ground: float) -> void:
	var k := splays[i]
	var hip := hips.transform * (k.rest - _hips_rest)
	@warning_ignore("integer_division")
	var s := LegIk.stride(_phase + (0.0 if (i % 2 + i / 2) % 2 == 0 else 0.5), cyc.duty, _run)
	var half: float = cyc.stride * cyc.duty / maxf(global_transform.basis.get_scale().y if is_inside_tree() else 1.0, 0.01)
	var way := Vector3(_vel_local.x, 0.0, _vel_local.z).normalized() if _speed > 0.3 else Vector3.FORWARD
	var foot := k.at + (way * (s.x * half) + Vector3(0.0, s.y * _leg_len, 0.0)) * moving + k.out * (sin(_ch("stance")) * 0.5 * _leg_len)
	foot = k.reached(hip, foot)
	var hang := (k.at - k.rest) * Vector3(0.85, 1.05, 0.85)
	if not fores.is_empty():      # a leap: trailing behind on the way up, reaching under it on the way down
		hang = (k.at - k.rest) * 0.85 + Vector3(0, 0, lerpf(0.45, -0.25, smoothstep(-0.25, 0.3, _ch("lean"))) * k.far)
	foot = foot.lerp(hip + hang, off_ground)
	var in_shell := clampf(_ch("tuck"), 0.0, 1.0)
	if in_shell > 0.0:
		foot = foot.lerp(hip + hips.basis * (k.out * (k.far * 0.12) + Vector3(0.0, -0.22 * k.far, 0.0)), in_shell)
	k.pose(hip, foot)


## A foreleg (step 620). It walks like a leg: the paw stands still while the body goes over it, a half step from the hind one behind it.
## When a blow lifts it ("arm", "off") it is the arm the moves were made for, but it doesn't go through the floor.
func _foreleg(i: int, cyc: Dictionary, hopped: float, moving: float, off_ground: float) -> void:
	var k := fores[i]
	var posed := Quaternion(arms[i].basis.orthonormalized())
	var used := maxf(absf(_ch("arm" if i == 0 else "off")), absf(_ch("arm_yaw" if i == 0 else "off_yaw")))
	var w := (1.0 - smoothstep(0.05, 0.4, used)) * (1.0 - off_ground)
	var s: Vector3
	var half: float
	var way := Vector3(_vel_local.x, 0.0, _vel_local.z).normalized() if _speed > 0.3 else Vector3.FORWARD
	var home := _hips_rest + k.at
	var low := 0.0
	if gait == "hop":        # both together: down as it lands, still while the body comes over them, then tucked up for the next hop
		s = LegIk.stride(_phase - HOP_DOWN.x, fore_down, 1.0) * Vector3(1.0, HOP_FOLD, HOP_FOLD)
		half = hopped / HOP_DOWN.y * fore_down * 0.5
		low = fore_low
		home.y -= low * moving
		if low > 0.0:
			w *= moving      # paws that hang when it stands move with the body
	else:
		s = LegIk.stride(_phase + (0.5 if i % 2 == 0 else 0.0), cyc.duty, _run)
		half = cyc.stride * cyc.duty / maxf(global_transform.basis.get_scale().y if is_inside_tree() else 1.0, 0.01)
	var hip := hips.transform * k.rest
	var foot := hips.transform * (k.rest + arms[i].basis * (k.at - k.rest))
	var deep := _hips_rest.y + k.at.y - low - _lift_applied - foot.y
	foot.y += maxf(deep, 0.0)
	foot = foot.lerp(home + (way * (s.x * half) + Vector3(0.0, s.y * _leg_len, 0.0)) * moving, w)
	if w > 0.0 or deep > 0.0:
		foot = k.reached(hip, foot)
	k.pose(k.rest, hips.transform.affine_inverse() * foot, posed.slerp(Quaternion.IDENTITY, w))
	if k.paw:
		w = maxf(w, smoothstep(0.0, 0.1 * _leg_len, deep))
		k.paw.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion((hips.basis.orthonormalized() * k.leg.basis.orthonormalized() * k.shin.basis.orthonormalized()).inverse()), w))
		if gait == "hop":        # the toes hang while it is in the air
			k.paw.basis = k.paw.basis * Basis(Vector3.RIGHT, -s.z * smoothstep(0.0, 0.15, s.y) * w * moving)


## How much of its weight a hopper has on its front feet: 1 from just before it lands until they leave the ground.
func _on_hands() -> float:
	var p := fposmod(_phase - HOP_DOWN.x + 0.5, 1.0) - 0.5
	return smoothstep(-0.12, 0.0, p) * (1.0 - smoothstep(fore_down, fore_down + 0.12, p))


## An enemy's leg with a knee (step 610 the hopper, 611 the walker). Its hip rides on the body, wherever a blow throws it, and its
## foot stays where it stands: the leg opens and the heel comes up instead of the leg coming off.
## `hopped`: how far a hop carries the body while the feet are down (local m).
func _own_leg(i: int, cyc: Dictionary, hopped: float, moving: float) -> void:
	var k := knees[i]
	k.leg.position = hips.transform * (k.rest - _hips_rest)
	var folded := k.folded()         # a body fallen to the ground lies on its folded legs, it doesn't push them through
	k.leg.position.y = maxf(k.leg.position.y, folded * (1.0 - _air) - _lift_applied)
	var off := k.leg.position - k.rest
	var side := 1.0 if i % 2 == 0 else -1.0
	var way := Vector2(_vel_local.x, -_vel_local.z).normalized() if _speed > 0.3 else Vector2(0, 1)
	var hops := gait == "hop"
	var s: Vector3           # LegIk.stride
	var half: float          # half the ground a planted foot covers under the body
	var mid: float           # the middle of it, ahead of the hip
	if hops:                 # down and still while the body passes over, off the toes, trailing, folded under, reaching to land
		s = LegIk.stride(_phase - HOP_DOWN.x, HOP_DOWN.y, 1.0) * Vector3(1.0, HOP_FOLD, HOP_FOLD)
		half = hopped * 0.5
		mid = (HOP_REACH + 0.6 * minf(way.y, 0.0)) * _leg_len
	else:
		s = LegIk.stride(_phase + (0.0 if i % 2 == 0 else 0.5), cyc.duty, _run)
		half = cyc.stride * cyc.duty / maxf(global_transform.basis.get_scale().y if is_inside_tree() else 1.0, 0.01)
		mid = lerpf(k.ball.x, 0.0, _run)
		s.z *= 1.0 if way.y > -0.3 else 0.3
	var at := k.ball.lerp(Vector2(mid + s.x * half * way.y, k.ball.y + s.y * _leg_len), moving)
	var tip := s.z * moving
	at.x += sin(_ch("stance")) * side * _leg_len
	# Off the ground: a hopper's leap ("air") or a knock stretches it out behind on the way up and it reaches for the ground on the
	# way down; a walker goes up with one knee high and the other leg trailing.
	var reach := smoothstep(-0.25, 0.3, lerpf(_ch("lean"), -0.35 * _air_up, _air))
	var fly := maxf(smoothstep(0.04, lerpf(0.32, land_from, reach), _ch("air")), _air)
	if hops:
		if _vel_local.z > 0.3:
			reach = 1.0            # a hop back lands on feet held out in front
		at = at.lerp(SPRUNG.lerp(REACHING, reach) * _leg_len, fly)
		tip = lerpf(tip, lerpf(1.25, -0.15, reach), fly)
	else:
		var up := (Vector2(0.26, 0.40) if side > 0.0 else Vector2(-0.34, 0.16)).lerp(Vector2(0.16 if side > 0.0 else -0.10, 0.07), reach)
		at = at.lerp(Vector2(up.x, up.y) * _leg_len + Vector2(0.0, k.ball.y), fly)
		tip = lerpf(tip, 0.5 if side > 0.0 else lerpf(1.1, 0.4, reach), fly)
	at -= Vector2(-off.z, off.y) * (1.0 - fly)
	# A foot left behind by a lunge goes up on its toes.
	tip = maxf(tip, 0.75 * smoothstep(0.35, 1.7, (k.ball.x - at.x) / _leg_len) * (1.0 - fly) * (1.0 - moving))
	# The hock never folds up past the hip, where the leg would turn inside out: the foot hangs lower, or tips less by the ground.
	var over := k.ankle_at(at, tip).y + HOCK_LOW * _leg_len
	if over > 0.0 and maxf(moving, fly) > 0.0:
		var ground := -k.leg.position.y - _lift_applied + (0.6 * s.y * _leg_len * moving if hops else 0.0)   # clear of it in a flat, fast hop
		var down := clampf(at.y - ground, 0.0, over)
		at.y -= down * maxf(moving, fly)
		tip = lerpf(tip, minf(tip, k.tip_under(at, -HOCK_LOW * _leg_len)), maxf(moving, fly))
	# Leaning to the side the leg tilts, and its foot, which stands `out` from the hip, stays in its lane and on the ground.
	var out := k.shin.position.x + k.foot.position.x
	var lane := Vector2(out - off.x + s.x * half * way.x * moving, at.y)
	var low := folded * folded * 0.9 + out * out
	if lane.length_squared() < low:      # no room under the hip: the foot goes out to the side
		lane.x = sqrt(maxf(low - lane.y * lane.y, 0.0)) * (signf(lane.x) if lane.x != 0.0 else side)
	at.y = -sqrt(maxf(lane.length_squared() - out * out, 0.0001))
	at.x += k.short_of(at, tip) * (1.0 - fly)      # past the leg's reach the foot is dragged along the ground, not lifted off it
	k.pose(at, tip)
	k.leg.rotation.z = Vector2(out, at.y).angle_to(lane)


## The outer half of a whip (step 617): it comes a beat behind the arm and cracks straight on the contact frame.
func _lash(i: int, x: float, dt: float) -> float:
	_lash_at[i] = lerpf(_lash_at[i], x, MoveFeel.smooth(9.0, dt))
	var late := clampf(_lash_at[i] - x, -0.9, 0.9)
	var hit_at := contact_time(_action, 1.0) if _action != "" and not is_hold(_action) else 0.0
	if hit_at > 0.0:
		late *= smoothstep(0.0, 0.12, absf(clampf(_action_t / maxf(_action_len, 0.001), 0.0, 1.0) - hit_at))
	return late + 0.12 * sin(_t * 1.9 + i * 2.0) * (1.0 - _act_w)


## A clawed arm's elbow (step 611): drawn in while the arm is held up for a blow, whipped out so that the arm is exactly the modelled
## one on the contact frame, and loose when it is only getting about.
func _claw(i: int, moving: float, dt: float) -> float:
	var to := CLAW.x + (CLAW.y - CLAW.x) * _run * moving - 0.18 * _run * moving * (1.0 if i == 0 else -1.0) * cos(TAU * _phase - 0.35)
	if _action != "":
		var keys := keys_of(_action)
		var hit_at := contact_time(_action, 1.0)
		if is_hold(_action):
			to = CLAW.z if not keys.is_empty() and float(keys[0][1].get("arm" if i == 0 else "off", 0.0)) < -0.9 else CLAW.x
		elif hit_at > 0.0:
			var p := clampf(_action_t / maxf(_action_len, 0.001), 0.0, 1.0)
			if p < hit_at:
				var u := p / hit_at
				return float(_bend_from[i]) * (1.0 - u * u)
			return CLAW.x * smoothstep(lerpf(hit_at, 1.0, 0.45), 1.0, p)
	return lerpf(elbows[i].bend, to, MoveFeel.smooth(18.0, dt))


func is_dead() -> bool:
	return _dead


## 0 standing, 1 at a full run.
func pace() -> float:
	return _run * smoothstep(0.15, 1.2, _speed)


## True when x (going up by dx this frame, wrapping at 1) just passed `at`.
static func _crossed(x: float, at: float, dx: float) -> bool:
	return dx > 0.0 and fposmod(at - (x - dx), 1.0) < dx


## A foot touched down (footstep sounds listen for this). Not in the air: a foot can't touch down
## mid-jump, on a Starhook pull or while knocked flying (past the short STEP_COYOTE margin).
func _step(weight: float) -> void:
	if _feet_quiet:
		return
	stepped.emit(global_position if is_inside_tree() else position, weight)


static var _dust_mat: StandardMaterial3D

## A little puff of dust where a foot lands.
func _puff() -> void:
	if not is_inside_tree():
		return
	var root := get_tree().current_scene if get_tree().current_scene else get_tree().root
	if _dust_mat == null:
		_dust_mat = StandardMaterial3D.new()
		_dust_mat.albedo_color = Color(0.78, 0.72, 0.6, 0.55)
		_dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var m := MeshInstance3D.new()
	m.mesh = ModelLibrary.unit_mesh("ball")
	m.material_override = _dust_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)
	m.global_position = global_position + Vector3(0, 0.08, 0)
	m.scale = Vector3.ONE * 0.12
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3(0.45, 0.2, 0.45), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "position:y", m.position.y + 0.15, 0.35)
	tw.chain().tween_callback(m.queue_free)
