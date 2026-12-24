class_name DungeonDoor
extends Interactable
## A way between a field and a dungeon (or back). Dungeons are places of their own, not the far
## end of the field: walk into the doorway (or press F / A by it) and the game asks whether you
## want to go through; only "yes" moves you. Like the return portal it arms only once nobody is
## standing in it, so saying "not yet", or arriving on top of it, never asks again until you
## step out and back in.
##
## The node stands where you stand to use it; the doorway itself (a swirling void in a stone
## frame, lit from within) is built `depth` m behind it, facing the node's +z.

## What the prompt names: "enter the Drowned Spire", "leave for Saltmere Flats".
@export var action_text := ""
@export var width := 4.6
@export var height := 5.6
@export var depth := 2.0
@export var frame_color := Color(0.36, 0.38, 0.42)
@export var glow_color := Color(0.4, 0.72, 1.0)
## Optional sign over the doorway.
@export var title := ""
@export var build_frame := true
## False when the surrounding architecture is modelled elsewhere (the Spire's gate front): only
## the void, its light and the rot are built.
@export var stone_frame := true
## 0 = a rectangular opening. Above 0, the opening is a pointed arch that springs at this fraction
## of `height` (the kit's gate: 8.0 / 12.7); the void and the rot are cut to that shape.
@export var arch_spring := 0.0
## Height of the title over the ground; below 0, over the frame.
@export var title_height := -1.0

## How far out from the void a title hanging inside the opening stands: past the rot and its
## bulbs, and past the half of the letters that leans back toward the camera.
const TITLE_OUT := 1.6

## While set, the way is shut (the Gate Siege, GDD 19): the doorway is smothered in rot and
## using it only says this.
var lock_text := ""
var _armed := false
var _veil: MeshInstance3D
var _glow: OmniLight3D
var _rot: MeshInstance3D


func _ready() -> void:
	talk_range = 2.2
	if build_frame:
		_build()


func _build() -> void:
	var back := Vector3(0, 0, -depth)
	var stone := EnvMaterials.flat(frame_color)
	if stone_frame:
		for s in [-1.0, 1.0]:
			LevelGeometry.box(self, back + Vector3((width * 0.5 + 0.45) * s, height * 0.5, 0), Vector3(0.9, height, 1.2),
				frame_color, stone)
		LevelGeometry.box(self, back + Vector3(0, height + 0.4, 0), Vector3(width + 1.8, 0.8, 1.4), frame_color, stone)
	# The opening: an animated void swirling back into the rock (void.gdshader), so it reads as
	# "a way somewhere else", not a wall or a painted panel.
	var veil := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(width, height)
	veil.mesh = q
	veil.material_override = EnvMaterials.void_portal(glow_color, width / height, arch_spring, 0.7 if arch_spring > 0.0 else 1.0)
	veil.position = back + Vector3(0, height * 0.5, 0.05)
	add_child(veil)
	_veil = veil
	var light := OmniLight3D.new()
	light.light_color = glow_color
	light.light_energy = 1.4
	light.omni_range = maxf(6.0, height * 0.8)
	light.position = back + Vector3(0, height * (0.35 if arch_spring > 0.0 else 0.6), 1.2)
	add_child(light)
	_glow = light
	# The Rotbloom's growth over the opening, shown while the way is shut.
	_rot = MeshInstance3D.new()
	if arch_spring > 0.0:
		_build_arch_rot(back)
	else:
		var rb := BoxMesh.new()
		rb.size = Vector3(width + 0.4, height + 0.2, 0.9)
		_rot.mesh = rb
		_rot.material_override = EnvMaterials.flat(Color(0.12, 0.17, 0.08))
		_rot.position = back + Vector3(0, height * 0.5, 0.5)
	add_child(_rot)
	set_lock(lock_text)
	if title != "":
		var h := height + 1.6 if title_height < 0.0 else title_height
		var out := TITLE_OUT if h < height else 0.0
		Interactable.label(self, title, Color(0.6, 0.85, 1.0), h, 56).position.z = back.z + out


## The half-width of the pointed arch at a height above the ground (the kit's curve: one minus
## t^1.6 of the half-width above the springing), or the plain half-width for a rectangle.
func arch_half_width(y: float) -> float:
	if arch_spring <= 0.0 or y <= height * arch_spring:
		return width * 0.5
	var t := (y - height * arch_spring) / (height * (1.0 - arch_spring))
	return width * 0.5 * maxf(0.0, 1.0 - pow(minf(t, 1.0), 1.6))


## The rot over an arched opening: an arch-shaped slab of dark growth, lumpy with bulbs, so the
## whole doorway reads as choked (and shows its shape).
func _build_arch_rot(back: Vector3) -> void:
	var pts := PackedVector2Array()
	var steps := 12
	for i in steps + 1:
		var y := lerpf(0.0, height, float(i) / steps)
		pts.append(Vector2(-(arch_half_width(y) + 0.15), y))
	for i in range(steps, -1, -1):
		var y := lerpf(0.0, height, float(i) / steps)
		pts.append(Vector2(arch_half_width(y) + 0.15, y))
	var tri := Geometry2D.triangulate_polygon(pts)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in tri:
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(Vector3(pts[i].x, pts[i].y, 0))
	_rot.mesh = st.commit()
	var rot_mat := EnvMaterials.flat(Color(0.12, 0.17, 0.08))
	_rot.material_override = rot_mat
	_rot.position = back + Vector3(0, 0, 0.5)
	# Bulbs and tendrils bulging out of it (fixed positions: no randomness at run time).
	var bulb := SphereMesh.new()
	bulb.radius = 0.5
	bulb.height = 1.0
	bulb.radial_segments = 8
	bulb.rings = 5
	var r := RandomNumberGenerator.new()
	r.seed = 76
	for i in 26:
		var y := r.randf_range(0.4, height - 1.2)
		var half := arch_half_width(y) - 0.3
		var m := MeshInstance3D.new()
		m.mesh = bulb
		m.material_override = rot_mat
		var k := r.randf_range(0.7, 1.7)
		m.scale = Vector3(k, k * r.randf_range(0.7, 1.4), k * 0.7)
		m.position = Vector3(r.randf_range(-half, half), y, r.randf_range(0.0, 0.3))
		_rot.add_child(m)


## Shuts the way with a reason (or opens it again with "").
func set_lock(text: String) -> void:
	lock_text = text
	if _veil:
		_veil.visible = text == ""
	if _glow:
		_glow.visible = text == ""
	if _rot:
		_rot.visible = text != ""


func interact(p: PlayerController) -> void:
	if lock_text != "":
		p.notify.emit(lock_text)
		return
	super.interact(p)


func prompt() -> String:
	return action_text if lock_text == "" else "" 


func map_icon() -> String:
	return "door"


func _physics_process(_delta: float) -> void:
	var inside: PlayerController = null
	for p in get_tree().get_nodes_in_group("players"):
		if in_range(p) and not p.is_dead():
			inside = p
	if not _armed:
		_armed = inside == null
	elif inside:
		_armed = false
		interact(inside)


## Asks again only after the player has stepped out of the doorway.
func disarm() -> void:
	_armed = false
