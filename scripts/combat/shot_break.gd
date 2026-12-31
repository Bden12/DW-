class_name ShotBreak
extends RefCounted
## Step 196 (playtest): secret walls and rot bulbs answer every kind of attack, not only melee.
## A player round that meets one strikes it (walls stop every round; a bulb stops all but a piercing
## one), and an area blow (a Blast round's burst, a burst or cone spell, a relic's ring or pull)
## strikes each one in its reach. One strike per node per COOLDOWN, so a Scattergun volley, or a
## blast that bursts against the wall it just hit, counts once, like one melee swing.

const GROUP := &"shot_breakables"
const COOLDOWN_MS := 250
const _META := &"shot_break_ms"


## The first breakable the segment `from` -> `to` (padded by `pad`, the round's size) meets, or null.
static func first_on_path(tree: SceneTree, from: Vector3, to: Vector3, pad: float, skip: Dictionary = {}) -> Node3D:
	if tree == null:
		return null
	GloomPool.shot(tree, from, to)   # step 577: a fire bolt lights the Matriarch's gloom as it crosses it
	var best: Node3D = null
	var best_d := INF
	for n in tree.get_nodes_in_group(GROUP):
		var b := n as Node3D
		if b == null or skip.has(b.get_instance_id()) or not b.has_method("hit_by_segment"):
			continue
		if b.hit_by_segment(from, to, pad):
			var d := from.distance_to(b.global_position)
			if d < best_d:
				best_d = d
				best = b
	return best


## Strikes every breakable within `radius` of `at` (ground plane). Returns how many it struck.
static func in_radius(tree: SceneTree, at: Vector3, radius: float) -> int:
	if tree == null:
		return 0
	GloomPool.blast(tree, at, radius)   # step 577: fire lights it, any other blast beats it back
	var count := 0
	for n in tree.get_nodes_in_group(GROUP):
		var b := n as Node3D
		if b != null and b.surface_distance(at) <= radius and strike(b):
			count += 1
	return count


## Strikes every breakable in a cone from `origin` along `fwd` (`half_deg` either side, `reach` long).
static func in_cone(tree: SceneTree, origin: Vector3, fwd: Vector3, reach: float, half_deg: float) -> int:
	if tree == null:
		return 0
	GloomPool.cone(tree, origin, fwd, reach, half_deg)   # step 577
	var count := 0
	for n in tree.get_nodes_in_group(GROUP):
		var b := n as Node3D
		if b == null or b.surface_distance(origin) > reach:
			continue
		var to := b.global_position - origin
		to.y = 0.0
		if to.length() > 0.8 and rad_to_deg(fwd.angle_to(to.normalized())) > maxf(half_deg, 30.0):
			continue
		if strike(b):
			count += 1
	return count


## One ranged or area strike on `b`, with the player's word over it. False if it was struck too
## recently (the same volley or blow) to count again.
static func strike(b: Node3D) -> bool:
	if b == null or not b.has_method("strike"):
		return false
	var now := Sim.ms()
	if b.has_meta(_META) and now - int(b.get_meta(_META)) < COOLDOWN_MS:
		return false
	stamp(b)
	var note: String = b.break_note() if b is HallBell else ""
	var broke: bool = b.strike()
	var p = b.get_tree().get_first_node_in_group("players") if b.is_inside_tree() else null
	if p != null and p.has_method("break_feedback"):
		p.break_feedback(b, broke, note)
	return true


## Marks `b` as just struck (a melee blow does this too, so a relic ring on the same blow doesn't
## count twice).
static func stamp(b: Node) -> void:
	b.set_meta(_META, Sim.ms())
