class_name DeepHush
extends RefCounted
## The dark that hurts (step 404, GDD 20), as rules only: a grace once you leave the light, then stacks that build and
## drain a share of max HP a second, more for each. Any light takes them off fast. DeepDungeon ticks it and pays the
## damage; the screen and the heartbeat read `grip`.

var out := 0.0        # seconds since you left the light, up to the grace
var stacks := 0.0
var rate := 1.0       # how fast they build on you (Marrow's Hush ward slows it)
var strength := 1.0   # what it drains and how hard it closes in (DEEP_HUSH_HELD once the lampstead is held)


## Moves `delta` seconds on. Returns the share of max HP lost in them (before Dark resistance).
func tick(delta: float, lit: bool) -> float:
	var c := Tuning.DEEP_HUSH
	if lit:
		out = maxf(out - delta * 2.0, 0.0)
		stacks = maxf(stacks - delta * float(c.fade), 0.0)
		return 0.0
	if out < float(c.grace):
		out += delta
		return 0.0
	stacks = minf(stacks + delta * float(c.rate) * rate, float(c.max))
	return count() * float(c.share) * strength * delta


## Whole stacks, as the HUD shows them: the first is on you as soon as the grace is over.
func count() -> int:
	return ceili(stacks - 0.0001)


## How far the dark has closed on you, 0 to 1: half of it is the grace running out.
func grip() -> float:
	var c := Tuning.DEEP_HUSH
	return (0.5 * minf(out / float(c.grace), 1.0) + 0.5 * stacks / float(c.max)) * strength


func clear() -> void:
	out = 0.0
	stacks = 0.0
