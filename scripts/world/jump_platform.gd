class_name JumpPlatform
extends AnimatableBody3D
## One platform of a jump course (step 124; GDD 09 Jump courses). Built in code like FloorHazard
## (TileLayout is flat) and driven by advance(delta) from _physics_process, so tests and the gallery
## can step or freeze it. The node's position is the middle of the platform's top face.
##   STATIC   - a mossy stone pad (also the course's start, end and high ledges).
##   SINKING  - a fungus pad that wobbles when you land, dips into the pool SINK_DELAY s later and
##              rises again SINK_UNDER s after it went under.
##   LOG      - a floating log that drifts between two ends (pausing LOG_PAUSE s at each) and carries
##              you (move_and_slide adds the platform's motion).
##   CRUMBLE  - a dry fungus cap that cracks when you land, gives way CRUMBLE_DELAY s later and grows
##              back CRUMBLE_REGROW s after that, once nobody stands where it grows.
##   VENT     - a stone pad round a spore vent: stand on it and it hisses (the warning, VENT_WARN s)
##              then puffs you Tuning.VENT_LIFT m straight up, onto a higher ledge. stop_vent() kills it
##              for good (a valve that shuts the spores off; Blightroot Hollow's Rot Shaft).
## Any kind can start under the pool (`raised = false` before it enters the tree): not there, not solid,
## until rise() lifts it (root pads a valve or bloom plates bring up).
## Moves happen on physics ticks; the project's physics interpolation smooths the meshes.

enum Kind { STATIC, SINKING, LOG, CRUMBLE, VENT }

const SINK_DELAY := 1.2
const SINK_UNDER := 3.0
const SINK_DEPTH := 1.4
const SINK_SPEED := 1.8
const LOG_SPEED := 1.5
const LOG_PAUSE := 2.0
const CRUMBLE_DELAY := 0.8
const CRUMBLE_REGROW := 4.0
const VENT_WARN := 0.7
const VENT_REARM := 1.6
## How close above the top a body's feet must be to count as standing on it.
const STAND_TOLERANCE := 0.35

const STONE := Color(0.42, 0.44, 0.4)
const MOSS := Color(0.4, 0.43, 0.34)     # stone with a little moss: never grass green
const RIM := Color(0.78, 0.8, 0.68)
const FUNGUS := Color(0.58, 0.46, 0.62)
const CAP := Color(0.72, 0.6, 0.42)
const WOOD := Color(0.36, 0.25, 0.16)
const SPORE := Color(0.7, 0.95, 0.4)

var kind: Kind = Kind.STATIC
var size := Vector3(2.4, 0.5, 2.4)     # footprint x, z and the visible depth below the top
var pillar := 1.0                      # how far the pillar runs down under the top (into the pool)
## "" (default): stone slabs. "fen" (Gloamfen, step 142): static and sinking platforms are lily pads
## on a root stalk (sinking ones wilted and torn at the edge: a shape cue, not only colour). The
## collision box is the same either way.
var skin := ""
var end_b := Vector3.ZERO              # LOG: the second end (the node starts at the first)
var state := "idle"
var lifts := 0                         # VENT: times it threw someone (tests, the gallery bot)
var active := true                     # VENT: false once stop_vent() shut it off
var raised := true                     # false: under the pool until rise()
var sinking := false                   # sink() is shaking the pad before it drops
var _t := 0.0                          # time in the current state
var _home := Vector3.ZERO              # the top's resting position (first end for a log)
var _log_s := 0.0                      # LOG: 0 at the first end .. 1 at the second
var _log_dir := 1.0
var _log_pause := 0.0
var _who = null                        # tests: the bodies to check instead of the "players" group
var _mesh_root: Node3D
var _shape: CollisionShape3D
var _cracks: MeshInstance3D
var _puff: MeshInstance3D


static func make(p_kind: Kind, at: Vector3, p_size: Vector2 = Vector2(2.4, 2.4), p_pillar: float = 1.0) -> JumpPlatform:
	var j := JumpPlatform.new()
	j.kind = p_kind
	j.size = Vector3(p_size.x, 0.5, p_size.y)
	j.pillar = p_pillar
	j.position = at
	j._home = at
	return j


## A log drifting from `a` to `b` (both are the middle of its top face).
static func make_log(a: Vector3, b: Vector3, p_size: Vector2 = Vector2(2.2, 2.4)) -> JumpPlatform:
	var j := make(Kind.LOG, a, p_size, 0.0)
	j.end_b = b
	return j


func _ready() -> void:
	sync_to_physics = true
	_home = position
	add_to_group("jump_platforms")
	_build()
	if not raised:
		_sink_out_of_sight()


func _physics_process(delta: float) -> void:
	advance(delta)


## The top face's footprint in world XZ (x0, z0, x1, z1) at the platform's current spot.
func footprint() -> Rect2:
	var p := global_position if is_inside_tree() else position
	return Rect2(p.x - size.x * 0.5, p.z - size.z * 0.5, size.x, size.z)


## The top's height right now.
func top_y() -> float:
	return (global_position if is_inside_tree() else position).y


## True while the platform can be stood on (a crumbled cap and a sunk pad cannot).
func solid() -> bool:
	if not raised:
		return false
	return not (state == "broken" or (kind == Kind.SINKING and state == "under"))


## True if `p` (feet position) is on this top.
func holds(p: Vector3) -> bool:
	if not solid():
		return false
	var r := footprint().grow(0.25)
	return r.has_point(Vector2(p.x, p.z)) and p.y > top_y() - 0.15 and p.y < top_y() + STAND_TOLERANCE


func _riders() -> Array:
	var out := []
	var pool: Array = _who if _who != null else \
		(get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	for b in pool:
		if b is PlayerController and not b.is_dead() and b.is_on_floor() and holds(b.global_position):
			out.append(b)
		elif b is Node3D and not (b is PlayerController) and holds(b.global_position if b.is_inside_tree() else b.position):
			out.append(b)   # tests stand plain nodes on it
	return out


## Anyone in the space the platform fills (a cap does not grow back into a body).
func occupied() -> bool:
	var pool: Array = _who if _who != null else \
		(get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	var home := _home
	if is_inside_tree() and get_parent() is Node3D:
		home = (get_parent() as Node3D).global_transform * _home
	var r := Rect2(home.x - size.x * 0.5, home.z - size.z * 0.5, size.x, size.z).grow(0.4)
	for b in pool:
		var p: Vector3 = b.global_position if b.is_inside_tree() else b.position
		if r.has_point(Vector2(p.x, p.z)) and p.y > home.y - 2.0 and p.y < home.y + 2.0:
			return true
	return false


## Moves the platform's clock on (and the platform with it).
func advance(delta: float) -> void:
	if not raised:
		return
	_t += delta
	match kind:
		Kind.SINKING:
			_advance_sinking(delta)
		Kind.LOG:
			_advance_log(delta)
		Kind.CRUMBLE:
			_advance_crumble()
		Kind.VENT:
			_advance_vent()
	if _mesh_root and is_inside_tree():
		_animate()


func _set_state(s: String) -> void:
	state = s
	_t = 0.0


func _advance_sinking(delta: float) -> void:
	match state:
		"idle":
			if not _riders().is_empty():
				_set_state("wobble")
				_sound("toxic_bubble", -8.0, 1.3)
		"wobble":
			if _t >= SINK_DELAY:
				_set_state("sinking")
		"sinking":
			_move_to(Vector3(_home.x, move_toward(_pos().y, _home.y - SINK_DEPTH, SINK_SPEED * delta), _home.z))
			if _pos().y <= _home.y - SINK_DEPTH + 0.001:
				_set_state("under")
		"under":
			if _t >= SINK_UNDER:
				_set_state("rising")
		"rising":
			_move_to(Vector3(_home.x, move_toward(_pos().y, _home.y, SINK_SPEED * delta), _home.z))
			if _pos().y >= _home.y - 0.001:
				_set_state("idle")


func _advance_log(delta: float) -> void:
	state = "pause" if _log_pause > 0.0 else "drift"
	if _log_pause > 0.0:
		_log_pause -= delta
		return
	var span := maxf(_home.distance_to(end_b), 0.01)
	_log_s = clampf(_log_s + _log_dir * LOG_SPEED / span * delta * 1.25, 0.0, 1.0)
	if _log_s <= 0.0 or _log_s >= 1.0:
		_log_dir = -_log_dir
		_log_pause = LOG_PAUSE
	_move_to(_home.lerp(end_b, smoothstep(0.0, 1.0, _log_s)))


## LOG: true while it rests at end 0 (the first) or 1 (the second), with at least `left` s to go.
func resting_at(end: int, left: float = 0.4) -> bool:
	if kind != Kind.LOG:
		return true
	return _log_pause >= left and (_log_s <= 0.0 if end == 0 else _log_s >= 1.0)


## LOG: about how long until it rests at `end` (0 if it is resting there now; long if it is
## heading the other way). The bot times the jump onto a sinking pad before a log with it.
func time_to_rest(end: int) -> float:
	if kind != Kind.LOG or resting_at(end, 0.0):
		return 0.0
	var toward := _log_dir < 0.0 if end == 0 else _log_dir > 0.0
	if not toward or _log_pause > 0.0:
		return 99.0
	var left := _log_s if end == 0 else 1.0 - _log_s
	return left * maxf(_home.distance_to(end_b), 0.01) / (LOG_SPEED * 1.25)


func _advance_crumble() -> void:
	match state:
		"idle":
			if not _riders().is_empty():
				_set_state("cracking")
				_sound("urn_smash", -14.0, 0.6)
		"cracking":
			if _t >= CRUMBLE_DELAY:
				_set_state("broken")
				_set_solid(false)
				_sound("urn_smash", -6.0, 0.5)
		"broken":
			if _t >= CRUMBLE_REGROW and not occupied():
				_set_state("idle")
				_set_solid(true)


func _advance_vent() -> void:
	match state:
		"idle":
			if active and not _riders().is_empty():
				_set_state("hiss")
				_sound("spore_hiss", -6.0, 0.8)
		"hiss":
			if _t >= VENT_WARN:
				var vy := MoveFeel.launch_speed_for(Tuning.VENT_LIFT)
				for p in _riders():
					if p.has_method("launch"):
						p.launch(vy)
					lifts += 1
				_set_state("puff")
				_sound("geyser_burst", -8.0, 1.3)
		"puff":
			if _t >= VENT_REARM:
				_set_state("idle")


## Shuts a vent off for good: it never hisses or lifts again.
func stop_vent() -> void:
	active = false
	if kind == Kind.VENT:
		_set_state("idle")
		if _puff:
			(_puff.material_override as StandardMaterial3D).albedo_color.a = 0.0


## Brings a pad up out of the pool (`silent`: at once, for a restored save or a test).
func rise(silent: bool = false) -> void:
	if raised:
		return
	raised = true
	_set_state("idle")
	if not is_inside_tree():
		position = _home
		return
	visible = true
	_set_solid(true)
	if silent:
		position = _home
		return
	_sound("toxic_bubble", -4.0, 0.7)
	create_tween().tween_property(self, "position", _home, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Takes a pad back under the pool: it shakes for `warn` s (the cue to hop off, a shape cue and not
## only colour), then drops out of sight and stops being solid (the Matriarch's flood shifts its pads).
func sink(warn: float = 1.2) -> void:
	if not raised or sinking:
		return
	sinking = true
	if not is_inside_tree():
		raised = false
		sinking = false
		return
	_sound("toxic_bubble", -4.0, 0.9)
	var tw := create_tween()
	tw.tween_method(func(t: float):
		if _mesh_root:
			_mesh_root.rotation = Vector3(sin(t * 38.0) * 0.07, 0.0, cos(t * 31.0) * 0.07) * minf(t / warn * 2.0, 1.0),
		0.0, warn, warn)
	tw.tween_callback(func():
		raised = false
		sinking = false
		_set_solid(false)
		if _mesh_root:
			_mesh_root.rotation = Vector3.ZERO)
	tw.tween_property(self, "position", _home - Vector3(0, size.y + pillar + 0.6, 0), 0.6)
	tw.tween_callback(func(): visible = false)


func _sink_out_of_sight() -> void:
	position = _home - Vector3(0, size.y + pillar + 0.6, 0)
	visible = false
	_set_solid(false)


## Local position (the platform is a child of its course; _home and end_b are local too).
func _pos() -> Vector3:
	return position


func _move_to(p: Vector3) -> void:
	position = p


func _set_solid(on: bool) -> void:
	if _shape:
		_shape.set_deferred("disabled", not on)


func _sound(sound: String, db: float, pitch: float = 1.0) -> void:
	if is_inside_tree():
		Sfx.play(sound, global_position + Vector3(0, 0.3, 0), db, pitch)


# --- Looks ---------------------------------------------------------------------------------------

func _build() -> void:
	var depth := size.y + pillar
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, depth, size.z)
	_shape.shape = box
	_shape.position.y = -depth * 0.5
	add_child(_shape)
	_mesh_root = Node3D.new()
	add_child(_mesh_root)
	if skin == "fen" and kind in [Kind.STATIC, Kind.SINKING]:
		_build_pad(depth)
		return
	if skin == "fen" and kind in [Kind.CRUMBLE, Kind.VENT]:
		_build_cap(depth)
		return
	var body_col := STONE
	var top_col := MOSS
	match kind:
		Kind.SINKING:
			body_col = FUNGUS.darkened(0.35)
			top_col = FUNGUS
		Kind.LOG:
			body_col = WOOD
			top_col = WOOD.lightened(0.15)
		Kind.CRUMBLE:
			body_col = CAP.darkened(0.4)
			top_col = CAP
	if kind == Kind.LOG:
		# A log lying along Z (across a course that runs along X), squashed so its top reads flat.
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = size.x * 0.5
		log_mesh.bottom_radius = size.x * 0.5
		log_mesh.height = size.z
		var m := _part(log_mesh, EnvMaterials.bark(WOOD))
		m.rotation.x = PI / 2
		m.scale = Vector3(1.0, 1.0, 0.4)
		m.position.y = -size.x * 0.5 * 0.4 - 0.02
	else:
		var col := BoxMesh.new()
		col.size = Vector3(size.x * 0.92, depth, size.z * 0.92)
		_part(col, EnvMaterials.flat(body_col)).position.y = -depth * 0.5 - 0.02
	# The top: a slab a little wider than the body, and a lighter rim so the edge reads from above.
	var top := BoxMesh.new()
	top.size = Vector3(size.x, 0.12, size.z)
	_part(top, EnvMaterials.flat(top_col)).position.y = -0.06
	var rim_w := 0.12
	for side in 4:
		var rim := BoxMesh.new()
		var along_x := side < 2
		rim.size = Vector3(size.x if along_x else rim_w, 0.06, rim_w if along_x else size.z)
		var r := _part(rim, EnvMaterials.flat(RIM))
		r.position = Vector3(0.0 if along_x else (size.x - rim_w) * 0.5 * (1 if side == 2 else -1), 0.01,
				(size.z - rim_w) * 0.5 * (1 if side == 0 else -1) if along_x else 0.0)
	if kind == Kind.CRUMBLE:
		_cracks = _part(_disc(minf(size.x, size.z) * 0.42), EnvMaterials.flat(Color(0.2, 0.14, 0.1)))
		_cracks.position.y = 0.012
		_cracks.visible = false
	if kind == Kind.VENT:
		var hole := _part(_disc(0.45), EnvMaterials.flat(Color(0.12, 0.14, 0.08), SPORE, 0.6))
		hole.position.y = 0.015
		var puff := SphereMesh.new()
		puff.radius = 0.7
		puff.height = 2.6
		var pm := StandardMaterial3D.new()
		pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.albedo_color = Color(SPORE, 0.0)
		_puff = _part(puff, pm)
		_puff.position.y = 1.2
		_puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A lily pad (fen skin): a rounded-square pad (a superellipse, so it covers the collider's square
## footprint to within a hand at the corners) with a notch, a raised pale rim and a dark underside,
## on a bark stalk down into the pool; a bud on some. Sinking pads are wilted: yellowed, torn edge,
## drooping rim.
const PAD := Color(0.26, 0.36, 0.16)
const PAD_RIM := Color(0.46, 0.54, 0.26)
const PAD_WILT := Color(0.44, 0.38, 0.18)
const PAD_WILT_RIM := Color(0.56, 0.46, 0.22)
static var _pad_mat: StandardMaterial3D


func _build_pad(depth: float) -> void:
	var wilted := kind == Kind.SINKING
	var stalk := CylinderMesh.new()
	var s := minf(size.x, size.z)
	stalk.top_radius = s * (0.16 if pillar <= 1.0 else 0.36)
	stalk.bottom_radius = s * (0.2 if pillar <= 1.0 else 0.44)
	stalk.height = depth
	stalk.radial_segments = 7
	_part(stalk, EnvMaterials.bark(Color(0.2, 0.18, 0.12))).position.y = -depth * 0.5 - 0.05
	_part(pad_mesh(Vector2(size.x, size.z), wilted, hash(Vector2i(int(position.x * 10), int(position.z * 10)))), pad_material())
	if not wilted and hash(Vector2i(int(position.x), int(position.z))) % 3 == 0:
		var bud := SphereMesh.new()
		bud.radius = 0.13
		bud.height = 0.34
		_part(bud, EnvMaterials.flat(Color(0.62, 0.5, 0.78))).position = Vector3(size.x * 0.28, 0.12, -size.z * 0.22)


## A lily pad mesh `sz` across (vertex coloured; draw it with pad_material()). Also the Matriarch's
## arena islands (step 188).
static func pad_mesh(sz: Vector2, wilted: bool, seed: int, power := 4.0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := 28
	var hx := sz.x * 0.5 * 1.04
	var hz := sz.y * 0.5 * 1.04
	var notch_at := rng.randi() % n
	var top := PAD_WILT if wilted else PAD
	var rim := PAD_WILT_RIM if wilted else PAD_RIM
	var under := top.darkened(0.55)
	var outer: Array[Vector3] = []
	var inner: Array[Vector3] = []
	for i in n:
		var a := TAU * i / n
		var ca := cos(a)
		var sa := sin(a)
		var k := 1.0 / pow(pow(absf(ca), power) + pow(absf(sa), power), 1.0 / power)   # superellipse (n = 4: covers a square)
		var r := 1.0
		if i == notch_at or i == (notch_at + 1) % n:
			r = 0.72   # the slit
		elif wilted and i % 3 != 0:
			r = rng.randf_range(0.86, 0.97)   # torn edge
		var drop := -0.07 if wilted else 0.05
		outer.append(Vector3(ca * k * hx * r, drop, sa * k * hz * r))
		inner.append(Vector3(ca * k * hx * r * 0.86, 0.0, sa * k * hz * r * 0.86))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := Vector3(0, -0.01, 0)
	for i in n:
		var j := (i + 1) % n
		for v in [[centre, top], [inner[j], top], [inner[i], top]]:   # top face
			st.set_color(v[1])
			st.add_vertex(v[0])
		for v in [[inner[i], top], [inner[j], top], [outer[j], rim], [inner[i], top], [outer[j], rim], [outer[i], rim]]:
			st.set_color(v[1])
			st.add_vertex(v[0])
		var b := Vector3(0, -0.12, 0)
		for v in [[b, under], [outer[i] - Vector3(0, 0.1, 0), under], [outer[j] - Vector3(0, 0.1, 0), under],
				[outer[i] - Vector3(0, 0.1, 0), under], [outer[i], rim.darkened(0.3)], [outer[j], rim.darkened(0.3)],
				[outer[i] - Vector3(0, 0.1, 0), under], [outer[j], rim.darkened(0.3)], [outer[j] - Vector3(0, 0.1, 0), under]]:
			st.set_color(v[1])
			st.add_vertex(v[0])
	st.generate_normals()
	return st.commit()


## A fungus cap (fen skin, step 180): CRUMBLE is a dry ochre toadstool with pale spots and a
## drooping lip over cream gills on a pale stem; VENT a low violet-grey puffball cap with the spore
## hole in its crown. The crown is nearly flat at the collider's top (y 0) and the superellipse
## footprint covers the collider's square, as the lily pads do. Cues kept: the crack disc, the hole, the puff.
const CAP_TOP := Color(0.4, 0.19, 0.09)
const CAP_RIM := Color(0.66, 0.5, 0.3)
const CAP_GILL := Color(0.55, 0.48, 0.36)
const VENT_TOP := Color(0.36, 0.3, 0.38)
const VENT_RIM := Color(0.5, 0.44, 0.48)


func _build_cap(depth: float) -> void:
	var vent := kind == Kind.VENT
	var s := minf(size.x, size.z)
	var stem := CylinderMesh.new()
	stem.top_radius = s * (0.3 if vent else 0.2)
	stem.bottom_radius = s * (0.36 if vent else 0.26)
	stem.height = depth
	stem.radial_segments = 9
	_part(stem, EnvMaterials.flat(Color(0.58, 0.54, 0.44) if not vent else Color(0.34, 0.3, 0.32))).position.y = -depth * 0.5 - 0.1
	_part(_cap_mesh(vent, hash(Vector2i(int(position.x * 10), int(position.z * 10)))), pad_material())
	if vent:
		var hole := _part(_disc(0.45), EnvMaterials.flat(Color(0.12, 0.14, 0.08), SPORE, 0.6))
		hole.position.y = 0.035
		var puff := SphereMesh.new()
		puff.radius = 0.7
		puff.height = 2.6
		var pm := StandardMaterial3D.new()
		pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.albedo_color = Color(SPORE, 0.0)
		_puff = _part(puff, pm)
		_puff.position.y = 1.2
		_puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		_cracks = _part(_disc(s * 0.42), EnvMaterials.flat(Color(0.2, 0.14, 0.1)))
		_cracks.position.y = 0.04
		_cracks.visible = false


func _cap_mesh(vent: bool, seed: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := 28
	var hx := size.x * 0.5 * 1.06
	var hz := size.z * 0.5 * 1.06
	var top := VENT_TOP if vent else CAP_TOP
	var rim := VENT_RIM if vent else CAP_RIM
	# Rings out from the crown: [radius share, height]; the last two fold under (lip, then gills).
	var rings := [[0.0, 0.035], [0.35, 0.03], [0.65, 0.0], [0.88, -0.06], [1.0, -0.17], [0.95, -0.27], [0.3, -0.33]]
	var spots := {}
	if not vent:
		for i in 7:
			spots[Vector2i(rng.randi_range(1, 3), rng.randi() % n)] = true
	var pts := []
	var cols := []
	for ri in rings.size():
		var ring: Array[Vector3] = []
		var rc: Array[Color] = []
		for i in n:
			var a := TAU * i / n
			var ca := cos(a)
			var sa := sin(a)
			var k := 1.0 / pow(pow(absf(ca), 4.0) + pow(absf(sa), 4.0), 0.25)
			var r: float = rings[ri][0] * (1.0 + (rng.randf_range(-0.03, 0.03) if ri >= 3 else 0.0))
			ring.append(Vector3(ca * k * hx * r, rings[ri][1], sa * k * hz * r))
			var c: Color = top.lerp(rim, clampf(float(ri - 1) / 3.0, 0.0, 1.0))
			if ri >= 5:
				c = CAP_GILL.darkened(0.25 if ri == 6 else 0.0) if not vent else VENT_TOP.darkened(0.45)
			if spots.has(Vector2i(ri, i)):
				c = Color(0.82, 0.76, 0.6)
			rc.append(c)
		pts.append(ring)
		cols.append(rc)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ri in rings.size() - 1:
		for i in n:
			var j := (i + 1) % n
			for v in [[ri, i], [ri + 1, j], [ri + 1, i], [ri, i], [ri, j], [ri + 1, j]]:
				st.set_color(cols[v[0]][v[1]])
				st.add_vertex(pts[v[0]][v[1]])
	st.generate_normals()
	return st.commit()


static func pad_material() -> StandardMaterial3D:
	if _pad_mat == null:
		_pad_mat = StandardMaterial3D.new()
		_pad_mat.vertex_color_use_as_albedo = true
		_pad_mat.vertex_color_is_srgb = true
		_pad_mat.roughness = 0.75
		_pad_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _pad_mat


func _part(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	_mesh_root.add_child(m)
	return m


func _disc(r: float) -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 0.02
	return c


func _animate() -> void:
	_mesh_root.position = Vector3.ZERO
	_mesh_root.visible = true
	_mesh_root.scale = Vector3.ONE
	match kind:
		Kind.SINKING:
			if state == "wobble":
				_mesh_root.position.y = sin(_t * 26.0) * 0.04
		Kind.CRUMBLE:
			_cracks.visible = state == "cracking"
			if state == "cracking":
				_mesh_root.position.x = sin(_t * 60.0) * 0.03 * (_t / CRUMBLE_DELAY)
			elif state == "broken":
				var grow := clampf((_t - (CRUMBLE_REGROW - 0.6)) / 0.6, 0.0, 1.0)
				_mesh_root.visible = grow > 0.0
				_mesh_root.scale = Vector3.ONE * maxf(grow, 0.01)
		Kind.VENT:
			var a := 0.0
			if state == "hiss":
				a = 0.15 + 0.2 * (_t / VENT_WARN)
				_puff.scale = Vector3.ONE * (0.4 + 0.3 * _t / VENT_WARN)
			elif state == "puff":
				a = maxf(0.0, 0.55 * (1.0 - _t / 0.8))
				_puff.scale = Vector3.ONE * (0.7 + _t)
			(_puff.material_override as StandardMaterial3D).albedo_color.a = a
