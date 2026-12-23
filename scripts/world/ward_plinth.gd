class_name WardPlinth
extends Interactable
## A ward plinth (GDD 19): a cracked stone circle with a blue rune. Interact to build a ward, then
## to upgrade, fork or sell it. The choices come from `GateSiege.plinth_items`, shown in the menu.

var siege: GateSiege
var index := -1


func _ready() -> void:
	talk_range = 2.6
	if SiegeKit.place(self, "plinth/stone") != null:
		SiegeKit.place(self, "plinth/rune", SiegeKit.RUNE, false)
		return
	var stone := EnvMaterials.flat(Color(0.4, 0.41, 0.44))
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.5
	cm.bottom_radius = 1.6
	cm.height = 0.3
	disc.mesh = cm
	disc.material_override = stone
	disc.position.y = 0.1
	add_child(disc)
	var rune := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.85
	tm.outer_radius = 1.05
	rune.mesh = tm
	rune.material_override = EnvMaterials.flat(Color(0.3, 0.6, 1.0), Color(0.3, 0.65, 1.0), 1.6)
	rune.position.y = 0.27
	add_child(rune)


func prompt() -> String:
	if siege == null:
		return ""
	return siege.plinth_prompt(index)


func interact(p: PlayerController) -> void:
	if siege == null:
		return
	siege.open_plinth(index, p)
	used.emit(p)
