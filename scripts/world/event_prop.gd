class_name EventProp
extends Interactable
## A small prop for the field's one-off events (step 68): a cairn to light, a buried cache, an
## aether well, a trader's cart. One script, a `style` picks the look; `on_use` is what the
## interact button does.

var style := "cairn"
var text := "use"
var on_use: Callable = Callable()
var lit := false
var trader: CreatureModel      # the person at a trader's cart
var _glow: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	talk_range = 2.6
	var stone := Color(0.42, 0.41, 0.4)
	match style:
		"cairn":
			for i in 3:
				LevelGeometry.box(self, Vector3(0, 0.25 + i * 0.42, 0), Vector3(1.0 - i * 0.28, 0.4, 0.9 - i * 0.25),
					stone.lightened(0.05 * i))
			_glow = _orb(Vector3(0, 1.45, 0), 0.16)
		"cache":
			LevelGeometry.box(self, Vector3(0, 0.12, 0), Vector3(1.3, 0.24, 1.0), Color(0.33, 0.25, 0.17))
			_glow = _orb(Vector3(0, 0.45, 0), 0.12)
			lit = true
		"well":
			var ring := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.9
			cm.bottom_radius = 1.0
			cm.height = 0.7
			ring.mesh = cm
			ring.position.y = 0.35
			ring.material_override = EnvMaterials.flat(stone)
			add_child(ring)
			_glow = _orb(Vector3(0, 0.75, 0), 0.7)
			(_glow.mesh as SphereMesh).height = 0.2
			lit = true
		"trader":
			LevelGeometry.box(self, Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 1.0), Color(0.5, 0.36, 0.22))
			LevelGeometry.box(self, Vector3(0, 1.1, -0.2), Vector3(2.0, 0.12, 1.5), Color(0.28, 0.5, 0.62))
			_glow = _orb(Vector3(0, 1.45, 0), 0.14)
			lit = true
			trader = ModelLibrary.build(&"keeper_curio", Color(0.5, 0.4, 0.6), Enums.Element.WATER)
			trader.position = Vector3(1.4, 0, 0.15)
			add_child(trader)
		"post":
			var wood := Color(0.36, 0.26, 0.17)
			LevelGeometry.box(self, Vector3(0, 1.0, 0), Vector3(0.2, 2.0, 0.2), wood)
			LevelGeometry.box(self, Vector3(0, 1.65, 0), Vector3(1.4, 0.8, 0.1), wood.lightened(0.08))
			_glow = _orb(Vector3(0, 2.3, 0), 0.14)
			lit = true
	_light = OmniLight3D.new()
	_light.light_color = Color(0.5, 0.85, 1.0)
	_light.omni_range = 5.0
	_light.position.y = 1.2
	add_child(_light)
	refresh()


func _orb(at: Vector3, r: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	m.mesh = s
	m.position = at
	add_child(m)
	return m


## Shows the lit / unlit state (lit things glow aether blue; unlit cairns are dull grey).
func refresh() -> void:
	if _glow:
		_glow.material_override = EnvMaterials.flat(Color(0.45, 0.8, 1.0), Color(0.3, 0.7, 1.0), 1.6, 0.3) \
			if lit else EnvMaterials.flat(Color(0.3, 0.3, 0.32))
	if _light:
		_light.light_energy = 1.4 if lit else 0.0


func prompt() -> String:
	return text


func interact(p: PlayerController) -> void:
	if not enabled:
		return
	if trader:
		trader.trigger("talk", 2.2)
	used.emit(p)
	if on_use.is_valid():
		on_use.call(p)
