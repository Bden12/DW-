class_name RotBulb
extends Node3D
## A rot bulb (GDD 14 Puzzles). Any blow sets it off (melee, a round, a spell, a relic blast; step 196): it swells with a red ring (the fuse,
## Tuning.ROT_BULB_FUSE), then bursts. Anyone inside the ring when it bursts takes a share of max
## HP; every VineWall within Tuning.ROT_BULB_REACH of the bulb (and only those) starts to rot. It
## regrows after Tuning.ROT_BULB_REGROW seconds, ready for the next blow.
signal burst_done(bulb: RotBulb)

enum State { READY, FUSE, SPENT }

var state := State.READY
var mode: Enums.Mode = Enums.Mode.NORMAL
var fuse_left := 0.0
var regrow_left := 0.0
var hits_taken := 0
var walls_rotted := 0
var hint := "Rot bulb\nStrike it, then stand clear"   # set before it enters the tree
var _ring: MeshInstance3D
var _bulb: Node3D
var _skin: MeshInstance3D
var _label: Label3D   # step 546: it had no name, and nothing said to hit it


func _ready() -> void:
	add_to_group("breakables")   # a melee swing reaches it (PlayerController._hit_breakables)
	add_to_group(ShotBreak.GROUP)   # and so do rounds, spells and relic blasts (step 196)
	_bulb = Node3D.new()
	_skin = MeshInstance3D.new()
	if SiegeKit.has("rot_heart/bulb"):   # step 546: the Rotbloom's ribbed bulb, cut down to size (it was a plain ball)
		_skin.mesh = SiegeKit.mesh("rot_heart/bulb", SiegeKit.VENOM)
		var box := _skin.mesh.get_aabb()
		var fit := 1.25 / maxf(box.size.x, box.size.z)
		_skin.scale = Vector3.ONE * fit
		_skin.position = -box.get_center() * fit
	else:
		var sm := SphereMesh.new()
		sm.radius = 0.55
		sm.height = 1.1
		_skin.mesh = sm
	_bulb.add_child(_skin)
	_bulb.position.y = 0.7
	add_child(_bulb)
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = Tuning.ROT_BULB_BURST_RADIUS - 0.08
	tm.outer_radius = Tuning.ROT_BULB_BURST_RADIUS
	_ring.mesh = tm
	_ring.position.y = 0.05
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.2, 0.15)
	rm.emission_enabled = true
	rm.emission = Color(1.0, 0.2, 0.15)
	_ring.material_override = rm
	_ring.visible = false
	add_child(_ring)
	_label = Interactable.label(self, hint, Color(0.9, 0.7, 0.95), 2.2, 34)
	_paint()


func _pos() -> Vector3:
	return global_position if is_inside_tree() else position


func surface_distance(p: Vector3) -> float:
	var d := p - _pos()
	return maxf(Vector2(d.x, d.z).length() - 0.55, 0.0)


## True if a round flying `from` -> `to` (padded by `pad`) meets the bulb (ShotBreak, step 196).
## A spent bulb has shrunk into the floor: rounds pass over it.
func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
	if state == State.SPENT:
		return false
	var c := _pos()
	var seg := Vector2(to.x - from.x, to.z - from.z)
	var rel := Vector2(c.x - from.x, c.z - from.z)
	var t := clampf(rel.dot(seg) / maxf(seg.length_squared(), 0.0001), 0.0, 1.0)
	var y := lerpf(from.y, to.y, t) - c.y
	return (rel - seg * t).length() <= 0.55 + pad and y > -0.4 and y < 1.9


## A blow (the player's `_hit_breakables`, or ShotBreak for rounds and blasts). Returns false (it is never "broken" by the blow).
func strike() -> bool:
	if state != State.READY:
		return false
	hits_taken += 1
	state = State.FUSE
	fuse_left = Tuning.ROT_BULB_FUSE
	_ring.visible = true
	Sfx.play("bulb_swell", _pos(), -2.0)
	_paint()
	return false


func _physics_process(delta: float) -> void:
	advance(delta)


func _process(delta: float) -> void:
	if state == State.FUSE:   # swells every frame, so smoothly
		_bulb.scale = _bulb.scale.move_toward(Vector3.ONE * 1.4, delta * 0.4 * sqrt(3.0) / Tuning.ROT_BULB_FUSE)


func advance(delta: float, players = null) -> void:
	match state:
		State.FUSE:
			fuse_left -= delta
			if fuse_left <= 0.0:
				burst(players)
		State.SPENT:
			regrow_left -= delta
			if regrow_left <= 0.0:
				state = State.READY
				_paint()


## The burst: hurts whoever stands in the ring, rots the walls it reaches (only those).
func burst(players = null) -> void:
	state = State.SPENT
	regrow_left = Tuning.ROT_BULB_REGROW
	_ring.visible = false
	_bulb.scale = Vector3.ONE
	Sfx.play("bulb_burst", _pos(), 0.0)
	var pool: Array = players if players != null else \
		(get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	for p in pool:
		if p is PlayerController and not p.is_dead() and _flat(_p_pos(p) - _pos()) <= Tuning.ROT_BULB_BURST_RADIUS:
			var dmg := FloorHazard.damage_for(p, Tuning.ROT_BULB_SHARE * FloorHazard.share_mult(mode, OverloadLadder.of(self)), Enums.Element.DARK)
			p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false,
				"telegraphed": true, "hazard": true})
	walls_rotted = 0
	if is_inside_tree():
		for w in get_tree().get_nodes_in_group("vine_walls"):
			if w is VineWall and _flat(w.global_position - _pos()) <= Tuning.ROT_BULB_REACH:
				w.rot()
				walls_rotted += 1
	_paint()
	burst_done.emit(self)


## Whole again at once (a fight's room starts over, BriarBed).
func restore() -> void:
	state = State.READY
	_ring.visible = false
	_paint()


static func _p_pos(p: Node3D) -> Vector3:
	return p.global_position if p.is_inside_tree() else p.position


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


func _paint() -> void:
	var m := StandardMaterial3D.new()
	match state:
		State.READY:
			m.albedo_color = Color(0.5, 0.2, 0.45)
		State.FUSE:
			m.albedo_color = Color(0.85, 0.3, 0.3)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.25, 0.2)
		State.SPENT:
			m.albedo_color = Color(0.25, 0.2, 0.22)
	_skin.material_override = m
	_label.visible = state == State.READY
	_bulb.scale = Vector3.ONE * (0.55 if state == State.SPENT else 1.0)
