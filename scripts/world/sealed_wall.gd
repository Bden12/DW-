class_name SealedWall
extends Node3D
## Step 264 (GDD 09 "Hidden-room events", HR-0): the plain wall across a sealed room's mouth (map
## glyph TileLayout.SEALED). Built from the dungeon's own wall stone with no cracks, no hint and no
## place in "breakables" or ShotBreak.GROUP, so blows never open it and nothing gives it away. Only
## the room's event opens it: `begin_open()` plays the tell (a rumble, dust from the seams, a thin
## crack of light down the middle, about Tuning.SEALED_TELL seconds; not red: it doesn't hurt), then
## the wall crumbles and `opened` fires. Timed in `advance(delta)` so tests step it by hand.

signal opened(wall: SealedWall)

## x across the doorway, y height, z thickness.
var size := Vector3(TileLayout.CELL + 0.2, LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK)
var wall_material: Material
## The light that leaks through the crack (the dungeon's vein colour, else warm torchlight).
var light_color := Color(1.0, 0.86, 0.6)
## sealed -> opening (the tell) -> open
var state := &"sealed"
var tell_left := 0.0
var _body: StaticBody3D
var _crack: MeshInstance3D
var _dust: Array[GPUParticles3D] = []


func _ready() -> void:
	_body = LevelGeometry.box(self, Vector3(0, size.y * 0.5, 0), size, LevelGeometry.WALL_COLOR, wall_material)


func is_open() -> bool:
	return state == &"open"


## Starts the tell; the wall falls when it runs out. Once only.
func begin_open() -> void:
	if state != &"sealed":
		return
	state = &"opening"
	tell_left = Tuning.SEALED_TELL
	if not is_inside_tree():
		return
	Sfx.play("burrow_rumble", global_position + Vector3(0, 1.0, 0), -2.0)
	# A hairline of light down the middle, widening as the tell runs.
	_crack = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, size.y * 0.8, size.z + 0.04)
	_crack.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = light_color
	_crack.material_override = m
	_crack.position = Vector3(0, size.y * 0.45, 0)
	add_child(_crack)
	for x in [-1.6, 0.0, 1.6]:
		for side in [-1.0, 1.0]:
			var d := GroundFx.dust(1.2)
			d.amount = 6
			d.one_shot = false
			d.explosiveness = 0.2
			d.position = Vector3(x, size.y * 0.75, side * (size.z * 0.5 + 0.1))
			add_child(d)
			d.emitting = true
			_dust.append(d)


func _process(delta: float) -> void:
	advance(delta)


## The clock: shakes and widens the crack through the tell, then crumbles.
func advance(delta: float) -> void:
	if state != &"opening":
		return
	tell_left -= delta
	var k := 1.0 - clampf(tell_left / Tuning.SEALED_TELL, 0.0, 1.0)
	if _crack:
		_crack.scale.x = 1.0 + 5.0 * k
	if _body:
		_body.position.x = sin(Time.get_ticks_msec() * 0.06) * 0.04 * k
	if tell_left <= 0.0:
		_crumble()


func _crumble() -> void:
	state = &"open"
	for ch in get_children():
		if ch is MeshInstance3D or ch is StaticBody3D:
			ch.queue_free()
	_crack = null
	_body = null
	if is_inside_tree():
		Sfx.play("rise_crack", global_position + Vector3(0, 1.0, 0), 0.0)
		for d in _dust:
			d.one_shot = true
			d.amount = 10
			d.restart()
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.28, 0.24)
		for i in 9:
			var r := MeshInstance3D.new()
			var bm := BoxMesh.new()
			var s := rng.randf_range(0.3, 0.6)
			bm.size = Vector3(s, s * 0.7, s)
			r.mesh = bm
			r.material_override = wall_material if wall_material else m
			r.position = Vector3(rng.randf_range(-2.0, 2.0), s * 0.35, rng.randf_range(-0.9, 0.9))
			r.rotation.y = rng.randf() * TAU
			add_child(r)
	opened.emit(self)
