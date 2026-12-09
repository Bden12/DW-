class_name Vendor
extends Interactable
## A camp stall (GDD 06): walk up and press interact. Built as an aether-tech kiosk (art README 6,
## Camp): an alloy counter with a light strip and a holo sign in the stall's menu colour, and the
## little service drone that runs it, bobbing behind the counter.

var vendor_id: StringName = &""
var display_name: String = ""
var color: Color = Color(0.6, 0.5, 0.4)


func _ready() -> void:
	add_to_group("vendors")
	var alloy := EnvMaterials.tech_panel(Color(0.56, 0.6, 0.66), Color(0.36, 0.4, 0.46), color, 1.0, 0.0, 0.0, 0.5)
	var trim := EnvMaterials.flat(Color(0.2, 0.22, 0.26), Color.BLACK, 0.0, 0.4, 0.2)
	var glow := EnvMaterials.flat(color, color, 2.0)
	# The counter (solid), a darker top and a light strip along its front.
	LevelGeometry.box(self, Vector3(0, 0.5, 0), Vector3(2.2, 1.0, 1.0), color.darkened(0.3), alloy)
	_mesh(Vector3(0, 1.04, 0), Vector3(2.35, 0.08, 1.12), trim)
	_mesh(Vector3(0, 0.78, 0.51), Vector3(1.9, 0.06, 0.02), glow, false)
	# The sign: a slim mast and a translucent holo panel in the stall's colour.
	_mesh(Vector3(0, 1.25, -0.75), Vector3(0.14, 2.5, 0.14), trim)
	var sign := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.7, 0.75)
	sign.mesh = q
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(color.r, color.g, color.b, 0.6)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sign.material_override = sm
	sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign.position = Vector3(0, 2.15, -0.72)
	add_child(sign)
	_mesh(Vector3(0, 2.54, -0.72), Vector3(1.75, 0.04, 0.04), glow, false)
	_mesh(Vector3(0, 1.76, -0.72), Vector3(1.75, 0.04, 0.04), glow, false)
	# The drone behind the counter: a round body, a band, an eye in the stall's colour.
	var drone := Node3D.new()
	drone.position = Vector3(0.55, 1.45, -0.35)
	add_child(drone)
	var body := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.24
	sp.height = 0.42
	body.mesh = sp
	body.material_override = EnvMaterials.flat(Color(0.82, 0.85, 0.88), Color.BLACK, 0.0, 0.35, 0.1)
	drone.add_child(body)
	var band := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.22
	tm.outer_radius = 0.28
	band.mesh = tm
	band.material_override = trim
	drone.add_child(band)
	var eye := MeshInstance3D.new()
	var em := SphereMesh.new()
	em.radius = 0.07
	em.height = 0.14
	eye.mesh = em
	eye.material_override = glow
	eye.position = Vector3(0, 0.03, 0.21)
	drone.add_child(eye)
	var tw := drone.create_tween().set_loops()
	tw.tween_property(drone, "position:y", 1.6, 1.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(drone, "position:y", 1.45, 1.3).set_trans(Tween.TRANS_SINE)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 0.8
	light.omni_range = 3.5
	light.position = Vector3(0, 2.0, 0.2)
	add_child(light)
	Interactable.label(self, display_name, color.lightened(0.4), 3.0)


func _mesh(pos: Vector3, size: Vector3, mat: Material, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = pos
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func prompt() -> String:
	return "talk to %s" % display_name


func map_icon() -> String:
	return "shop"
