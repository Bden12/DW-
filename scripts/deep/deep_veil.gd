class_name DeepVeil
extends RefCounted
## Eyes in the dark (step 451, GDD 20): which enemies the Hush hides, and how far. One out past the light sinks into the smoke until only its
## eyes are left, with no nameplate and no dot on the map. Light brings it out at once; so does winding up a blow, or being hurt. Red
## danger marks are drawn over the Hush, so nothing it does to you is ever hidden. Bosses and mini-bosses are never hidden this way,
## but for one that means to be (`hides_in_dark`: the Wickgulper).

const SLACK := 0.4            # as DeepDungeon.SLACK: metres past the edge that still count as lit
const WIDE := 1.35            # how much wider than its body the smoke closes

var _k := {}                  # instance id -> 0..1


## Whether the dark hides `e`, `lit` metres inside the light (- is outside).
static func hides(e: Enemy, lit: float) -> bool:
	return lit <= -SLACK and (e.boss_rank == "" or e.hides_in_dark) and not e.is_dead() and not e.shows_itself(Tuning.DEEP_VEIL.hurt)


## One frame. Returns what DeepLight draws: [x, z, radius, strength] for each enemy hidden at all.
func tick(delta: float, enemies: Array, light: DeepLight, over := false) -> Array[Vector4]:
	var out: Array[Vector4] = []
	var was := _k
	_k = {}
	for n in enemies:
		var e := n as Enemy
		if e == null or e.is_queued_for_deletion():
			continue
		var id := e.get_instance_id()
		var on := not over and hides(e, light.light_at(e.global_position))
		# A sleeper you have never seen starts hidden: it does not fade out as you look.
		var k: float = move_toward(was.get(id, 1.0 if on else 0.0), 1.0 if on else 0.0, delta / float(Tuning.DEEP_VEIL["in"] if on else Tuning.DEEP_VEIL.out))
		_k[id] = k
		e.set_veil(k)
		if k > 0.0:
			out.append(Vector4(e.global_position.x, e.global_position.z, maxf(e.hit_radius(), 0.6) * WIDE + 0.5, k))
	return out
