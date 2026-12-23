class_name Shrine
extends Interactable
## A checkpoint shrine (GDD 09): restores HP and MP, cures statuses, and becomes where a
## knock-out sends you for the rest of the run. Once you've rested, using it again also opens
## the evolution page (the scene listens for `evolve_requested`). Saving here comes later.

signal evolve_requested(player: PlayerController)

var rested := false


func _ready() -> void:
	LevelGeometry.box(self, Vector3(0, 0.25, 0), Vector3(2.4, 0.5, 2.4), Color(0.55, 0.6, 0.7))
	var crystal := MeshInstance3D.new()
	var m := PrismMesh.new()
	m.size = Vector3(0.8, 1.6, 0.8)
	crystal.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.95, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.9, 1.0)
	mat.emission_energy_multiplier = 1.2
	crystal.material_override = mat
	crystal.position.y = 1.5
	add_child(crystal)
	crystal.create_tween().set_loops().tween_property(crystal, "rotation:y", TAU, 4.0).from(0.0)
	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 0.9, 1.0)
	light.light_energy = 2.0
	light.omni_range = 6.0
	light.position.y = 2.0
	add_child(light)
	Interactable.label(self, "Shrine", Color(0.6, 0.95, 1.0), 3.0)


func prompt() -> String:
	return "rest / evolve at the shrine" if rested else "rest at the shrine"


func interact(p: PlayerController) -> void:
	p.hp = p.max_hp
	p.healed.emit(p.max_hp)
	p.caster.mp = p.caster.max_mp
	p.statuses.active.clear()
	p.popup_text("Restored", Color(0.5, 1.0, 0.9))
	if rested:
		evolve_requested.emit(p)
	rested = true
	used.emit(p)


func map_icon() -> String:
	return "shrine"
