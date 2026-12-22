class_name RotCache
extends Chest
## A rot cache (GDD 19, step 10): a chest that grows at a maw when the siege is won. Richer loot if
## that maw's lane never leaked. The scene rolls the loot when it opens (`Chest.used`).

var lane_i := 0
var clean := false
## Region 3: scrap round the chest, not a husk.
var lab := false


func _ready() -> void:
	super()
	loot_table = "hidden_chest" if clean else "chest"
	var kit := "lab_cache" if lab else "rot_cache"
	if SiegeKit.place(self, kit + "/husk") != null:   # a split husk round the chest: sap-lit, or grown with clear crystal
		SiegeKit.place(self, "rot_cache/clean" if clean else kit + "/sap", SiegeKit.CLEAR, false)
		return
	# Green rot-glow round the lid; a clean lane's cache glows blue-white too (friendly: you held it).
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	ring.mesh = tm
	var c := Color(0.5, 0.85, 1.0) if clean else Color(0.55, 0.8, 0.25)
	ring.material_override = EnvMaterials.flat(c * 0.6, c, 1.4)
	ring.position.y = 0.1
	add_child(ring)


func prompt() -> String:
	return "open the rot cache%s" % (" (a clean lane: richer)" if clean else "")
