class_name PrismRelay
extends Node3D
## A prism relay (step 227, plan row R3-09; PLAN-region3 Puzzles 1). A laser emitter, rotating prisms and a receiver.
## Any blow (melee, a round, a spell) turns a prism a quarter turn (ShotBreak, like a rot bulb). The beam leaves the emitter
## along `dir`, bends at each prism it meets into that prism's facing, and opens the receiver's gates when it arrives.
## The beam is a live laser (LaserHazard gates: warned, then hurts; Lasers never hurt enemies), so turning prisms changes where
## you can walk. Solved stays solved for the trip (`save_id` writes `PuzzleSave` when the field hands it a `store`).
signal solved(relay: PrismRelay)
signal turned(relay: PrismRelay)

const REACH := 60.0                # the longest a beam runs
const ARRIVE := 1.2                # how close to the axis a prism or the receiver must sit to catch the beam
const DIRS := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]   # 0 N, 1 E, 2 S, 3 W

var emitter := Vector3.ZERO
var emit_dir := 1
var receiver := Vector3.ZERO
var prism_at: Array[Vector3] = []
var facings: Array[int] = []
var opens: Array = []              # PuzzleGates the receiver opens
var tag: StringName = &"beam"
var save_id: StringName = &""
var save_key := ""
var store: Dictionary = {}
var mode: Enums.Mode = Enums.Mode.NORMAL
var is_solved := false
var turns := 0
var _prisms: Array = []
var _beams: Array = []
var _recv_mat: StandardMaterial3D


## The beam path. Pure: returns {"segments": [[a, b], ...], "hit": bool, "bends": int}.
static func trace(from: Vector3, dir_i: int, prisms: Array, facing: Array, target: Vector3) -> Dictionary:
	var segs: Array = []
	var pos := from
	var d: int = dir_i
	var used := {}
	var bends := 0
	for _step in prisms.size() + 2:
		var dv: Vector3 = DIRS[d]
		var best_t := REACH
		var best_kind := ""
		var best_i := -1
		var tt := _along(pos, dv, target)
		if tt > 0.01 and tt < best_t:
			best_t = tt
			best_kind = "receiver"
		for i in prisms.size():
			if used.has(i):
				continue
			var t := _along(pos, dv, prisms[i])
			if t > 0.01 and t < best_t:
				best_t = t
				best_kind = "prism"
				best_i = i
		var end := pos + dv * best_t
		segs.append([pos, end])
		if best_kind == "receiver":
			return {"segments": segs, "hit": true, "bends": bends}
		if best_kind != "prism":
			return {"segments": segs, "hit": false, "bends": bends}
		used[best_i] = true
		pos = prisms[best_i]
		d = int(facing[best_i]) % 4
		bends += 1
	return {"segments": segs, "hit": false, "bends": bends}


## How far along `dv` from `pos` the point `q` lies, or -1 when it is off the axis by more than ARRIVE.
static func _along(pos: Vector3, dv: Vector3, q: Vector3) -> float:
	var rel := Vector3(q.x - pos.x, 0, q.z - pos.z)
	var t := rel.dot(dv)
	var off := (rel - dv * t).length()
	return t if off <= ARRIVE and t > 0.0 else -1.0


func _ready() -> void:
	LevelGeometry.box(self, emitter - position + Vector3(0, 0.7, 0), Vector3(0.9, 1.4, 0.9), Color(0.3, 0.36, 0.34))
	Interactable.label(self, "Emitter", Color(1.0, 0.6, 0.45), 2.3, 34).position = emitter - position + Vector3(0, 2.3, 0)
	var rm := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.2, 1.2, 0.5)
	rm.mesh = bm
	rm.position = receiver - position + Vector3(0, 1.1, 0)
	_recv_mat = StandardMaterial3D.new()
	_recv_mat.emission_enabled = true
	rm.material_override = _recv_mat
	add_child(rm)
	Interactable.label(self, "Receiver", Color(0.7, 0.95, 0.9), 2.5, 34).position = receiver - position + Vector3(0, 2.4, 0)
	for i in prism_at.size():
		var p := Prism.new()
		p.owner_relay = self
		p.index = i
		p.position = prism_at[i] - position
		add_child(p)
		_prisms.append(p)
	if save_key != "" and PuzzleSave.is_solved(store, save_key):
		is_solved = true
		for g in opens:
			g.open_now()
	rebuild()


## Turns prism `i` a quarter turn (a blow) and redraws the beam.
func turn_prism(i: int) -> void:
	facings[i] = (facings[i] + 1) % 4
	turns += 1
	turned.emit(self)
	rebuild()


## The current trace, and its beam lasers rebuilt to match.
func rebuild() -> void:
	for b in _beams:
		if is_instance_valid(b):
			b.queue_free()
	_beams.clear()
	var r := trace(emitter, emit_dir, prism_at, facings, receiver)
	for seg in r.segments:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var length := Vector2(b.x - a.x, b.z - a.z).length()
		if length < 0.5:
			continue
		var h := LaserHazard.gate(a, atan2(b.z - a.z, b.x - a.x), length, 0.0, mode)
		h.tag = tag
		h.active = not is_solved   # once the receiver has it, the beam goes safe
		add_child(h)
		h.position = Vector3(a.x - position.x, 0, a.z - position.z)
		_beams.append(h)
	for i in _prisms.size():
		(_prisms[i] as Prism).paint(facings[i])
	var hit: bool = r.hit
	if hit and not is_solved:
		is_solved = true
		PuzzleSave.mark(store, save_key)
		for g in opens:
			g.open()
		if is_inside_tree():
			LaserHazard.set_group_active(get_tree(), tag, false)
		solved.emit(self)
	_recv_mat.albedo_color = Color(0.2, 0.4, 0.7) if is_solved else Color(0.4, 0.3, 0.2)
	_recv_mat.emission = Color(0.35, 0.65, 1.0) if is_solved else Color(1.0, 0.6, 0.3)
	_recv_mat.emission_energy_multiplier = 1.8 if is_solved else 0.6


class Prism extends Node3D:
	var owner_relay: PrismRelay
	var index := 0
	var _arrow: MeshInstance3D

	func _ready() -> void:
		add_to_group("breakables")
		add_to_group(ShotBreak.GROUP)
		LevelGeometry.box(self, Vector3(0, 0.5, 0), Vector3(0.8, 1.0, 0.8), Color(0.32, 0.38, 0.36))
		var gem := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.4
		sm.height = 0.8
		gem.mesh = sm
		gem.position.y = 1.4
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.6, 0.9, 0.95, 0.8)
		m.emission_enabled = true
		m.emission = Color(0.5, 0.9, 0.9)
		gem.material_override = m
		add_child(gem)
		_arrow = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.12, 0.9)
		_arrow.mesh = bm
		_arrow.position = Vector3(0, 1.4, 0)
		_arrow.material_override = m
		add_child(_arrow)
		Interactable.label(self, "Prism\nStrike it to turn the beam", Color(0.7, 0.95, 0.9), 2.5, 34)

	func paint(facing: int) -> void:
		if _arrow != null:
			_arrow.rotation.y = -facing * PI * 0.5
			_arrow.position = Vector3(0, 1.4, 0) + PrismRelay.DIRS[facing] * 0.55

	func _pos() -> Vector3:
		return global_position if is_inside_tree() else position

	func surface_distance(p: Vector3) -> float:
		var d := p - _pos()
		return maxf(Vector2(d.x, d.z).length() - 0.5, 0.0)

	func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
		var c := _pos()
		var seg := Vector2(to.x - from.x, to.z - from.z)
		var rel := Vector2(c.x - from.x, c.z - from.z)
		var t := clampf(rel.dot(seg) / maxf(seg.length_squared(), 0.0001), 0.0, 1.0)
		var y := lerpf(from.y, to.y, t) - c.y
		return (rel - seg * t).length() <= 0.5 + pad and y > -0.3 and y < 2.0

	func strike() -> bool:
		if owner_relay != null:
			owner_relay.turn_prism(index)
		Sfx.play("valve_turn", _pos(), -6.0)
		return false
