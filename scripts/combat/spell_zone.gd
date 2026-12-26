class_name SpellZone
extends Node3D
## Step 548 (GDD 05): a player's spell that acts from a spot on the ground. Rot Cloud lies there and poisons, Mending Ring heals
## whoever stands in it, Falling Star comes down on it after a moment. All of them are friendly: a blue rim (red is danger), and they
## never touch a player except to heal. (FieldEffect is the enemies' kind.)

const GROUP := &"spell_zones"
const RIM := Color(0.35, 0.72, 1.0)
const TICK := 1.0
const FADE := 0.4

var player: PlayerController
var spell: SpellDef
var radius := 3.0
var boost := 1.0
var mp_at := -1.0
## MEND_ZONE: HP a second.
var heal := 0.0
var _age := 0.0
var _next := 0.0
var _ended := false
var _met := {}   # CLOUD: enemy instance id -> the damage its one hit did, which its Poison is a share of
var _disc: MeshInstance3D


## `big`: a charged one's reach. A second cast of a cloud or ring takes the place of the first.
static func lay(p: PlayerController, s: SpellDef, at: Vector3, big: float = 1.0, p_boost: float = 1.0, p_mp_at: float = -1.0) -> SpellZone:
	for z: SpellZone in p.get_tree().get_nodes_in_group(GROUP):
		if z.player == p and z.spell.id == s.id and s.shape != SpellDef.Shape.STAR:
			z.end()
	var zone := SpellZone.new()
	zone.player = p
	zone.spell = s
	zone.radius = s.radius * big
	zone.boost = p_boost
	zone.mp_at = p_mp_at
	p.get_parent().add_child(zone)
	zone.global_position = at
	zone._look()
	return zone


func _ready() -> void:
	add_to_group(GROUP)


func _physics_process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if _ended:
		return
	if not is_instance_valid(player) or not player.is_inside_tree() or player.is_dead():
		end()
		return
	_age += delta
	if spell.shape == SpellDef.Shape.STAR:
		GroundFx.set_param(_disc, &"progress", clampf(_age / Tuning.STAR_FALL_SECS, 0.01, 1.0))
		if _age >= Tuning.STAR_FALL_SECS:
			_star_lands()
		return
	if _age >= spell.duration:
		end()
		return
	_next -= delta
	var beat := _next <= 0.0
	if beat:
		_next += Tuning.ROT_TICK if spell.shape == SpellDef.Shape.CLOUD else TICK
	if spell.shape == SpellDef.Shape.CLOUD:
		_rot(beat)
	elif beat:
		_mend()


func covers(c: Combatant, slack: float) -> bool:
	return Vector2(c.global_position.x - global_position.x, c.global_position.z - global_position.z).length() <= radius + slack


## Each enemy is struck once, as it is first touched; after that the cloud only poisons. So one cloud is one spell hit an enemy for
## what counts them (procs, tech, MP), and its later Poison starts no reaction by itself.
func _rot(beat: bool) -> void:
	for c in SpellShapes.enemies(player):
		if not covers(c, c.hit_radius() - 0.5):
			continue
		var id := c.get_instance_id()
		if not _met.has(id):
			_met[id] = player.spell_strike(c, spell, boost, false, mp_at)
		elif beat:
			player.inflict(c, player.build.spell_status(spell.status) as Enums.Status, _met[id], true, false)
	if _age <= 0.1:
		ShotBreak.in_radius(get_tree(), global_position, radius)


func _mend() -> void:
	for n in get_tree().get_nodes_in_group("players"):
		var c := n as Combatant
		if c == null or c.is_dead() or not covers(c, 0.3):
			continue
		if c.hp < c.max_hp or c is PlayerController and (c as PlayerController)._perk(&"overflow"):   # no "+0" at full HP; Overflow makes use of what is spare
			c.heal(heal)
			SpellFx.mend_mote(c)


func _star_lands() -> void:
	SpellFx.star_hit(get_parent(), global_position, radius, spell.element)
	Sfx.play("star_land", global_position + Vector3(0, 0.4, 0), -1.0, 1.0, true)
	player._shake(0.3)
	ShotBreak.in_radius(get_tree(), global_position, radius)
	for c in SpellShapes.enemies(player):
		if covers(c, c.hit_radius() - 0.5):
			player.spell_strike(c, spell, boost, false, mp_at)
	end()


func end() -> void:
	if _ended:
		return
	_ended = true
	remove_from_group(GROUP)
	for n in get_children():
		if n is GPUParticles3D:
			(n as GPUParticles3D).emitting = false
	if not is_inside_tree() or _disc == null:
		queue_free()
		return
	var tw := create_tween()
	tw.tween_method(func(v: float): GroundFx.set_param(_disc, &"fade", v), 1.0, 0.0, FADE)
	tw.tween_interval(1.0)   # the last motes die out
	tw.tween_callback(queue_free)


func _look() -> void:
	var star := spell.shape == SpellDef.Shape.STAR
	_disc = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.FILL if star else GroundFx.Mode.CRAWL, Vector2(radius, radius), RIM,
		Color(spell.color, 0.3) if star else Color(0.2, 0.27, 0.08, 0.6) if spell.shape == SpellDef.Shape.CLOUD else Color(spell.color, 0.2), 0.12, 0.0, _ground_mesh())
	add_child(_disc)
	if star:
		SpellFx.star_fall(self, Tuning.STAR_FALL_SECS)
	elif spell.shape == SpellDef.Shape.CLOUD:
		SpellFx.rot(self, radius)
	else:
		SpellFx.mending(self, radius)


## A disc that lies on the ground under it, bumps and all.
func _ground_mesh() -> ArrayMesh:
	const RINGS := 3
	const STEPS := 24
	var pts: Array = [Vector3(0, _rise(0.0, 0.0), 0)]
	for k in range(1, RINGS + 1):
		for i in STEPS:
			var x := cos(TAU * i / STEPS) * (radius + 0.05) * k / RINGS
			var z := sin(TAU * i / STEPS) * (radius + 0.05) * k / RINGS
			pts.append(Vector3(x, _rise(x, z), z))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for v in pts:
		st.add_vertex(v)
	for i in STEPS:
		var j := (i + 1) % STEPS
		for v in [0, 1 + i, 1 + j]:
			st.add_index(v)
		for k in RINGS - 1:
			var a := 1 + k * STEPS
			var b := a + STEPS
			for v in [a + i, b + i, b + j, a + i, b + j, a + j]:
				st.add_index(v)
	return st.commit()


## How far the ground at (x, z) from the middle stands over the middle, kept to a slope a person could walk.
func _rise(x: float, z: float) -> float:
	var y := player._ground_y(global_position + Vector3(x, 0, z)) - global_position.y
	return clampf(y, -1.0, 1.0) + 0.04
