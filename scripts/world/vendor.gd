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
## Stalls that borrow another stall's prop. None since step 310 (the Curio Trader has a tent of its own).
const PROP_AS := {}
## The piece that moves on each stall (step 310): [prop, where, axis it turns about, seconds a turn, bob (m)].
const MOVING := {
	&"disk_shop": [&"disk_holo", Vector3(0.78, 1.42, 0.42), Vector3.UP, 5.0, 0.04],
	&"evolution": [&"shrine_crystal", Vector3(0, 1.45, -0.75), Vector3.UP, 12.0, 0.09],
	&"modes": [&"mode_halo", Vector3(0, 2.2, -0.72), Vector3.UP, 16.0, 0.12],
	&"shardkeeper": [&"vault_wheel", Vector3(0, 1.75, -0.66), Vector3.BACK, 26.0, 0.0],
	&"curio": [&"curio_orb", Vector3(0, 1.44, 0.4), Vector3.UP, 9.0, 0.0],
}
## The sign's glyph per stall (UiIcon kinds).
const ICONS := {
	&"disk_shop": "disk", &"chip_shop": "chip", &"armory": "board", &"arms_dealer": "weapon",
	&"forge": "upgrade", &"evolution": "evolve", &"modes": "mode", &"shardkeeper": "shard", &"curio": "gold",
}
const GREET_RANGE := 4.5
## Where each sign hangs, in the stall's own space; the others hang at SIGN_AT.
const SIGN_AT := Vector3(0, 3.25, -1.15)
## The Curio's clears its tent's finial. The forge's chimney rises just behind the middle of its
## sign (step 499), and the forge stands side-on, so its local +x is toward the camera: hung that
## way, the whole board, leaning back, stays in front of the chimney and its smoke.
const SIGN_OWN := {&"curio": Vector3(0, 3.9, -1.15), &"forge": Vector3(1.0, 3.25, -1.15)}

var vendor_id: StringName = &""
var display_name: String = ""
var color: Color = Color(0.6, 0.5, 0.4)
@warning_ignore("shadowed_global_identifier")
var sign: HoloSign
var keeper: CreatureModel
var moving: Node3D
var _fire: OmniLight3D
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
	sign = HoloSign.make(display_name, ICONS.get(vendor_id, "none"), color.lightened(0.15), 3.4 if vendor_id == &"shardkeeper" else 2.8)
	sign.position = SIGN_OWN.get(vendor_id, SIGN_AT)
	sign.rotation = Vector3(HoloSign.LEAN, -rotation.y, 0)
	add_child(sign)
	_add_keeper(w)
	_add_moving()
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 0.8
	light.omni_range = 3.5
	light.position = Vector3(0, 2.0, 0.6)
	add_child(light)
	if vendor_id == &"forge":
		_add_hearth()


func _add_moving() -> void:
	if not MOVING.has(vendor_id):
		return
	var d: Array = MOVING[vendor_id]
	moving = PropKit.place(self, d[0], Transform3D(Basis.IDENTITY, d[1]), color)
	moving.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # turned every frame, not every tick
	var axis: Vector3 = d[2]
	moving.create_tween().set_loops().tween_method(func(a: float): moving.basis = Basis(axis, a), 0.0, TAU, d[3])
	if d[4] > 0.0:
		var bob := moving.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		bob.tween_property(moving, "position:y", d[1].y + d[4], 1.9)
		bob.tween_property(moving, "position:y", d[1].y - d[4], 1.9)


## The forge at work: a fire that flickers on the hearth, sparks over it, smoke from the chimney
## (AmbientLife's shader, so no script time but the flicker).
func _add_hearth() -> void:
	_fire = OmniLight3D.new()
	_fire.light_color = color
	_fire.omni_range = 3.2
	_fire.position = Vector3(-0.55, 1.7, -0.5)
	add_child(_fire)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var sparks := []
	for i in 14:
		sparks.append({"at": Vector3(-0.55 + r.randf_range(-0.5, 0.5), 2.2, -0.5 + r.randf_range(-0.2, 0.2)),
			"size": r.randf_range(0.04, 0.07), "extent": 0.2, "speed": r.randf_range(2.5, 4.0)})
	_motes("Sparks", sparks, Color(1.0, 0.72, 0.35), 2.5, r)
	var puffs := []
	for i in 9:
		puffs.append({"at": Vector3(-0.55, 5.6, -1.0), "size": r.randf_range(0.7, 1.2), "extent": 0.22, "speed": r.randf_range(1.6, 2.2)})
	_motes("Smoke", puffs, Color(0.6, 0.62, 0.66, 0.3), 0.0, r)


func _motes(id: String, items: Array, c: Color, emit: float, r: RandomNumberGenerator) -> void:
	var m := AmbientLife.batch(self, id, AmbientLife.MOTE, items, c, 4.0, emit, r, 60.0)
	if m:
		m.material_override = EnvMaterials.shader_material(AmbientLife.SHADER,
			{"kind": AmbientLife.MOTE, "color": c, "emit": emit, "soft": 1.0})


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
	if _fire:
		var t := Time.get_ticks_msec() * 0.001
		_fire.light_energy = 1.5 + 0.3 * sin(t * 9.0) + 0.22 * sin(t * 23.0 + 1.3)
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
	if near != _near and sign:
		sign.set_lit(near)
	_near = near


func greet() -> void:
	if keeper:
		keeper.trigger("greet")
	Sfx.play("keeper_chirp", global_position + Vector3(0, 1, 0), -6.0)


func interact(p: PlayerController) -> void:
	if keeper and not asleep():
		keeper.trigger("talk", 2.2)
	super(p)


func prompt() -> String:
	return sleep_line if asleep() else "talk to %s" % display_name


func map_icon() -> String:
	return "" if asleep() else "shop"
