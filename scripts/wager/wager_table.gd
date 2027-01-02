class_name WagerTable
extends Interactable
## The Long Wager's table (GDD 23): a dark round of alloy with a turning gold coin over it. One stands
## in the camp (the way in); one rises in the middle of the arena at each break (the offers, the pot).

const COLOR := Color(1.0, 0.8, 0.38)

var in_arena := false
var _coin: MeshInstance3D
var _shape: CollisionShape3D
var _prize: Node3D


func _ready() -> void:
	talk_range = 3.0
	var trim := EnvMaterials.flat(Color(0.2, 0.22, 0.26))
	var alloy := EnvMaterials.flat(Color(0.33, 0.35, 0.4))
	var felt := EnvMaterials.flat(Color(0.1, 0.17, 0.2))
	var glow := EnvMaterials.flat(COLOR, COLOR, 1.6)
	_disc(0.15, 1.5, 0.3, trim)
	_disc(0.6, 0.55, 0.7, alloy)
	_disc(1.02, 1.35, 0.16, alloy)
	_disc(1.11, 1.2, 0.03, felt)
	var rim := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.24
	tor.outer_radius = 1.36
	rim.mesh = tor
	rim.material_override = glow
	rim.position.y = 1.1
	add_child(rim)
	_coin = _disc(1.75, 0.34, 0.08, glow)
	_coin.rotation.x = PI / 2.0
	var body := StaticBody3D.new()
	_shape = CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 1.35
	s.height = 1.2
	_shape.shape = s
	body.position.y = 0.6
	body.add_child(_shape)
	add_child(body)
	var light := OmniLight3D.new()
	light.light_color = COLOR
	light.light_energy = 0.8
	light.omni_range = 4.5
	light.position.y = 2.0
	add_child(light)
	if not in_arena:
		var sign := HoloSign.make("The Long Wager", "gold", COLOR.lightened(0.15), 2.8)
		sign.position = Vector3(0, 3.0, 0)
		sign.rotation = Vector3(HoloSign.LEAN, -rotation.y, 0)
		add_child(sign)


func _disc(y: float, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 28
	m.mesh = c
	m.material_override = mat
	m.position.y = y
	add_child(m)
	return m


## The arena's table is only there between waves.
func show_table(up: bool) -> void:
	enabled = up
	visible = up
	_shape.set_deferred("disabled", not up)


## Step 736: the piece you play for turns over the table in the coin's place, once it is in the pot.
func show_prize(g: GearItem) -> void:
	if _prize != null:
		ModelLibrary.discard(_prize)
		_prize = null
	if g != null:
		_prize = Node3D.new()
		_prize.position.y = 1.9
		_prize.rotation.x = 0.35   # leaning to the camera
		var held := ModelLibrary.item_shape(g)
		_prize.add_child(held)
		var box := BestiaryView.bounds_of(held)
		held.position = -box.get_center()
		_prize.scale = Vector3.ONE * (2.3 / maxf(maxf(box.size.x, maxf(box.size.y, box.size.z)), 0.1))
		add_child(_prize)
	_coin.visible = _prize == null


func _process(delta: float) -> void:
	_coin.rotation.y += delta * 1.4
	if _prize != null:
		_prize.rotation.y += delta * 0.9


func prompt() -> String:
	if asleep():
		return sleep_line
	return "weigh your wager" if in_arena else "play The Long Wager"


func map_icon() -> String:
	return "shop" if enabled and not asleep() else ""
