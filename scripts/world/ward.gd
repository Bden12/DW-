class_name Ward
extends Node3D
## One built ward on a plinth (GDD 19, step 9). `GateSiege` ticks it with the live walkers; it
## acts on enemies only, never on players. Stats come from `WardDef`. Shots are blue-white, never
## red (red means danger, art README §2). Models are primitives for now; sounds borrow the status
## sounds.

signal pulsed(ward: Ward)

var id: StringName = &"frost"
var tier := 1
var fork: StringName = &""
## What a Beacon nearby gives this ward (set by GateSiege every frame).
var boost := {"power": 1.0, "range": 1.0, "rate": 1.0}
var pulses := 0
var rng := RandomNumberGenerator.new()

var _cd := 0.0
var _t := 0.0
var _head: Node3D
var _ring: MeshInstance3D
var _tier_marks: Array[Node3D] = []
var _flash := 0.0


func _ready() -> void:
	_build_model()
	_refresh_model()


func stats() -> Dictionary:
	return WardDef.stats(id, tier, fork)


func ward_name() -> String:
	var n := WardDef.ward_name(id)
	if fork != &"":
		n += ": " + String(WardDef.forks(id)[fork].name)
	return "%s (tier %d)" % [n, tier]


func reach() -> float:
	return float(stats().range) * float(boost.range)


## Raises the tier (3 needs a fork).
func set_level(p_tier: int, p_fork: StringName = &"") -> void:
	tier = clampi(p_tier, 1, 3)
	fork = p_fork if tier >= 3 else &""
	if is_inside_tree():
		_refresh_model()


## The walkers this ward can reach, nearest first.
func in_reach(walkers: Array) -> Array:
	var r := reach()
	var out: Array = []
	for e in walkers:
		if is_instance_valid(e) and not e.is_dead():
			var d := _flat(e.global_position - global_position)
			if d <= r:
				out.append([d, e])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out.map(func(p): return p[1])


func tick(delta: float, walkers: Array) -> void:
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	_animate()
	if not WardDef.attacks(id):
		return
	_cd -= delta
	if _cd > 0.0:
		return
	var near := in_reach(walkers)
	if near.is_empty():
		return
	var s := stats()
	_cd = float(s.interval) * float(boost.rate)
	pulses += 1
	match id:
		&"frost": _frost(s, near)
		&"spark": _spark(s, near)
		&"ember": _ember(s, near, walkers)
		&"thorn": _thorn(s, near)
		&"sentinel": _sentinel(s, near)
	_flash = 0.25
	pulsed.emit(self)


# --- Effects ------------------------------------------------------------------------------------

func _frost(s: Dictionary, near: Array) -> void:
	var hit := 0
	for e in near:
		for i in int(s.stacks):
			e.apply_status(Enums.Status.CHILL, 0.0, true)
		if float(s.dmg) > 0.0 and hit < 3:
			_hit(e, float(s.dmg))
		hit += 1
		if hit >= int(s.targets):
			break
	_ripple(WardDef.DATA[id].tint)
	_sound("status_chill", -10.0)


func _spark(s: Dictionary, near: Array) -> void:
	var first: Enemy = near[0]
	var hit: Array = [first]
	_zap(global_position + Vector3(0, 1.5, 0), first.global_position + Vector3(0, 0.8, 0))
	_hit(first, float(s.dmg))
	for i in int(s.stacks):
		first.apply_status(Enums.Status.SHOCK, 0.0, true)
	var from: Enemy = first
	for j in int(s.jumps):
		var best: Enemy = null
		var bd := 5.0
		for e in near:
			if hit.has(e):
				continue
			var d := _flat(e.global_position - from.global_position)
			if d < bd:
				bd = d
				best = e
		if best == null:
			break
		_zap(from.global_position + Vector3(0, 0.8, 0), best.global_position + Vector3(0, 0.8, 0))
		_hit(best, float(s.dmg) * 0.8)
		best.apply_status(Enums.Status.SHOCK, 0.0, true)
		hit.append(best)
		from = best
	_sound("status_shock", -10.0)


func _ember(s: Dictionary, near: Array, all: Array) -> void:
	# Lob at the walker with the most company, then burst around it.
	var centre: Enemy = near[0]
	var most := -1
	for e in near:
		var n := 0
		for o in all:
			if is_instance_valid(o) and not o.is_dead() and _flat(o.global_position - e.global_position) <= float(s.radius):
				n += 1
		if n > most:
			most = n
			centre = e
	var hits := 0
	for o in all:
		if hits >= int(s.targets):
			break
		if is_instance_valid(o) and not o.is_dead() and _flat(o.global_position - centre.global_position) <= float(s.radius):
			_hit(o, float(s.dmg))
			o.apply_status(Enums.Status.BURN, o.max_hp * float(s.dmg) * 3.0)
			hits += 1
	_burst(centre.global_position, float(s.radius))
	_sound("status_on", -8.0)


func _thorn(s: Dictionary, near: Array) -> void:
	# The walkers furthest along their lane first.
	var by_lane: Array = near.duplicate()
	by_lane.sort_custom(func(a, b): return a.lane_i > b.lane_i)
	for i in mini(int(s.targets), by_lane.size()):
		var e: Enemy = by_lane[i]
		e.apply_status(Enums.Status.BIND, 0.0, false)
		if float(s.dmg) > 0.0:
			_hit(e, float(s.dmg))
		_vine(e.global_position)
	_sound("status_numb", -8.0)


func _sentinel(s: Dictionary, near: Array) -> void:
	# The sentinels hold the walkers beside the post (rooted for a moment) and strike them.
	for i in mini(int(s.targets), near.size()):
		var e: Enemy = near[i]
		e.apply_status(Enums.Status.BIND, 0.0, false)
		_hit(e, float(s.dmg))
		_zap(global_position + Vector3(0, 1.0, 0), e.global_position + Vector3(0, 0.8, 0))
	_sound("hit_blunt", -12.0)


func _hit(e: Enemy, share: float) -> void:
	if not is_instance_valid(e) or e.is_dead():
		return
	e.receive({"damage": maxi(1, roundi(e.max_hp * share * float(boost.power))), "crit": false,
		"blocked": false}, null)


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


# --- Look ---------------------------------------------------------------------------------------

func _build_model() -> void:
	var tint: Color = WardDef.DATA[id].tint
	var stone := EnvMaterials.flat(Color(0.45, 0.47, 0.52))
	var glow := EnvMaterials.flat(tint * 0.6, tint, 1.6)
	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.35
	pm.bottom_radius = 0.5
	pm.height = 1.2
	post.mesh = pm
	post.material_override = stone
	post.position.y = 0.7
	add_child(post)
	_head = Node3D.new()
	_head.position.y = 1.55
	add_child(_head)
	var h := MeshInstance3D.new()
	match id:
		&"frost":
			var m := PrismMesh.new()
			m.size = Vector3(0.7, 1.1, 0.7)
			h.mesh = m
		&"spark":
			var m := TorusMesh.new()
			m.inner_radius = 0.28
			m.outer_radius = 0.46
			h.mesh = m
			h.rotation.x = PI / 2.0
		&"ember":
			var m := CylinderMesh.new()
			m.top_radius = 0.55
			m.bottom_radius = 0.3
			m.height = 0.4
			h.mesh = m
		&"thorn":
			var m := CylinderMesh.new()
			m.top_radius = 0.02
			m.bottom_radius = 0.3
			m.height = 1.0
			h.mesh = m
		&"beacon":
			var m := SphereMesh.new()
			m.radius = 0.4
			m.height = 0.8
			h.mesh = m
		_:
			var m := BoxMesh.new()
			m.size = Vector3(0.6, 0.6, 0.6)
			h.mesh = m
	h.material_override = glow
	_head.add_child(h)
	for i in 3:   # one mark per tier, stacked on the post
		var mk := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.42
		tm.outer_radius = 0.52
		mk.mesh = tm
		mk.material_override = glow
		mk.position.y = 0.35 + 0.32 * i
		add_child(mk)
		mk.visible = false
		_tier_marks.append(mk)
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = 0.6
	light.omni_range = 4.0
	light.position.y = 1.6
	add_child(light)
	_ring = MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.97
	rm.outer_radius = 1.0
	_ring.mesh = rm
	_ring.material_override = EnvMaterials.flat(Color(0.3, 0.65, 1.0), Color(0.4, 0.75, 1.0), 1.2)
	_ring.position.y = 0.2
	_ring.visible = false
	add_child(_ring)


func _refresh_model() -> void:
	for i in _tier_marks.size():
		_tier_marks[i].visible = i < tier
	_head.scale = Vector3.ONE * (0.9 + 0.15 * tier)
	_head.position.y = 1.4 + 0.3 * tier
	_ring.scale = Vector3(reach(), 1.0, reach())


## The range ring shows while a player stands at the plinth.
func show_range(on: bool) -> void:
	if _ring:
		_ring.visible = on
		_ring.scale = Vector3(reach(), 1.0, reach())


func _animate() -> void:
	if _head:
		_head.rotation.y = _t * (1.2 + _flash * 6.0)


func _sound(name: String, db: float) -> void:
	if is_inside_tree():
		Sfx.play(name, global_position + Vector3(0, 1.0, 0), db, 1.0)


func _fx_parent() -> Node:
	return get_parent() if get_parent() else self


func _zap(a: Vector3, b: Vector3) -> void:
	if not is_inside_tree():
		return
	var tint: Color = WardDef.DATA[id].tint
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var len := a.distance_to(b)
	bm.size = Vector3(0.08, 0.08, maxf(len, 0.1))
	m.mesh = bm
	m.material_override = EnvMaterials.flat(tint, tint, 3.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx_parent().add_child(m)
	m.global_position = (a + b) * 0.5
	if len > 0.01 and absf((b - a).normalized().y) < 0.99:
		m.look_at(b, Vector3.UP)
	var tw := m.create_tween()
	tw.tween_interval(0.12)
	tw.tween_callback(m.queue_free)


func _ripple(tint: Color) -> void:
	if not is_inside_tree():
		return
	var m := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.95
	tm.outer_radius = 1.0
	m.mesh = tm
	m.material_override = EnvMaterials.flat(tint, tint, 2.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx_parent().add_child(m)
	m.global_position = global_position + Vector3(0, 0.3, 0)
	m.scale = Vector3(0.4, 1.0, 0.4)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(reach(), 1.0, reach()), 0.45)
	tw.tween_callback(m.queue_free)


func _burst(at: Vector3, radius: float) -> void:
	if is_inside_tree():
		ImpactFx.burst(_fx_parent(), at + Vector3(0, 0.2, 0), Vector3.UP, Color(0.9, 0.95, 1.0), 10)


func _vine(at: Vector3) -> void:
	if is_inside_tree():
		ImpactFx.burst(_fx_parent(), at + Vector3(0, 0.1, 0), Vector3.UP, Color(0.7, 0.95, 0.85), 5)
