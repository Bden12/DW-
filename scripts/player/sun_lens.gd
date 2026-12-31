class_name SunLens
extends RefCounted
## The Sunlens' beam (step 303, plan row R4-03; GDD 03 "Tools"). One per player. A flat ray at LENS_HEIGHT from the
## player: it stops at walls (Projectile.first_wall), bounces off SunMirrors (up to Tuning.LENS_BOUNCES times, the
## 18 m counted along the whole path) and rests on whatever sits on it: sun targets (dials, thornglass, hidden
## anchors, node group TARGETS with `sun_hit(delta)` and `sun_radius`) and enemies (Blind, no damage, D8).
## Step 646: a target with `min_bounces` (the mirror puzzles' dials, the Sovereign's shield) counts only light that came off
## that many mirrors; light with fewer glances off it (`sun_glance`: a spark, and one line that says why).

const TARGETS := &"sun_targets"
const MIRRORS := &"sun_mirrors"
const GLANCE_SPARK_MS := 350    # between sparks while glancing light rests on something
const GLANCE_SAY_MS := 2500     # between the line and its sound

## The enemies already blinded and how long until the lens may blind each again (id -> seconds left).
var cooldowns: Dictionary = {}


## Reflects flat direction `d` off a mirror facing `n` (unit); null-safe maths for the tests.
static func reflect(d: Vector3, n: Vector3) -> Vector3:
	return (d - n * 2.0 * d.dot(n)).normalized()


## Where a flat ray from `o` along `d` first meets a mirror's face, as the distance along the ray, or -1. The mirror
## is a flat segment `half` m each side of `at`, facing `n`; only its front (d . n < 0) reflects.
static func hit_mirror(o: Vector3, d: Vector3, at: Vector3, n: Vector3, half: float) -> float:
	var denom := d.dot(n)
	if denom >= -0.0001:
		return -1.0
	var t := (at - o).dot(n) / denom
	if t < 0.02:
		return -1.0
	var p := o + d * t
	var side := Vector3(-n.z, 0.0, n.x)
	if absf((p - at).dot(side)) > half:
		return -1.0
	return t


## Distance along a flat ray to where it enters a circle of `radius` round `c` (or -1 if it misses).
static func hit_circle(o: Vector3, d: Vector3, c: Vector3, radius: float) -> float:
	var to := Vector3(c.x - o.x, 0.0, c.z - o.z)
	var along := to.dot(d)
	if along < 0.0:
		return -1.0
	var perp2 := to.length_squared() - along * along
	if perp2 > radius * radius:
		return -1.0
	return maxf(along - sqrt(radius * radius - perp2), 0.0)


## Traces the beam from `origin` (any height; the beam runs at that height) along flat `dir`. `mirrors` is an
## Array of SunMirror, `targets` an Array of nodes with `sun_radius`, `enemies` an Array of Combatant. `world`
## null skips walls. Returns {points: PackedVector3Array (the polyline), hits: Array (targets and enemies on
## it), glances: Array of {target, at, bounces} (too few bounces for it), end: Vector3, length: float, bounces: int}.
static func trace(world: World3D, origin: Vector3, dir: Vector3, mirrors: Array, targets: Array, enemies: Array,
		range_m: float = Tuning.LENS_RANGE) -> Dictionary:
	var pts := PackedVector3Array([origin])
	var hits: Array = []
	var glances: Array = []
	var o := origin
	var d := Vector3(dir.x, 0.0, dir.z).normalized()
	var left := range_m
	var bounces := 0
	while left > 0.01:
		var seg := left
		var wall := Projectile.first_wall(world, o, o + d * left)
		if wall != Vector3.INF:
			seg = minf(Vector2(wall.x - o.x, wall.z - o.z).length(), left)
		var mirror: Node3D = null
		var m_n := Vector3.ZERO
		for m in mirrors:
			if not is_instance_valid(m):
				continue
			var n: Vector3 = m.normal()
			var t := hit_mirror(o, d, Vector3(m.global_position.x, o.y, m.global_position.z), n, m.half_width)
			if t >= 0.0 and t < seg:
				seg = t
				mirror = m
				m_n = n
		for tg in targets:
			if is_instance_valid(tg) and not (tg in hits):
				var tt := hit_circle(o, d, tg.global_position, tg.sun_radius)
				if tt >= 0.0 and tt <= seg + 0.05:
					var need = tg.get("min_bounces")
					if need != null and bounces < int(need):   # steps 342, 646: reflected light only
						glances.append({"target": tg, "at": o + d * tt, "bounces": bounces})
					else:
						hits.append(tg)
		for e in enemies:
			var c := e as Combatant
			if c == null or not is_instance_valid(c) or c.is_dead() or c.hit_radius() < 0.0 or c in hits:
				continue
			var te := hit_circle(o, d, c.global_position, c.hit_radius())
			if te >= 0.0 and te <= seg:
				hits.append(c)
		o = o + d * seg
		left -= seg
		pts.append(o)
		if mirror == null or bounces >= Tuning.LENS_BOUNCES:
			break
		bounces += 1
		if not (mirror in hits):
			hits.append(mirror)
		d = reflect(d, m_n)
		o += d * 0.03
	return {"points": pts, "hits": hits, "glances": glances, "end": o, "length": range_m - left, "bounces": bounces}


## Applies one physics step of the beam to what it rests on. Enemies get Blind (no damage) unless on cooldown.
func apply(res: Dictionary, delta: float) -> void:
	for h in res.hits:
		if h is Combatant:
			var id: int = h.get_instance_id()
			if not cooldowns.has(id):
				h.apply_status(Enums.Status.BLIND, 0.0, false, Tuning.LENS_BLIND)
				cooldowns[id] = Tuning.LENS_BLIND_CD
		elif h.has_method("sun_hit"):
			h.sun_hit(delta)
	for g in res.get("glances", []):
		var tg = g.target
		if is_instance_valid(tg) and not (tg in res.hits) and tg.has_method("sun_glance"):
			tg.sun_glance(g.at, g.bounces)


## The words a glancing beam gets: it says what the light still lacks.
static func glance_line(bounces: int) -> String:
	return "Only reflected light opens this" if bounces == 0 else "Only light off both mirrors opens this"


## Light glancing off `target` at `at`: sparks while it rests there, the line and its ting now and then. `seen` is the
## target's own dictionary of when it last did each.
static func glance_fx(target: Node3D, at: Vector3, bounces: int, seen: Dictionary) -> void:
	if not target.is_inside_tree():
		return
	var now := Sim.ms()
	var host := target.get_parent() as Node3D
	if host == null:
		return
	if now - int(seen.get("spark", -GLANCE_SPARK_MS)) >= GLANCE_SPARK_MS:
		seen.spark = now
		ImpactFx.burst(host, at, Vector3.UP, Color(1.0, 0.95, 0.75), 8)
	if now - int(seen.get("say", -GLANCE_SAY_MS)) >= GLANCE_SAY_MS:
		seen.say = now
		seen.said = int(seen.get("said", 0)) + 1
		var l := Interactable.label(host, glance_line(bounces), Color(1.0, 0.95, 0.8), 0.0, 40)
		l.top_level = true   # the shield hangs from a scaled boss
		l.global_position = at + Vector3(0, 1.4, 0)
		var tw := l.create_tween()   # the tween dies with the label
		tw.tween_interval(2.0)
		tw.tween_callback(l.queue_free)
		Sfx.play("bulwark_clank", at, -9.0, 2.1)


## How far along the thing the beam rests on is (0..1), or -1 when nothing on it fills: a dial turning, glass burning, a veil
## or a shield thinning, a hidden star showing (each has `sun_progress()`). The fullest one, so the ring never flickers.
static func progress_of(hits: Array) -> float:
	var best := -1.0
	for h in hits:
		if is_instance_valid(h) and h.has_method("sun_progress"):
			best = maxf(best, h.sun_progress())
	return best


## Runs the per-enemy cooldowns down (every physics step, beam or not).
func tick(delta: float) -> void:
	for id in cooldowns.keys():
		cooldowns[id] -= delta
		if cooldowns[id] <= 0.0:
			cooldowns.erase(id)
