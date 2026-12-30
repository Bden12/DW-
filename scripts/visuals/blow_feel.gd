class_name BlowFeel
extends RefCounted
## What a melee hit does to the two bodies (step 618, docs/PLAN-weapon-impact.md A2). The swing bites: at contact the player's pose
## slows or sticks and then catches up inside the follow-through, so a hit never looks like a miss and never takes longer. The body
## that is hit is knocked back and springs home, on top of whatever it is doing. Drawing only: nothing here touches a timer, a
## cooldown, a tell or where anybody stands. All times are game seconds, after the hit pause.

## family: [hold (s), speed of the pose meanwhile (1 = as a miss), kickback of the arms (rad)].
## A blade drags through, a hammer stops dead and bounces, a spear sticks and is pulled out. The pilot's three; A3 adds the rest.
const BITE := {
	"Longblade": [0.07, 0.25, 0.0],
	"Warhammer": [0.10, 0.0, 0.38],
	"Spear": [0.12, 0.0, 0.1],
}
const BIG := 1.3                 # a finisher or a charged blow holds, kicks and knocks this much more
const DONE := 0.85               # of what is left of the swing: by then the pose is back where a miss would have it
const KICK_PEAK := 0.05          # s after contact
const ARMS := ["arm", "arm_yaw", "off", "off_yaw"]

const RECOIL: Array[float] = [0.10, 0.18, 0.28]      # m, by WeaponDef.weight()
const RECOIL_BOSS := 0.03
const RECOIL_BUSY := 0.5         # share while it is winding up or striking: the tell stays where it is
const RECOIL_BLOCKED := 0.5
const RECOIL_START := 0.4        # it is this far back already on the held contact frame
const RECOIL_OUT := 0.05         # s
const RECOIL_HOME := 0.24        # s


static func bites(family: String) -> bool:
	return BITE.has(family)


## How far a body is knocked back (m).
static func recoil(weight: int, big: bool, boss: bool, busy: bool, blocked: bool) -> float:
	if boss:
		return RECOIL_BOSS
	return RECOIL[weight] * (BIG if big else 1.0) * (RECOIL_BUSY if busy else 1.0) * (RECOIL_BLOCKED if blocked else 1.0)


## The recoil `t` seconds in, 0..1: out fast, home on a soft landing.
static func recoil_at(t: float) -> float:
	if t < RECOIL_OUT:
		return lerpf(RECOIL_START, 1.0, 1.0 - pow(1.0 - t / RECOIL_OUT, 2.0))
	return 1.0 - smoothstep(RECOIL_OUT, RECOIL_OUT + RECOIL_HOME, t)


## Which moment of the swing to draw at `t`, for a hit at `at`: `slow` of normal speed for `hold`, then a smooth catch-up that meets
## the real clock at `done`. It never runs backwards.
static func moment(t: float, at: float, hold: float, slow: float, done: float) -> float:
	if t <= at or t >= done:
		return t
	hold = minf(hold, (done - at) * 0.6)
	if t <= at + hold:
		return at + (t - at) * slow
	var from := at + hold * slow
	var span := done - at - hold
	return hermite(from, done, slow * span, span, (t - at - hold) / span)


static func hermite(a: float, b: float, slope_a: float, slope_b: float, u: float) -> float:
	var u2 := u * u
	var u3 := u2 * u
	return a * (2.0 * u3 - 3.0 * u2 + 1.0) + slope_a * (u3 - 2.0 * u2 + u) + b * (3.0 * u2 - 2.0 * u3) + slope_b * (u3 - u2)


## Which way the arms bounce: back the way the swing came, `most` rad on the arm that turns furthest.
static func kick_from(before: Dictionary, contact: Dictionary, most: float) -> Dictionary:
	var out := {}
	var far := 0.0
	for ch: String in ARMS:
		out[ch] = float(before.get(ch, 0.0)) - float(contact.get(ch, 0.0))
		far = maxf(far, absf(out[ch]))
	if far < 0.01 or most <= 0.0:
		return {}
	for ch: String in ARMS:
		out[ch] *= most / far
	return out


## The kickback `t` seconds after contact, 0..1..0; gone by `left` seconds.
static func kick_at(t: float, left: float) -> float:
	var x := t / KICK_PEAK
	return x * exp(1.0 - x) * (1.0 - smoothstep(0.6, 1.0, t / maxf(left, 0.001)))
