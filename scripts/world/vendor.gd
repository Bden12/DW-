class_name Vendor
extends Interactable
## A camp stall (GDD 06): walk up and press interact. Each stall is its own piece of the camp's
## prop kit (GDD 21 §2 C1, art/props/stall_<id>.glb): a deck, a counter lit in the stall's
## colour and a silhouette you know from across the camp (the forge's chimney, the disk racks,
## the weapon wall, the shrine's arch...). A holo sign over it faces the camera's way (C2), and a
## keeper stands at the counter's corner: a person (ModelLibrary.NPC_IDS) who idles and greets you as you come
## up (C4).

## Keepers: one person per stall (ModelLibrary.NPC_IDS), dressed for the trade.
const KEEPERS := {
	&"disk_shop": &"keeper_disk", &"chip_shop": &"keeper_chip", &"armory": &"keeper_armory", &"arms_dealer": &"keeper_arms",
	&"forge": &"keeper_forge", &"evolution": &"keeper_shrine", &"modes": &"keeper_modes", &"shardkeeper": &"keeper_shard",
	&"curio": &"keeper_curio",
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
	var who: StringName = KEEPERS.get(vendor_id, &"")
	if not ModelLibrary.has_recipe(who):
		return
	keeper = ModelLibrary.build(who, color, Enums.Element.WATER)
	keeper.name = "Keeper"
	if keeper is PersonModel:
		(keeper as PersonModel).max_turn = 0.9   # they watch you go by, but stay at the counter
	var pivot := Node3D.new()
	pivot.name = "KeeperSpot"
	pivot.position = Vector3(w * 0.5 + 0.75, 0.0, 0.85)
	# Facing out to the street, a little toward the counter's front.
	pivot.rotation.y = PI - 0.5
	add_child(pivot)
	pivot.add_child(keeper)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.35
	cyl.height = 1.2
	cs.shape = cyl
	var body := StaticBody3D.new()
	body.position = Vector3(0, 0.6, 0)
	body.add_child(cs)
	pivot.add_child(body)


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
		keeper.trigger("greet")
	Sfx.play("keeper_chirp", global_position + Vector3(0, 1, 0), -6.0)


func interact(p: PlayerController) -> void:
	if keeper:
		keeper.trigger("talk", 2.2)
	super(p)


func prompt() -> String:
	return "talk to %s" % display_name


func map_icon() -> String:
	return "shop"
