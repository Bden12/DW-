class_name RealmPortal
extends Interactable
## The way between the Frontier Camp and the regions' field areas. The camp's portal opens a
## menu to choose a region (and, once its gate waystone is attuned, where in that field to
## arrive); every field has a portal home where you arrive. Dungeons are never on this menu:
## you reach them on foot from their region's field. Press interact to use it (stepping on it
## does nothing, so arriving beside it never bounces you back). The scene does the travelling.

const SHEET_BLUE := Color(0.35, 0.68, 1.0)    # portal_sheet.gdshader's own colours
const SHEET_HEART := Color(0.65, 0.88, 1.0)

## True for a field's portal (takes you back to camp); false for the camp's (choose a region).
var home := false
var title := "Realm Portal"
## The camp's portal is built in alloy with glowing conduits (art README 6, Camp); a field's is
## weathered stone, to sit in the land.
var tech := false
## Step 550: a region that has opened and you have not been to (null: none). The camp's portal takes its colour and says its name.
var calling: RegionDef

var _sheet: ShaderMaterial
var _lights: Array[OmniLight3D] = []
var _blues: Array[Color] = []


func _ready() -> void:
	talk_range = 2.8
	if tech and PropKit.has(&"portal_ring"):
		_build_centrepiece()
		return
	var stone: Material = EnvMaterials.flat(Color(0.38, 0.39, 0.43))
	if tech:
		stone = EnvMaterials.tech_panel(Color(0.56, 0.6, 0.66), Color(0.34, 0.38, 0.44), Color(0.3, 0.75, 1.0), 0.8, 0.0, 0.0, 0.5)
	LevelGeometry.box(self, Vector3(0, 0.15, 0), Vector3(3.6, 0.3, 1.6), Color(0.38, 0.39, 0.43), stone)
	LevelGeometry.box(self, Vector3(-1.65, 1.5, 0), Vector3(0.4, 2.8, 0.5), Color(0.4, 0.41, 0.45), stone)
	LevelGeometry.box(self, Vector3(1.65, 1.5, 0), Vector3(0.4, 2.8, 0.5), Color(0.4, 0.41, 0.45), stone)
	LevelGeometry.box(self, Vector3(0, 3.05, 0), Vector3(3.8, 0.4, 0.6), Color(0.4, 0.41, 0.45), stone)
	if tech:
		# Conduits up the inner faces of the posts and along the lintel and the step.
		var glow := EnvMaterials.flat(Color(0.3, 0.75, 1.0), Color(0.3, 0.75, 1.0), 2.6)
		for at in [Vector3(-1.44, 1.5, 0.0), Vector3(1.44, 1.5, 0.0)]:
			_strip(at, Vector3(0.03, 2.6, 0.12), glow)
		_strip(Vector3(0, 2.84, 0), Vector3(2.9, 0.03, 0.12), glow)
		_strip(Vector3(0, 0.31, 0.81), Vector3(3.4, 0.04, 0.03), glow)
		var dark := EnvMaterials.flat(Color(0.2, 0.22, 0.26), Color.BLACK, 0.0, 0.4, 0.2)
		_strip(Vector3(0, 3.3, 0), Vector3(1.2, 0.12, 0.5), dark)
		_strip(Vector3(0, 3.42, 0), Vector3(0.5, 0.1, 0.3), glow)
	# The gateway's surface: a soft blue (friendly) sheet of aether, and a turning ring.
	var sheet := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.9, 2.6)
	sheet.mesh = q
	sheet.position = Vector3(0, 1.6, 0)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.35, 0.65, 1.0, 0.45)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sheet.material_override = sm
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 1.05
	t.outer_radius = 1.2
	ring.mesh = t
	ring.rotation.x = PI / 2.0
	ring.position.y = 1.6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.75, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.65, 1.0)
	mat.emission_energy_multiplier = 1.6
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.create_tween().set_loops().tween_property(ring, "rotation:y", TAU, 4.0).from(0.0)
	var light := OmniLight3D.new()
	light.light_color = Color(0.45, 0.72, 1.0)
	light.light_energy = 1.8
	light.omni_range = 7.0
	light.position = Vector3(0, 1.6, 0.6)
	add_child(light)
	Interactable.label(self, title, Color(0.6, 0.85, 1.0), 3.7, 40)


## The camp's portal (GDD 21 §2 C3): the kit's centrepiece (a stepped dais, an upright ring of
## alloy segments with lit gaps, finned pylons, conduits), a turning aether sheet inside the
## ring, its lights, and a holo sign over the keystone. Faces +z (the camera's way).
func _build_centrepiece() -> void:
	const K := 1.4   # the kit piece's scale: a landmark over the whole camp
	talk_range = 4.6
	PropKit.place(self, &"portal_ring", Transform3D(Basis.from_scale(Vector3.ONE * K), Vector3.ZERO))
	# Solid: the cradle under the ring, the two pylons, the ring and the dais's top step (its
	# low outer step is walked on).
	for b in [[Vector3(0, 0.45, 0), Vector3(2.6, 0.9, 1.1)], [Vector3(-3.0, 1.7, 0), Vector3(0.9, 3.4, 1.0)],
			[Vector3(3.0, 1.7, 0), Vector3(0.9, 3.4, 1.0)], [Vector3(0, 2.25, 0), Vector3(3.6, 3.6, 0.5)],
			[Vector3(0, 0.065, 0), Vector3(5.2, 0.13, 5.2)]]:   # the top step: walked round, not onto
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = b[1] * K
		cs.shape = shape
		body.add_child(cs)
		body.position = b[0] * K
		add_child(body)
	var sheet := MeshInstance3D.new()
	sheet.name = "Sheet"
	var disc := QuadMesh.new()   # the shader cuts the circle out
	disc.size = Vector2.ONE * 1.72 * K * 2.0
	sheet.mesh = disc
	sheet.position = Vector3(0, 2.25 * K, 0)
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://scripts/visuals/shaders/portal_sheet.gdshader")
	sheet.material_override = sm
	_sheet = sm
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	var light := OmniLight3D.new()
	light.light_color = Color(0.45, 0.72, 1.0)
	light.light_energy = 2.0
	light.omni_range = 9.0
	light.position = Vector3(0, 2.25 * K, 1.2)
	add_child(light)
	_lights.append(light)
	for sx in [-1.0, 1.0]:
		var pl := OmniLight3D.new()
		pl.light_color = Color(0.4, 0.75, 1.0)
		pl.light_energy = 0.6
		pl.omni_range = 3.0
		pl.position = Vector3(sx * 3.0, 3.9, 0.6) * K
		add_child(pl)
		_lights.append(pl)
	var board := HoloSign.make(title, "map", UiStyle.AQUA, 3.4, false)
	board.height = 0.9
	board.position = Vector3(0, 5.25 * K, 0)
	board.rotation.x = HoloSign.LEAN
	add_child(board)
	for l in _lights:
		_blues.append(l.light_color)
	call_to(calling)


## The region that calls (null: none, and the portal is its own blue again).
func call_to(r: RegionDef) -> void:
	calling = r
	if _sheet == null:
		return
	_sheet.set_shader_parameter("tint", r.new_glow if r else SHEET_BLUE)
	_sheet.set_shader_parameter("heart", r.new_glow.lightened(0.45) if r else SHEET_HEART)
	for i in _lights.size():
		_lights[i].light_color = r.new_glow if r else _blues[i]


func _strip(pos: Vector3, size: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func prompt() -> String:
	if calling:
		return "choose where to travel (%s is open)" % calling.name
	return "travel back to the Frontier Camp" if home else "choose where to travel"


func map_icon() -> String:
	return "portal"
