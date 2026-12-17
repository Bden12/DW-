class_name Vendor
extends Interactable
## A camp stall (GDD 06): walk up and press interact. Each stall is its own piece of the camp's
## prop kit (GDD 21 §2 C1, art/props/stall_<id>.glb): a deck, a counter lit in the stall's
## colour and a silhouette you know from across the camp (the forge's chimney, the disk racks,
## the weapon wall, the shrine's arch...). A holo sign over it faces the camera's way (C2), and a
## keeper stands at the counter's corner: a person (ModelLibrary.NPC_IDS) who idles and greets you as you come
## up (C4).

## Keepers: one person per stall (ModelLibrary.NPC_IDS), dressed in the stall's colours. Ids are models
## the game already has (ModelLibrary); height is how tall it stands, in metres.
const KEEPERS := {
	&"disk_shop": [&"keeper_disk", 1.55], &"chip_shop": [&"keeper_chip", 1.6],
	&"armory": [&"keeper_armory", 1.7], &"arms_dealer": [&"keeper_arms", 1.7],
	&"forge": [&"keeper_forge", 1.7], &"evolution": [&"keeper_shrine", 1.65],
	&"modes": [&"keeper_modes", 1.6], &"shardkeeper": [&"keeper_shard", 1.6], &"curio": [&"keeper_arms", 1.7],
}
## Stalls that borrow another stall's prop (the Curio Trader uses the Armory's counter in its own colour).
const PROP_AS := {&"curio": &"stall_armory"}
## The sign's glyph per stall (UiIcon kinds).
const ICONS := {
	&"disk_shop": "disk", &"chip_shop": "chip", &"armory": "board", &"arms_dealer": "weapon",
	&"forge": "upgrade", &"evolution": "evolve", &"modes": "mode", &"shardkeeper": "shard", &"curio": "gold",
}
const GREET_RANGE := 4.5

var vendor_id: StringName = &""
var display_name: String = ""
var color: Color = Color(0.6, 0.5, 0.4)
var sign: HoloSign
var keeper: CreatureModel
var _near := false
var _check := 0.0


func _ready() -> void:
	add_to_group("vendors")
	var w := 3.4 if vendor_id == &"shardkeeper" else 2.6
	var prop: StringName = PROP_AS.get(vendor_id, &"stall_" + String(vendor_id))
	if PropKit.has(prop):
		PropKit.place(self, prop, Transform3D.IDENTITY, color)
	# One solid block for the counter and everything behind it.
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w + 0.9, 2.2, 2.2)
	cs.shape = shape
	body.add_child(cs)
	body.position = Vector3(0, 1.1, -0.3)
	add_child(body)
	# The sign: a blade over the stall, turned to face the camera's way (world +z) whichever way
	# the stall faces, so every name reads from the walkway.
	sign = HoloSign.make(display_name, ICONS.get(vendor_id, "none"), color.lightened(0.15), 2.2)
	sign.position = Vector3(0, 3.25, -1.15)
	sign.rotation.y = -rotation.y
	add_child(sign)
	_add_keeper(w)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 0.8
	light.omni_range = 3.5
	light.position = Vector3(0, 2.0, 0.6)
	add_child(light)


func _add_keeper(w: float) -> void:
	var k: Array = KEEPERS.get(vendor_id, [])
	if k.is_empty() or not ModelLibrary.has_recipe(k[0]):
		return
	# Tinted toward the stall's colour and away from any red: a friend, not an enemy.
	var tint := color.lerp(Color(0.6, 0.75, 0.9), 0.35)
	keeper = ModelLibrary.build(k[0], tint, Enums.Element.WATER)
	keeper.name = "Keeper"
	var pivot := Node3D.new()
	pivot.name = "KeeperSpot"
	pivot.position = Vector3(w * 0.5 + 0.75, 0.0, 0.85)
	# Facing out to the street, a little toward the counter's front.
	pivot.rotation.y = PI - 0.5
	add_child(pivot)
	pivot.add_child(keeper)
	_fit(keeper, k[1])
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.35
	cyl.height = 1.2
	cs.shape = cyl
	var body := StaticBody3D.new()
	body.position = Vector3(0, 0.6, 0)
	body.add_child(cs)
	pivot.add_child(body)


## Scales a model so it stands `h` metres tall (models come in at their own sizes).
static func _fit(m: Node3D, h: float) -> void:
	var box := _bounds(m, Transform3D.IDENTITY)
	if box.size.y > 0.05:
		m.scale = Vector3.ONE * (h / box.size.y)


static func _bounds(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	if n is VisualInstance3D and n is GeometryInstance3D:
		var b := xf * (n as VisualInstance3D).get_aabb()
		out = b
		first = false
	for c in n.get_children():
		if c is Node3D:
			var b := _bounds(c, xf * (c as Node3D).transform)
			if b.size != Vector3.ZERO:
				out = b if first else out.merge(b)
				first = false
	return out


## The greet (C4): once as you come within reach, the keeper gestures and chirps.
func _process(delta: float) -> void:
	if keeper == null:
		return
	_check -= delta
	if _check > 0.0:
		return
	_check = 0.25
	var near := false
	for p in get_tree().get_nodes_in_group("players"):
		var d: Vector3 = (p as Node3D).global_position - global_position
		d.y = 0.0
		if d.length() < GREET_RANGE:
			near = true
	if near and not _near:
		greet()
	_near = near


func greet() -> void:
	if keeper:
		keeper.trigger("cast", 0.7)
	Sfx.play("keeper_chirp", global_position + Vector3(0, 1, 0), -6.0)


func prompt() -> String:
	return "talk to %s" % display_name


func map_icon() -> String:
	return "shop"
