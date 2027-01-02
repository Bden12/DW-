class_name WagerCup
extends Node3D
## The cup beside the camp's Wager table (step 736): your best wave on any mode. Bronze, silver, gold, then aether
## (Tuning.WAGER_CUP_WAVES); each is taller than the last and wears one more band, and the plate says the wave.

const METALS := [Color(0.66, 0.4, 0.22), Color(0.72, 0.76, 0.82), Color(1.0, 0.78, 0.32), Color(0.45, 0.9, 1.0)]
const NAMES := ["Bronze", "Silver", "Gold", "Aether"]

var tier := -1
var plate: Label3D
var _cup := Node3D.new()


func _init() -> void:
	name = "WagerCup"
	visible = false
	plate = Label3D.new()
	plate.name = "WagerCupPlate"
	plate.font_size = 44
	plate.pixel_size = 0.0075
	plate.outline_size = 6
	plate.modulate = UiStyle.AQUA
	plate.position = Vector3(0, 0.34, 0.72)   # lying back before the stone, so the camera over you reads it
	plate.rotation.x = -0.9
	add_child(plate)
	add_child(_cup)


## [your best wave, the mode it was on]; a tie goes to the harder mode.
static func best(p: PlayerProgress) -> Array:
	var out := [0, 0]
	if p != null:
		for m in p.wager_best.size():
			if p.wager_best[m] > 0 and p.wager_best[m] >= out[0]:
				out = [p.wager_best[m], m]
	return out


## Which cup a best wave has earned, -1 = none yet.
static func tier_of(wave: int) -> int:
	return Tuning.WAGER_CUP_WAVES.filter(func(n): return wave >= n).size() - 1


## "Silver cup  ·  gold at wave 20".
static func words(p: PlayerProgress) -> String:
	var t := tier_of(best(p)[0])
	var mine := "No cup yet" if t < 0 else "%s cup" % NAMES[t]
	return mine if t + 1 >= NAMES.size() else "%s  ·  %s at wave %d" % [mine, String(NAMES[t + 1]).to_lower(), Tuning.WAGER_CUP_WAVES[t + 1]]


func refresh(p: PlayerProgress) -> void:
	var b := best(p)
	var t := tier_of(b[0])
	visible = t >= 0
	plate.text = "Wave %d\n%s" % [b[0], Enums.MODE_NAMES[b[1]]]
	if t != tier:
		tier = t
		_build()


func _build() -> void:
	for c in _cup.get_children():
		_cup.remove_child(c)
		c.queue_free()
	if tier < 0:
		return
	var alloy := EnvMaterials.flat(Color(0.33, 0.35, 0.4))
	_part(0.4, 0.4, 0.8, 0.4, alloy, 6)
	_part(0.46, 0.46, 0.08, 0.8, EnvMaterials.flat(Color(0.2, 0.22, 0.26)), 6)
	var col: Color = METALS[tier]
	var metal := EnvMaterials.flat(col, col if tier == 3 else col * 0.25, 1.1 if tier == 3 else 0.5, 0.3, 0.7 if tier < 3 else 0.0)
	var k := 0.85 + 0.15 * tier
	var base := 0.84
	_part(0.2 * k, 0.24 * k, 0.07, base + 0.035, metal)
	_part(0.05 * k, 0.07 * k, 0.24 * k, base + 0.07 + 0.12 * k, metal)
	var bowl := base + 0.07 + 0.24 * k
	_part(0.3 * k, 0.1 * k, 0.4 * k, bowl + 0.2 * k, metal)
	for side in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.outer_radius = 0.14 * k
		tor.inner_radius = 0.1 * k
		ear.mesh = tor
		ear.material_override = metal
		ear.rotation.x = PI / 2.0
		ear.position = Vector3(side * 0.28 * k, bowl + 0.24 * k, 0)
		_cup.add_child(ear)
	for i in tier + 1:   # one band for bronze, four for aether
		var band := MeshInstance3D.new()
		var r := lerpf(0.13, 0.28, (i + 1) / 5.0) * k
		var ring := TorusMesh.new()
		ring.outer_radius = r + 0.03
		ring.inner_radius = r - 0.02
		band.mesh = ring
		band.material_override = metal
		band.position.y = bowl + (0.06 + 0.08 * i) * k
		_cup.add_child(band)


func _part(top: float, bottom: float, height: float, y: float, mat: Material, sides: int = 20) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = sides
	m.mesh = c
	m.material_override = mat
	m.position.y = y
	_cup.add_child(m)
