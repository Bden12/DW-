class_name RotSac
extends Combatant
## One of the Rotbloom heart's spore sacs (GDD 19, step 10): the part that breaks. A swollen pod on
## the heart's flank that takes hits like an enemy; breaking it fills the heart's break gauge.

signal broken(sac: RotSac)

var kind := "Spore Sac"
var heart: Combatant
## The Blightheart's sacs: a bruised violet-green, not the Rotbloom's yellow-green.
var venom := false
## Its `SiegeKit` model (the Door Core sets its own capacitor and coil).
var art_key := "rot_heart/sac"


func setup(p_heart: Combatant, p_hp: float, p_level: int) -> void:
	heart = p_heart
	team = 1
	level = p_level
	add_to_group("enemies")
	var s := StatBlock.new()
	s.hp = maxf(p_hp, 1.0)
	s.defense = p_heart.stats.defense * 0.5
	s.spirit = p_heart.stats.spirit * 0.5
	set_stats(s)
	hit_size = 0.9
	var tint := Color(0.35, 0.5, 0.16)
	var glow := Color(0.5, 0.8, 0.2)
	if venom:
		tint = Color(0.38, 0.22, 0.46)
		glow = Color(0.55, 0.85, 0.35)
	build_body(tint, 0.8, 1.6)
	body_mesh.position.y = 1.0
	var model_mesh := SiegeKit.mesh(art_key, SiegeKit.VENOM if venom else (SiegeKit.AMBER if art_key.begins_with("door_core") else SiegeKit.ROT))
	if model_mesh != null:
		body_mesh.mesh = model_mesh
		body_mesh.material_override = null
		_body_parts[1].visible = false   # the gray box's nose
		return
	var sm := SphereMesh.new()
	sm.radius = 0.85
	sm.height = 1.7
	body_mesh.mesh = sm
	body_mesh.material_override = EnvMaterials.flat(tint, glow, 0.6, 0.5).duplicate()


func _process(delta: float) -> void:
	super(delta)
	if body_mesh and body_mesh.material_override == null:
		SiegeKit.flash(body_mesh, _flash_timer > 0.0)


func ward_ref_hp() -> float:
	return max_hp * 0.5


func _on_died() -> void:
	remove_from_group("enemies")
	broken.emit(self)
	if is_inside_tree():
		Sfx.play("core_cap" if art_key.begins_with("door_core") else "sac_pop", global_position + Vector3(0, 1.0, 0), -1.0, 1.0)
		ImpactFx.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Vector3.UP, Color(0.6, 0.9, 0.25), 12)
	queue_free()
