class_name SecondShadow
extends Node3D
## The Second Shadow (step 736): you, in blue light, standing where you let a charged blow go. The bright ring closing in on its feet
## is its time; when it gets there it swings and strikes everything inside the faint ring. The Wager's hunting shadow is dark,
## walks, and has a red ring: this one is light and stands still.

const STRIKE_TIME := 0.45
const FAR := 45.0   ## you left the place: it goes without a blow

var relics: WagerRelics
var reach := 2.8
var velocity := Vector3.ZERO   ## the model walks by its mover's
var t := 0.0
var struck := false
var _model: CreatureModel
var _clock: MeshInstance3D
var _swung := false
var _from := Vector3.ZERO


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var p := relics.pc
	global_position = p.global_position
	rotation.y = p.rotation.y
	_from = global_position
	_model = ModelLibrary.build(p.form.id, p.form.color, p.form.element)
	if _model != null:
		_model.mover = self
		add_child(_model)
		ArmorShapes.dress(_model, p.progress.equipment.core, p.progress.equipment.board)
		_model.hold(ModelLibrary.item_shape(p.weapon_item))
		if p.moves().get("dual", false):
			_model.hold_off(ModelLibrary.item_shape(p.weapon_item))
		var holo := EnvMaterials.shader_material("res://scripts/visuals/shaders/holo_body.gdshader", {})
		for g: GeometryInstance3D in _model.find_children("*", "GeometryInstance3D", true, false):
			g.material_override = holo
			if g is MeshInstance3D:   # its own materials go unseen, and freed with the mesh they log engine errors when headless
				for i in g.get_surface_override_material_count():
					g.set_surface_override_material(i, null)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring(reach, 0.06, 0.35))
	_clock = _ring(1.0, 0.045, 0.9)
	add_child(_clock)
	_process(0.0)
	Sfx.play("buff_on", global_position + Vector3(0, 1, 0), -8.0, 1.25, true)


static func _ring(radius: float, width: float, alpha: float) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.outer_radius = radius
	tor.inner_radius = radius - width
	tor.rings = 48
	tor.ring_segments = 4
	out.mesh = tor
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(UiStyle.AQUA, alpha)
	out.material_override = mat
	out.scale.y = 0.05
	out.position.y = 0.07
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


func _process(_delta: float) -> void:
	var k := clampf(1.0 - t / Tuning.RELIC_SHADOW_DELAY, 0.05, 1.0)
	_clock.scale = Vector3(reach * k, 0.05, reach * k)


func _physics_process(delta: float) -> void:
	var p := relics.pc
	if not is_instance_valid(p) or not p.is_inside_tree() or p.global_position.distance_to(_from) > FAR:
		queue_free()
		return
	t += delta
	var mv := p.moves()
	var action: String = mv.get("charge", mv.get("shot", "attack"))
	var length := MoveSets.charge_length(action) if mv.has("charge") else MoveSets.length(action, STRIKE_TIME)
	if not _swung and t >= Tuning.RELIC_SHADOW_DELAY - CreatureModel.contact_time(action, length):
		_swung = true
		if _model != null:
			_model.trigger(action, length)
		Sfx.play("whoosh_heavy", _from + Vector3(0, 1, 0), -7.0, 1.2, true)
	if not struck and t >= Tuning.RELIC_SHADOW_DELAY:
		struck = true
		_clock.visible = false
		WaveRing.pulse(get_parent(), _from, 0.4, reach, 0.3, UiStyle.AQUA, 0.5)
		relics.shadow_strikes(_from, reach)
	if t >= Tuning.RELIC_SHADOW_DELAY + 0.4:
		queue_free()
