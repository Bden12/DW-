class_name LockdownRing
extends Node3D
## Step 225 (plan row R3-06, GDD 14): the Overseer's Lockdown. `count` laser posts rise round a spot
## (its squad's middle) at `radius` metres and join hands with red beams. A beam between two standing
## posts burns anyone who crosses it (a share of max HP cut by Fire resistance, like every lab laser,
## plus Burn), at most once every `again` seconds. It lasts `time` seconds, ends the moment the Overseer
## falls, and each post is breakable: breaking one darkens both its beams, which is the way through (or
## out). Enemies are never hurt. The red ring on the floor (an AttackTelegraph) shows where the posts
## will rise before it starts.

signal ended(ring: LockdownRing)

const BEAM_W := 0.1
const BEAM_H := 1.0          # beams burn at this height: a jump over them does not clear them (tall)
const BODY_R := 0.4
const SHARE := 0.1

var owner_enemy: WeakRef
var center := Vector3.ZERO
var radius := 4.0
var time := 6.0
var again := 0.9
var posts: Array[LockdownPost] = []
var _bars: Array = []         # MeshInstance3D per beam i: post i to post i + 1
var _hit_cd := {}             # player instance id -> seconds until it can be hit again
var over := false


## Raises the ring round `at`. `count` posts evenly spaced, the first at angle `phase` (radians).
static func raise(parent: Node, p_owner: Enemy, at: Vector3, p_radius: float, count: int, p_time: float,
		phase: float = 0.0) -> LockdownRing:
	var r := LockdownRing.new()
	r.owner_enemy = weakref(p_owner)
	r.center = at
	r.radius = p_radius
	r.time = p_time
	parent.add_child(r)
	r.global_position = at
	for i in count:
		var post := LockdownPost.new()
		r.add_child(post)
		var a := phase + TAU * i / float(count)
		post.position = Vector3(cos(a), 0, sin(a)) * p_radius
		post.broken_down.connect(r._on_post_broken)   # a method, not a lambda: a freed ring drops the link (Step 294)
		r.posts.append(post)
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(BEAM_W, BEAM_W, 1.0)
		bar.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.12, 0.06, 0.75)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.15, 0.08)
		bar.material_override = mat
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.add_child(bar)
		r._bars.append(bar)
	r._refresh()
	Sfx.play("shock_zap", at + Vector3(0, 1.0, 0), -6.0, 0.7)
	return r


func _on_post_broken(_p: Node) -> void:
	_refresh()


func _ready() -> void:
	add_to_group("lockdown_rings")


func live_posts() -> int:
	return posts.filter(func(p): return is_instance_valid(p) and not p.is_broken).size()


## Whether the beam from post `i` to the next stands.
func beam_up(i: int) -> bool:
	var a := posts[i]
	var b := posts[(i + 1) % posts.size()]
	return is_instance_valid(a) and is_instance_valid(b) and not a.is_broken and not b.is_broken


## The beams as flat segments [[from, to], ...] of the ones that stand (world space).
func segments() -> Array:
	var out: Array = []
	for i in posts.size():
		if beam_up(i):
			out.append([posts[i].global_position, posts[(i + 1) % posts.size()].global_position])
	return out


func _refresh() -> void:
	for i in posts.size():
		var bar := _bars[i] as MeshInstance3D
		if bar == null:
			continue
		bar.visible = beam_up(i)
		if not bar.visible:
			continue
		var a := posts[i].position + Vector3(0, LockdownPost.HEIGHT * 0.65, 0)
		var b := posts[(i + 1) % posts.size()].position + Vector3(0, LockdownPost.HEIGHT * 0.65, 0)
		bar.position = (a + b) * 0.5
		(bar.mesh as BoxMesh).size = Vector3(BEAM_W, BEAM_W, a.distance_to(b))
		bar.transform = Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP), bar.position)
	if live_posts() < 2 and not over:
		end()


## Flat distance from `p` to the segment a-b.
static func seg_distance(p: Vector3, a: Vector3, b: Vector3) -> float:
	var pa := Vector2(p.x, p.z)
	var aa := Vector2(a.x, a.z)
	var ab := Vector2(b.x, b.z) - aa
	var t := clampf((pa - aa).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (aa + ab * t).distance_to(pa)


## Whether `p` is touching a standing beam.
func crosses(p: Vector3) -> bool:
	for s in segments():
		if seg_distance(p, s[0], s[1]) <= BODY_R + BEAM_W * 0.5:
			return true
	return false


func _physics_process(delta: float) -> void:
	if over:
		return
	time -= delta
	var boss: Variant = owner_enemy.get_ref() if owner_enemy else null
	if time <= 0.0 or boss == null or not is_instance_valid(boss) or (boss as Enemy).is_dead():
		end()
		return
	for k in _hit_cd.keys():
		_hit_cd[k] = float(_hit_cd[k]) - delta
	for n in get_tree().get_nodes_in_group("players"):
		var p := n as PlayerController
		if p == null or p.is_dead():
			continue
		if float(_hit_cd.get(p.get_instance_id(), 0.0)) > 0.0 or not crosses(p.global_position):
			continue
		burn(p)


## One burn on `p` (also called by tests).
func burn(p: PlayerController) -> float:
	_hit_cd[p.get_instance_id()] = again
	var dmg := FloorHazard.damage_for(p, SHARE, Enums.Element.FIRE)
	dmg *= p.laser_taken_mult()   # step 223: the Insulated perk halves the first laser hit every 8 s
	if p.hp > p.max_hp * LaserHazard.FLOOR_SAFE_HP:
		dmg = minf(dmg, p.hp - 1.0)
	p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false,
		"telegraphed": true, "hazard": true})
	p.apply_status(Enums.Status.BURN, dmg)
	Sfx.play("shock_zap", p.global_position + Vector3(0, 1.0, 0), -4.0, 0.9)
	return dmg


func end() -> void:
	if over:
		return
	over = true
	for p in posts:
		if is_instance_valid(p) and not p.is_broken:
			p.is_broken = true
			p.remove_from_group("breakables")
			p.remove_from_group(ShotBreak.GROUP)
			p.queue_free()
	ended.emit(self)
	queue_free()
