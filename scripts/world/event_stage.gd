class_name EventStage
extends RefCounted
## Step 513: what every event (field and dungeon) is staged with, so they read as one family: real kit
## pieces instead of boxes, a warning ring under anything that falls, a payoff you can see from across
## the meadow, a chest that arrives instead of appearing. Everything here is drawn only inside the tree;
## the rules live in the events, which tests step by hand.
## Colour rules (docs/art/README.md): red warns, blue is safe or friendly, gold is reward.

const GOLD := Color(1.0, 0.78, 0.32)
const AETHER := Color(0.45, 0.82, 1.0)
const EARTH := Color(0.33, 0.25, 0.17)

## Which event kinds the last trips showed, by place ("field:<region>", "dungeon"), so the next roll starts with
## the ones you haven't met lately. For the sitting only (never saved); TestArena turns it on, tests roll plain.
static var remember := false
static var _seen := {}


## `pool` (already shuffled) with the kinds met lately moved to its end.
static func fresh_first(pool: Array, place: String) -> Array:
	var old: Array = _seen.get(place, []) if remember else []
	return pool.filter(func(k): return not old.has(k)) + pool.filter(func(k): return old.has(k))


## Notes this trip's kinds; `keep` is how many of them back the memory goes.
static func met(kinds: Array, place: String, keep: int) -> void:
	if remember:
		var all: Array = kinds + _seen.get(place, []).filter(func(k): return not kinds.has(k))
		_seen[place] = all.slice(0, keep)


## A Lantern Deep kit piece (rock, bone, quartz, timber) as a plain prop.
static func deep(parent: Node3D, id: StringName, at := Vector3.ZERO, size := 1.0, yaw := 0.0) -> MeshInstance3D:
	return _place(parent, DeepKit.mesh(id), at, size, yaw)


static func sky(parent: Node3D, id: StringName, at := Vector3.ZERO, size := 1.0, yaw := 0.0) -> MeshInstance3D:
	return _place(parent, SkyKit.mesh(id), at, size, yaw)


static func lab(parent: Node3D, id: StringName, at := Vector3.ZERO, size := 1.0, yaw := 0.0) -> MeshInstance3D:
	return _place(parent, LabKit.mesh(id), at, size, yaw)


## A field-kit piece in the field's own theme (a boulder is cut from that valley's rock).
static func field(parent: Node3D, id: StringName, theme: Dictionary, at := Vector3.ZERO, size := 1.0, yaw := 0.0) -> MeshInstance3D:
	return _place(parent, FieldKit.mesh(id, theme), at, size, yaw)


## A loose stone about 2 m across at size 1: the valley's own rock when there is a field `theme`, dark rock without.
static func rock(parent: Node3D, theme: Dictionary, at := Vector3.ZERO, size := 1.0, yaw := 0.0) -> MeshInstance3D:
	if theme.is_empty():
		return deep(parent, &"boulder", at, size, yaw)
	return field(parent, &"boulder_m", theme, at, size * 1.18, yaw)


## Every part of a siege-kit model (drop pod, sap pod) under one node, which is returned.
static func siege(parent: Node3D, id: StringName, size := 1.0, tint := SiegeKit.RUNE) -> Node3D:
	var root := Node3D.new()
	root.scale = Vector3.ONE * size
	parent.add_child(root)
	for part in SiegeKit.parts(id):
		SiegeKit.place(root, "%s/%s" % [id, part], tint)
	return root


static func _place(parent: Node3D, mesh: Mesh, at: Vector3, size: float, yaw: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.scale = Vector3.ONE * size
	m.rotation.y = yaw
	parent.add_child(m)
	return m


## A solid, unseen cylinder (what a prop that should stop you collides with).
static func solid(parent: Node3D, radius: float, height: float, at := Vector3.ZERO) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = height
	cs.shape = c
	b.add_child(cs)
	b.position = at + Vector3(0, height * 0.5, 0)
	parent.add_child(b)
	return b


static func light(parent: Node3D, color: Color, energy: float, reach: float, up := 1.2) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.position.y = up
	parent.add_child(l)
	return l


## Low mound of turned earth: a flat-bottomed dome with clods round its foot.
static func mound(parent: Node3D, r: float, color := EARTH) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var mat := EnvMaterials.flat(color)
	var dark := EnvMaterials.flat(color.darkened(0.25))
	var dome := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 1.1
	s.radial_segments = 14
	s.rings = 6
	dome.mesh = s
	dome.material_override = mat
	root.add_child(dome)
	var clod := SphereMesh.new()
	clod.radius = r * 0.26
	clod.height = r * 0.36
	clod.radial_segments = 6
	clod.rings = 3
	for i in 9:
		var c := MeshInstance3D.new()
		c.mesh = clod
		c.material_override = dark if i % 2 else mat
		var a := TAU * i / 9.0 + (i % 3) * 0.2
		c.position = Vector3(cos(a), 0.03, sin(a)) * r * (0.92 + 0.12 * (i % 2))
		c.rotation = Vector3(i, i * 1.7, 0)
		c.scale = Vector3.ONE * (0.7 + 0.18 * (i % 4))
		root.add_child(c)
	return root


## A red closing circle: something lands here when it shuts. Drive it with `warn_to`.
static func warn(parent: Node3D, at: Vector3, radius: float) -> MeshInstance3D:
	var m := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(radius, radius),
		GroundFx.DANGER, Color(GroundFx.DANGER, 0.26), 0.14, 0.05)
	m.position = at + Vector3(0, 0.05, 0)
	parent.add_child(m)
	return m


## A blue ring you may stand in; `progress` (warn_to) fills it from the rim inward.
static func safe_ring(parent: Node3D, at: Vector3, radius: float, color := AETHER) -> MeshInstance3D:
	var m := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(radius, radius),
		color, Color(color, 0.16), 0.12, 0.05)
	m.position = at + Vector3(0, 0.05, 0)
	parent.add_child(m)
	return m


static func warn_to(ring: MeshInstance3D, k: float) -> void:
	if ring != null and is_instance_valid(ring):
		GroundFx.set_param(ring, &"progress", clampf(k, 0.0, 1.0))


## Something falling out of the sky onto `at`, landing in `secs`: `piece` tumbles down a slanting line
## with a streak behind it, then goes (the landing is the caller's).
static func fall(parent: Node3D, piece: Node3D, at: Vector3, secs: float, streak := Color(0, 0, 0, 0), slant := Vector3(-7, 24, -9)) -> void:
	var hold := Node3D.new()
	parent.add_child(hold)
	hold.position = at + slant
	hold.add_child(piece)
	if streak.a > 0.0:
		var pts := []
		for i in 7:
			pts.append(slant.normalized() * i * 0.9)
		var tail := MeshInstance3D.new()
		tail.mesh = FxKit.ribbon(pts, 0.9, 0.6)
		tail.material_override = RewardFx._additive(Color(streak, 0.55))
		tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hold.add_child(tail)
	if not parent.is_inside_tree():
		hold.queue_free()
		return
	var tw := hold.create_tween()
	tw.tween_property(hold, "position", at, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(piece, "rotation", piece.rotation + Vector3(5, 3, 2), secs)
	tw.tween_callback(hold.queue_free)


static func dust(parent: Node3D, at: Vector3, radius: float) -> void:
	if not parent.is_inside_tree():
		return
	var d := GroundFx.dust(radius)
	parent.add_child(d)
	d.position = at + Vector3(0, 0.1, 0)
	d.finished.connect(d.queue_free)
	d.restart()


## The hit of anything heavy: dust, chips and a pale ring.
static func thud(parent: Node3D, at: Vector3, radius: float, color := Color(0.8, 0.7, 0.55)) -> void:
	if not parent.is_inside_tree():
		return
	dust(parent, at, radius)
	RewardFx.burst(parent, at + Vector3(0, 0.3, 0), color, 16, 4.0, 0.6)
	WaveRing.pulse(parent, at + Vector3(0, 0.05, 0), radius * 0.3, radius * 1.6, 0.45, color, 0.22)


## The end of an event, seen from far off. grade 0 small, 1 good, 2 the best there is.
static func payoff(parent: Node3D, at: Vector3, color := GOLD, grade := 1) -> void:
	if not parent.is_inside_tree():
		return
	RewardFx.column(parent, at, color, 5.0 + grade * 2.5, 0.5 + grade * 0.25, 1.2 + grade * 0.3)
	RewardFx.ring(parent, at, color, 3.0 + grade * 1.5, 0.9)
	RewardFx.burst(parent, at + Vector3(0, 0.6, 0), color, 26 + grade * 16, 5.0 + grade, 1.0)
	Sfx.play("aurora_chime", at + Vector3(0, 1, 0), -1.0, 1.0 + 0.12 * grade)


## A chest that arrives: thrown up out of the ground, then settling on its feet. It can't be opened
## in the air. Outside the tree (tests) it simply stands there.
static func toss(chest: Chest, high := 2.6) -> void:
	if chest == null or not chest.is_inside_tree():
		return
	var at := chest.position
	chest.enabled = false
	chest.fly()
	chest.position = at - Vector3(0, 0.6, 0)
	var turn := chest.rotation.y
	chest.rotation.y = turn - TAU
	thud(chest.get_parent() as Node3D, at, 1.4)
	Sfx.play("burrow_burst", at, -3.0)
	var tw := chest.create_tween()
	tw.tween_property(chest, "position", at + Vector3(0, high, 0), 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(chest, "rotation:y", turn, 0.75)
	tw.tween_property(chest, "position", at, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		chest.enabled = true
		chest.land()
		dust(chest.get_parent() as Node3D, at, 1.2)
		Sfx.play("impact_earth", at, -4.0)
		var sq := chest.create_tween()
		sq.tween_property(chest, "scale", Vector3(1.12, 0.84, 1.12), 0.06)
		sq.tween_property(chest, "scale", Vector3.ONE, 0.16))


## A soft pillar of light over something to walk to; free it when it has been found.
static func beacon(parent: Node3D, at: Vector3, color := GOLD, height := 9.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = 0.12
	c.bottom_radius = 0.34
	c.height = height
	c.radial_segments = 12
	c.cap_top = false
	c.cap_bottom = false
	var m := MeshInstance3D.new()
	m.mesh = c
	m.material_override = RewardFx._additive(Color(color, 0.22))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = at + Vector3(0, height * 0.5, 0)
	parent.add_child(m)
	return m


## One telegraphed hazard blow: a share of max HP, scaled by mode like the floor hazards.
static func hurt(source: Node, players: Array, at: Vector3, radius: float, share: float, mode: Enums.Mode,
		element := Enums.Element.GROUND) -> int:
	var n := 0
	for p in players:
		var q := WorldPos.of(p as Node3D)
		if Vector2(q.x - at.x, q.z - at.z).length() > radius or q.y - at.y > 2.2:
			continue
		var dmg := FloorHazard.damage_for(p, share * FloorHazard.share_mult(mode, OverloadLadder.of(source)), element)
		p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
		n += 1
	return n


static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Living players' world positions, for the clocks that only need to know where someone is.
static func spots(players: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p in players:
		out.append(WorldPos.of(p as Node3D))
	return out


static func players_in(tree: SceneTree) -> Array:
	return tree.get_nodes_in_group("players").filter(func(p): return p is PlayerController and not p.is_dead())
