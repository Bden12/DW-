class_name Pickup
extends Node3D
## Something on the ground (GDD 06/07). Shards and gold pop out of a defeated enemy and fly
## to you when you're close; items sit under a light beam in their rarity color until you
## walk over them. `on_collect(player) -> bool` decides whether it was taken.

enum Kind { SHARDS, GOLD, ITEM, SAP, MOSS }

var kind: Kind = Kind.SHARDS
var amount: int = 0
var loot: Dictionary = {}
var color: Color = Color(0.3, 0.9, 1.0)
var on_collect: Callable
## Step 588: how a loot filter rule wants it to look (LootFilter.look), or {} for its rarity's own look.
var _look := {}
var _velocity := Vector3.ZERO
var _age := 0.0
var _retry := 0.0
var _mesh: MeshInstance3D
var _beam: MeshInstance3D
var _beam_pulse := 0.0
var _pull := 0.0          # seconds spent inside the magnet: the fly-in speeds up with it
var _popping := true      # still in the pop-out arc; once landed the magnet may lift it freely
const SLIDE_SPEED := 7.0
const SLIDE_REACH := 7.0    # how far it looks for open floor (a Crown Chamber well is 2.7 m to the rim)
const STAND := 0.45         # room a player needs to stand there
var _slide_to := Vector3.INF   # items: open floor to slide to, when it landed inside something solid (step 444)
var _collected := false   # a pickup gives its value once, then is gone this frame
var _orbit: Node3D        # items: small crystals circling the main one
var _ring: MeshInstance3D # items: glow on the floor under the drop


static func spawn(parent: Node, at: Vector3, p_kind: Kind, p_amount: int, p_loot: Dictionary,
		collect: Callable, rng: RandomNumberGenerator) -> Pickup:
	var p := Pickup.new()
	p.kind = p_kind
	p.amount = p_amount
	p.loot = p_loot
	p.on_collect = collect
	if p_kind == Kind.GOLD:
		p.color = Color(1.0, 0.85, 0.3)
	elif p_kind == Kind.ITEM:
		p._read_look()
	elif p_kind == Kind.SAP:
		p.color = Color(0.62, 0.92, 0.3)   # the siege's sap (GDD 19)
	elif p_kind == Kind.MOSS:
		p.color = Color(0.36, 0.95, 0.72)  # glowmoss, the Glimmerwick's food (GDD 20)
	var ang := rng.randf() * TAU
	var spd := rng.randf_range(1.0, 2.6) if p_kind != Kind.ITEM else rng.randf_range(0.6, 1.4)
	p._velocity = Vector3(cos(ang) * spd, 4.5, sin(ang) * spd)
	parent.add_child(p)
	WorldPos.place(p, Vector3(at.x, 0.8, at.z))
	return p


func _ready() -> void:
	add_to_group(&"pickups")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON   # moved in physics ticks (the world's default is off)
	_build()


## An item's colour: the loot filter rule's that fits it, else its own (its rarity's).
func _read_look() -> void:
	_look = LootFilter.look(loot.item) if loot.get("type", "") == "gear" else {}
	color = _look.get("color", loot.get("color", Color.WHITE))


## The filter's rules changed: gear already on the ground takes its new look.
func apply_filter() -> void:
	if kind != Kind.ITEM or loot.get("type", "") != "gear" or _collected:
		return
	var before := _look
	_read_look()
	if _look == before:
		return
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_build()


func _build() -> void:
	_mesh = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.8
	match kind:
		Kind.SHARDS:
			_mesh.mesh = _crystal(0.13, 0.24)
			mat.emission_energy_multiplier = 1.6
			_add_halo(_mesh, 0.34, 0.5)
		Kind.SAP, Kind.MOSS:
			var m := SphereMesh.new()
			m.radius = 0.15
			m.height = 0.3
			_mesh.mesh = m
		Kind.GOLD:
			var m := CylinderMesh.new()
			m.top_radius = 0.16
			m.bottom_radius = 0.16
			m.height = 0.06
			_mesh.mesh = m
			_mesh.rotation.x = PI / 2.0
		Kind.ITEM:
			_build_item_shape()
			mat.emission_energy_multiplier = 1.4
			_add_beam()
			if loot.get("type", "") == "material" and String(loot.item).begins_with("aether_core_"):
				DistortFx.core(self, color)   # step 253 (V9): an Aether Core has its own ring and crown
			else:
				_add_item_flourish()
	_mesh.material_override = mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)


## A faceted double pyramid (flat-shaded), `r` wide at the waist and `h` tall each way.
static func _crystal(r: float, h: float, squash: float = 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: Array[Vector3] = []
	for i in 6:
		var a := TAU * i / 6.0
		ring.append(Vector3(cos(a) * r, 0.0, sin(a) * r * squash))
	var top := Vector3(0, h, 0)
	var bot := Vector3(0, -h * 0.7, 0)
	for i in 6:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 6]
		for v in [top, b, a, bot, a, b]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## A translucent additive glow ball; `parent` scales it along with the pickup.
func _add_halo(parent: Node3D, radius: float, alpha: float) -> MeshInstance3D:
	var h := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	h.mesh = m
	h.material_override = RewardFx._additive(Color(color, alpha * 0.35))
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(h)
	return h


## The held shape tells the loot apart without colour: gear a tall gem, chips a flat diamond
## plate, disks a coin, keys and materials a fat crystal.
func _build_item_shape() -> void:
	match loot.get("type", ""):
		"chip":
			var m := BoxMesh.new()
			m.size = Vector3(0.36, 0.06, 0.36)
			_mesh.mesh = m
			_mesh.rotation.z = 0.5
		"disk":
			var m := CylinderMesh.new()
			m.top_radius = 0.24
			m.bottom_radius = 0.24
			m.height = 0.05
			_mesh.mesh = m
			_mesh.rotation.z = 0.7
		"gear":
			_mesh.mesh = _crystal(0.17, 0.34, 0.8)
		_:
			_mesh.mesh = _crystal(0.22, 0.26)


## Bobbing gem, circling sparks and a glow on the floor; richer rarities get more sparks.
func _add_item_flourish() -> void:
	_add_halo(_mesh, 0.42, 0.55)
	var rarity := RewardFx.loot_rarity(loot)
	_orbit = Node3D.new()
	add_child(_orbit)
	var mat := RewardFx._additive(Color(color.lightened(0.4), 0.9))
	for i in 2 + rarity:
		var s := MeshInstance3D.new()
		s.mesh = _crystal(0.04, 0.07)
		s.material_override = mat
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * i / float(2 + rarity)
		s.position = Vector3(cos(a) * 0.55, sin(a * 2.0) * 0.12, sin(a) * 0.55)
		_orbit.add_child(s)
	_ring = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.7
	c.bottom_radius = 0.7
	c.height = 0.01
	_ring.mesh = c
	_ring.material_override = RewardFx._additive(Color(color, 0.25))
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position.y = -0.23
	add_child(_ring)
	if _is_prime():
		PrimeFx.drop_sign(_orbit)   # it turns with the sparks (step 730)


func _is_prime() -> bool:
	return loot.get("type", "") == "gear" and loot.item.prime


func _add_beam() -> void:
	var beam := MeshInstance3D.new()
	var rarity := RewardFx.loot_rarity(loot)
	# A rule's Stand out gives any drop a Legendary's beam; the pips still say its rarity.
	var st := RewardFx.style(maxi(rarity, Enums.Rarity.LEGENDARY) if _look.get("loud", false) else rarity)
	_beam_pulse = st.pulse
	var c := CylinderMesh.new()
	c.top_radius = 0.06
	c.bottom_radius = st.beam_w
	c.height = st.beam_h
	beam.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.material_override = mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position.y = st.beam_h * 0.5 - 0.2
	add_child(beam)
	_beam = beam
	# Rarity without colour: the beam gets taller and wider, and pips float over the item.
	var pips := RewardFx.pip_row(rarity, color)
	pips.position.y = 0.55
	add_child(pips)
	var t: String = loot.get("type", "")
	if not _look.is_empty() or (t == "gear" and (loot.item.rarity >= Enums.Rarity.RARE or _is_prime())) or t == "key" or t == "material":
		var l := Label3D.new()
		l.text = loot.name if _look.is_empty() else "◆ %s ◆" % loot.name   # a rule's pick, without relying on colour
		l.modulate = color
		l.outline_modulate = Color.BLACK
		l.outline_size = 10
		l.font_size = 60 if _look.get("loud", false) else 48
		l.pixel_size = 0.0075
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		l.position.y = 0.9
		add_child(l)


## Gives the pickup to `player` once. True when it was taken (the node is hidden and freed).
func try_collect(player: Node3D) -> bool:
	if _collected or is_queued_for_deletion():
		return false
	if not (on_collect.is_valid() and on_collect.call(player)):
		return false
	_collected = true
	visible = false
	set_physics_process(false)
	queue_free()
	return true


func _physics_process(delta: float) -> void:
	if _collected:
		return
	_age += delta
	_retry = maxf(_retry - delta, 0.0)
	_mesh.rotation.y += delta * 2.5
	if kind == Kind.ITEM and not _popping:
		_mesh.position.y = 0.18 + sin(_age * 2.6) * 0.07
		if _orbit:
			_orbit.rotation.y -= delta * 1.8
			_orbit.position.y = _mesh.position.y
		if _ring:
			(_ring.material_override as StandardMaterial3D).albedo_color.a = 0.2 + 0.1 * sin(_age * 3.0)
	if _beam and _beam_pulse > 0.0:
		(_beam.material_override as StandardMaterial3D).albedo_color.a = 0.35 + 0.15 * sin(_age * _beam_pulse * 2.0)
	# Pop out, then settle on the floor.
	# (The magnet lifts a pickup above the floor; that must not restart the fall, which used to drop
	# it back every other frame and make the pull slow and unreliable.)
	if _popping and (global_position.y > 0.25 or _velocity.y > 0.0):
		_velocity.y -= 14.0 * delta
		var step := _velocity * delta
		# Don't let a drop arc through a wall (it could land outside the room, out of reach).
		var flat := Vector3(step.x, 0, step.z)
		if flat.length() > 0.0001 and is_inside_tree():
			var from := global_position
			var q := PhysicsRayQueryParameters3D.create(from, from + flat.normalized() * (flat.length() + 0.3))
			q.collide_with_areas = false
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty() and hit.collider is StaticBody3D:
				_velocity.x = 0.0
				_velocity.z = 0.0
				step = Vector3(0, step.y, 0)
		global_position += step
		if global_position.y <= 0.25:
			global_position.y = 0.25
			_velocity = Vector3.ZERO
			_popping = false
			if kind == Kind.ITEM and _solid(global_position, 0.05):
				var player_near := _nearest_player()
				_slide_to = open_spot(global_position, player_near.global_position if player_near else global_position, _solid.bind(STAND))
		return
	_popping = false
	if _slide_to != Vector3.INF:
		global_position = global_position.move_toward(_slide_to, SLIDE_SPEED * delta)
		if global_position.is_equal_approx(_slide_to):
			_slide_to = Vector3.INF
	if _age < 0.4:
		return
	var player := _nearest_player()
	if player == null:
		return
	var to := player.global_position - global_position
	to.y = 0.0
	var d := to.length()
	if kind != Kind.ITEM and d < Tuning.PICKUP_MAGNET:
		# Accelerating fly-in: from the edge of the range it reaches you in about a third of a second.
		_pull += delta
		var speed := Tuning.PICKUP_PULL_START + Tuning.PICKUP_PULL_ACCEL * _pull
		global_position += to.normalized() * minf(d, speed * delta)
		# Shards and gold lift toward you and shrink as they arrive.
		global_position.y = lerpf(global_position.y, 0.95, MoveFeel.smooth(14.0, delta))
		_mesh.scale = Vector3.ONE * clampf(d / Tuning.PICKUP_MAGNET + 0.35, 0.35, 1.0)
	elif kind != Kind.ITEM:
		_pull = 0.0
	if d < Tuning.PICKUP_TOUCH and _retry <= 0.0:
		if not try_collect(player):
			_retry = 2.0


## Step 444: open floor near `from`, on the side facing `toward` (the player, so never through a wall into the next
## room), or INF when there is none. `solid(at) -> bool`: is there no room to stand there? Loot used to stay inside
## the Crown Chamber's wells, out of anyone's reach.
static func open_spot(from: Vector3, toward: Vector3, solid: Callable) -> Vector3:
	var best := Vector3.INF
	var best_cost := INF
	for ring in range(1, roundi(SLIDE_REACH / 0.35) + 1):
		var r := ring * 0.35
		for i in 24:
			var at := from + Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * r
			var cost := r + Vector2(at.x - toward.x, at.z - toward.z).length() * 0.9
			if cost < best_cost and not solid.call(at):
				best = at
				best_cost = cost
	return best


## Something that never moves away (a wall, a well, a prop) within `radius` of `at`, at knee height.
func _solid(at: Vector3, radius: float) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = radius
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.transform.origin = at + Vector3(0, 0.35, 0)
	return get_world_3d().direct_space_state.intersect_shape(q, 8).any(func(h): return h.collider is StaticBody3D)


## Takes every pickup in `pickups` lying inside `area` (x, z) for `p`, as if they'd walked over it;
## returns the names of the items that couldn't be taken (a full bag). The return portal uses this
## so stepping in never forfeits a boss's drops (the first clear's Prime drops only once).
static func sweep(pickups: Array, p: PlayerController, area: Rect2) -> Array[String]:
	var left: Array[String] = []
	for n in pickups:
		if not (n is Pickup) or n.is_queued_for_deletion() or n._collected:
			continue
		var at: Vector3 = n.global_position if n.is_inside_tree() else n.position
		if not area.has_point(Vector2(at.x, at.z)):
			continue
		if n.try_collect(p):
			pass
		elif n.kind == Kind.ITEM:
			left.append(n.loot.get("name", "?"))
	return left


func _nearest_player() -> Node3D:
	var best: Node3D = null
	for p in get_tree().get_nodes_in_group("players"):
		if p.is_dead():
			continue
		if best == null or p.global_position.distance_to(global_position) < best.global_position.distance_to(global_position):
			best = p
	return best
