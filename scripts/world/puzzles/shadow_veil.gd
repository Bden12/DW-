class_name ShadowVeil
extends Node3D
## A veil of shadow over a bridge (step 321, plan row R4-13): the Moon and Star isles' bridges stay dark until the
## Sunlens' beam has rested on the veil for FADE_TIME s; then it fades for good (saved with `save_key`). It is how
## the fixed start order is enforced on the map without a locked door: the Sunlens comes from the Dawn Sanctum.
## A StaticBody blocks the way (and the beam stops on it, like Thornglass); it is a Sunlens target of radius `sun_radius`.
signal faded(veil: ShadowVeil)

const FADE_TIME := 1.5

var size := Vector3(1.0, 3.6, 5.4)
var sun_radius := 2.7
var is_faded := false
var save_key := ""
var store: Dictionary = {}
var _heat := 0.0
var _body: StaticBody3D
var _mat: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	add_to_group(SunLens.TARGETS)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.06, 0.05, 0.12, 0.82)
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.emission_enabled = true
	_mat.emission = Color(0.2, 0.12, 0.35)
	_mat.emission_energy_multiplier = 0.5
	_body = LevelGeometry.box(self, Vector3(0, size.y * 0.5, 0), size, Color.WHITE, _mat)
	_body.set_meta(Projectile.SHOTS_PASS, true)   # the beam is stopped by thornglass; shadow only blocks feet
	Interactable.label(self, "Veil of shadow\nSunlight parts it", Color(0.78, 0.7, 0.95), size.y + 0.7, 40)
	apply_solved()


func _process(delta: float) -> void:
	_t += delta
	if _mat and not is_faded:
		_mat.emission_energy_multiplier = 0.4 + 0.15 * sin(_t * 1.8)


func sun_hit(delta: float) -> void:
	if is_faded:
		return
	_heat += delta
	if _mat:
		_mat.albedo_color.a = clampf(0.82 * (1.0 - _heat / FADE_TIME), 0.05, 0.82)
	if _heat >= FADE_TIME:
		_part()
		_fade()
		PuzzleSave.mark(store, save_key)
		faded.emit(self)


func sun_progress() -> float:
	return -1.0 if is_faded else clampf(_heat / FADE_TIME, 0.0, 1.0)


## The last of the shadow lifts off the bridge as light (step 386).
func _part() -> void:
	if not is_inside_tree():
		return
	Sfx.play("veil_part", global_position + Vector3(0, 1.5, 0), 0.0)
	for i in 5:
		var at := to_global(Vector3(0.0, 0.6 + 0.5 * i, (float(i) / 4.0 - 0.5) * size.z * 0.8))
		ImpactFx.burst(get_parent(), at, Vector3.UP, Color(0.75, 0.7, 1.0), 8)


func apply_solved() -> void:
	if not is_faded and PuzzleSave.is_solved(store, save_key):
		_fade()
		faded.emit(self)


func _fade() -> void:
	is_faded = true
	remove_from_group(SunLens.TARGETS)
	if _body:
		_body.visible = false
		(_body.get_child(1) as CollisionShape3D).set_deferred("disabled", true)
	for c in get_children():
		if c is Label3D:
			c.queue_free()
