class_name EventProp
extends Interactable
## A small prop for the field's one-off events (step 68): a cairn to light, a buried cache, an
## aether well, a trader's cart. One script, a `style` picks the look; `on_use` is what the
## interact button does.

var style := "cairn"
var text := "use"
var on_use: Callable = Callable()
var lit := false
var theme := {}                 # the field's, for stones of its own rock (EventStage.rock)
var trader: CreatureModel      # the person at a trader's cart
var gifts: Array[MeshInstance3D] = []   # the well's three lights
var _glow: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	talk_range = 2.6
	match style:
		"cairn":   # step 513: real stones, and a flame that stands up when it is lit
			var y := 0.0
			for i in 3:
				var st := EventStage.rock(self, theme, Vector3(0.05 * (i % 2), y, 0), 0.62 - i * 0.15, i * 1.9)
				st.scale.y *= 0.8
				y += 0.62 - i * 0.14
			EventStage.solid(self, 0.55, 1.2)
			_glow = _orb(Vector3(0, y + 0.14, 0), 0.15)
			(_glow.mesh as SphereMesh).height = 0.62
		"cache":
			LevelGeometry.box(self, Vector3(0, 0.12, 0), Vector3(1.3, 0.24, 1.0), Color(0.33, 0.25, 0.17))
			_glow = _orb(Vector3(0, 0.45, 0), 0.12)
			lit = true
		"pod":   # step 513: the lab's supply drop is a real drop pod
			EventStage.siege(self, &"drop_pod", 0.5)
			EventStage.solid(self, 1.1, 1.5)
			talk_range = 3.2
			_glow = _orb(Vector3(0, 1.9, 0), 0.1)
			lit = true
		"well":   # step 513: a ring of set stones round lit water; the three gifts hang over it
			for i in 9:
				var a := TAU * i / 9.0
				var st := EventStage.rock(self, theme, Vector3(cos(a), -0.05, sin(a)) * 1.15, 0.36 + 0.05 * (i % 3), a * 3.0)
				st.scale.y *= 1.25
			EventStage.sky(self, &"star_anchor", Vector3(0, 0, -1.75), 0.8)
			var pool := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 1.05
			pm.bottom_radius = 1.05
			pm.height = 0.05
			pool.mesh = pm
			pool.position.y = 0.3
			pool.material_override = EnvMaterials.water(Color(0.06, 0.3, 0.5), Color(0.3, 0.75, 0.95))
			add_child(pool)
			EventStage.solid(self, 1.35, 0.6)
			_glow = _orb(Vector3(0, 0.34, 0), 0.4)
			(_glow.mesh as SphereMesh).height = 0.05
			for c: Color in FieldEventKit.WELL_COLORS:
				var orb := _orb(Vector3(0, 1.25, 0), 0.13)
				orb.material_override = EnvMaterials.flat(c, c, 0.7, 0.3)
				gifts.append(orb)
			talk_range = 3.0
			lit = true
		"trader":   # step 513: a loaded cart under an awning, a lamp, stock on the ground, and its owner
			EventStage.deep(self, &"cart", Vector3(-0.1, 0, 0), 1.0, PI * 0.5)
			EventStage.deep(self, &"stores", Vector3(-1.9, 0, 0.2), 0.8, 0.5)
			EventStage.deep(self, &"crook_lamp_lit", Vector3(-1.5, 0, -0.9), 0.85, 0.6)
			EventStage.solid(self, 0.95, 1.4)
			for x: float in [-1.15, 1.0]:
				_stick(Vector3(x, 1.3, -0.95), Vector3(0.08, 2.6, 0.08))
			var awning := _stick(Vector3(-0.08, 2.5, -0.25), Vector3(2.7, 0.05, 1.7), Color(0.24, 0.45, 0.58))
			awning.rotation.x = 0.24
			_stick(Vector3(-0.08, 2.24, 0.57), Vector3(2.7, 0.26, 0.04), Color(0.8, 0.77, 0.69))
			_glow = _orb(Vector3(0.7, 2.05, 0.4), 0.12)
			lit = true
			trader = ModelLibrary.build(&"keeper_curio", Color(0.5, 0.4, 0.6), Enums.Element.WATER)
			trader.position = Vector3(1.5, 0, 0.35)
			add_child(trader)
			talk_range = 3.2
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
	set_process(not gifts.is_empty())
	refresh()


## The well's lights circle and bob, each at its own height.
func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in gifts.size():
		var a := TAU * i / gifts.size() + t * 0.5
		gifts[i].position = Vector3(cos(a) * 0.62, 1.25 + 0.14 * sin(t * 1.7 + i * 2.1), sin(a) * 0.62)


func _stick(at: Vector3, size: Vector3, color := Color(0.36, 0.26, 0.17)) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = EnvMaterials.flat(color)
	m.position = at
	add_child(m)
	return m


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
