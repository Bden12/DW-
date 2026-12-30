class_name Sim
extends RefCounted
## Where the game's dice and its running clock come from (step 598), so a bot run can be played again exactly.
## In normal play nothing changes: Godot seeds its global dice by itself at the start, and ms() is the wall clock.
## A tool calls Sim.repeat(seed) before it loads the game, then Sim.advance(delta) every frame (with --fixed-fps).
## New gameplay code: `var rng := Sim.dice()` instead of RandomNumberGenerator.new(), `Sim.reseed(rng)` instead of
## rng.randomize(), Sim.ms() instead of Time.get_ticks_msec(). Looks and sounds may roll the global
## dice, but tell their time with Sim.ms() too when it decides whether they roll.

static var _ms := -1.0   # the run's own clock, in ms; below 0: the wall clock
## A seeded run's own source (step 603): sparks and dust roll the global dice, and one spark more must not move a fight.
static var _source: RandomNumberGenerator = null


## Fresh dice.
static func dice() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	reseed(r)
	return r


static func reseed(r: RandomNumberGenerator) -> void:
	r.seed = (roll() << 32) | roll()


## randi() for the fights: a seed, a phase, a pick with no dice of its own at hand.
static func roll() -> int:
	return randi() if _source == null else _source.randi()


## randf() for the fights.
static func share() -> float:
	return randf() if _source == null else _source.randf()


## randf_range() for the fights.
static func between(from: float, to: float) -> float:
	return randf_range(from, to) if _source == null else _source.randf_range(from, to)


## Milliseconds on the clock the fights run by.
static func ms() -> int:
	return Time.get_ticks_msec() if _ms < 0.0 else int(_ms)


## From here every roll and every moment follows from `seed_value`.
static func repeat(seed_value: int) -> void:
	seed(seed_value)
	_source = RandomNumberGenerator.new()
	_source.seed = seed_value
	_ms = 0.0


static func advance(delta: float) -> void:
	if _ms >= 0.0:
		_ms += delta * 1000.0


## Back to the wall clock and to dice nobody knows.
static func release() -> void:
	_ms = -1.0
	_source = null
	randomize()
