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
	veil.material_override = EnvMaterials.void_portal(glow_color, width / height)
	veil.position = back + Vector3(0, height * 0.5, 0.05)
	add_child(veil)
	_veil = veil
	var light := OmniLight3D.new()
	light.light_color = glow_color
	light.light_energy = 1.4
	light.omni_range = 6.0
	light.position = back + Vector3(0, height * 0.6, 1.2)
	add_child(light)
	_glow = light
	# The Rotbloom's growth over the opening, shown while the way is shut.
	_rot = MeshInstance3D.new()
	var rb := BoxMesh.new()
	rb.size = Vector3(width + 0.4, height + 0.2, 0.9)
	_rot.mesh = rb
	_rot.material_override = EnvMaterials.flat(Color(0.12, 0.17, 0.08))
	_rot.position = back + Vector3(0, height * 0.5, 0.5)
	add_child(_rot)
	set_lock(lock_text)
	if title != "":
		Interactable.label(self, title, Color(0.6, 0.85, 1.0), height + 1.6, 56).position.z = back.z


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
