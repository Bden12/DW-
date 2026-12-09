class_name RealmPortal
extends Interactable
## The way between the Frontier Camp and the regions' field areas. The camp's portal opens a
## menu to choose a region (and, once its gate waystone is attuned, where in that field to
## arrive); every field has a portal home where you arrive. Dungeons are never on this menu:
## you reach them on foot from their region's field. Press interact to use it (stepping on it
## does nothing, so arriving beside it never bounces you back). The scene does the travelling.

## True for a field's portal (takes you back to camp); false for the camp's (choose a region).
var home := false
var title := "Realm Portal"


func _ready() -> void:
	talk_range = 2.8
	var stone := EnvMaterials.flat(Color(0.38, 0.39, 0.43))
	LevelGeometry.box(self, Vector3(0, 0.15, 0), Vector3(3.6, 0.3, 1.6), Color(0.38, 0.39, 0.43), stone)
	LevelGeometry.box(self, Vector3(-1.65, 1.5, 0), Vector3(0.4, 2.8, 0.5), Color(0.4, 0.41, 0.45), stone)
	LevelGeometry.box(self, Vector3(1.65, 1.5, 0), Vector3(0.4, 2.8, 0.5), Color(0.4, 0.41, 0.45), stone)
	LevelGeometry.box(self, Vector3(0, 3.05, 0), Vector3(3.8, 0.4, 0.6), Color(0.4, 0.41, 0.45), stone)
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


func prompt() -> String:
	return "travel back to the Frontier Camp" if home else "choose where to travel"


func map_icon() -> String:
	return "portal"
