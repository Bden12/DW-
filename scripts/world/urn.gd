class_name Urn
extends Node3D
## A barnacled clay urn (step 40, GDD 17 F): treasure-room clutter you can smash. Any melee blow
## breaks it (a crack, shards, a slosh of brine), and a few coins (now and then an item: the
## "urn" drop table) spill out; the scene drops them (`smashed`). A Tidepot, the mimic, waits
## among them looking just like one (build_look, SpawnStyle's "urn" disguise). A sharp eye tells
## them apart: the mimic breathes, gurgles now and then and drips brine from its lip; a real urn
## is still and dry.

signal smashed(urn: Urn)

## Fired clay with a sea-green patina on the lip and the barnacles of a long time under water.
const CLAY := Color(0.6, 0.39, 0.27)
const PATINA := Color(0.55, 0.75, 0.68)
const BAND := Color(0.22, 0.13, 0.09)
const BARNACLE := Color(0.82, 0.78, 0.68)
## Its belly's radius (blows reach it from this far out).
const RADIUS := 0.42
const SHARD := Color(0.55, 0.36, 0.25)

var is_broken := false
## Picks the barnacles and the lean, so a row of urns isn't identical.
var look_seed := 0
var _look: Node3D

static var _mats := {}


func _ready() -> void:
	add_to_group("breakables")
	add_to_group("urns")
	_look = build_look(self, look_seed)


## The urn's look (no collision): a round belly on a foot, painted bands, a neck and a patinated
## lip, barnacles. The neck and lip are a child named "Lip" (a mimic's lip twitches).
static func build_look(parent: Node3D, p_seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var root := Node3D.new()
	root.name = "UrnLook"
	parent.add_child(root)
	root.rotation.y = rng.randf() * TAU
	_piece(root, "sphere", Vector3(0.8, 0.78, 0.8), Vector3(0, 0.46, 0), CLAY)        # belly
	_piece(root, "cylinder", Vector3(0.44, 0.1, 0.44), Vector3(0, 0.05, 0), BAND)      # foot
	_piece(root, "cylinder", Vector3(0.79, 0.05, 0.79), Vector3(0, 0.6, 0), BAND)      # bands
	_piece(root, "cylinder", Vector3(0.8, 0.045, 0.8), Vector3(0, 0.3, 0), PATINA)
	var lip := Node3D.new()
	lip.name = "Lip"
	lip.position = Vector3(0, 0.78, 0)
	root.add_child(lip)
	_piece(lip, "cylinder", Vector3(0.36, 0.24, 0.36), Vector3(0, 0.05, 0), CLAY)      # neck
	_piece(lip, "cylinder", Vector3(0.48, 0.07, 0.48), Vector3(0, 0.19, 0), PATINA)    # lip
	_piece(lip, "cylinder", Vector3(0.26, 0.02, 0.26), Vector3(0, 0.225, 0), BAND)     # the dark mouth
	for i in 4:
		var a := rng.randf() * TAU
		var y := rng.randf_range(0.25, 0.65)
		var r := 0.4 * sqrt(maxf(0.0, 1.0 - pow((y - 0.46) / 0.39, 2.0)))
		_piece(root, "sphere", Vector3.ONE * rng.randf_range(0.07, 0.11), Vector3(sin(a) * r, y, cos(a) * r), BARNACLE)
	return root


static func _piece(parent: Node3D, kind: String, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	if kind == "sphere":
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 16
		sm.rings = 8
		m.mesh = sm
	else:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.5
		cm.bottom_radius = 0.5
		cm.height = 1.0
		cm.radial_segments = 16
		m.mesh = cm
	m.scale = size
	m.position = pos
	var key := color.to_html()
	if not _mats.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.85
		_mats[key] = mat
	m.material_override = _mats[key]
	parent.add_child(m)
	return m


## How far a blow from `from` has to reach to touch it.
func surface_distance(from: Vector3) -> float:
	return maxf(Vector2(from.x - global_position.x, from.z - global_position.z).length() - RADIUS, 0.0)


## A melee blow: it breaks (true).
func strike() -> bool:
	if is_broken:
		return false
	is_broken = true
	remove_from_group("breakables")
	Sfx.play("urn_smash", global_position + Vector3(0, 0.5, 0))
	ImpactFx.burst(get_parent(), global_position + Vector3(0, 0.5, 0), Vector3.UP, SHARD, 10)
	ImpactFx.burst(get_parent(), global_position + Vector3(0, 0.2, 0), Vector3.UP, Color(0.7, 0.85, 0.95), 6)
	if _look:
		_look.queue_free()
		_look = null
	# What's left: a ring of shards on the floor.
	var rng := RandomNumberGenerator.new()
	rng.seed = look_seed + 7
	for i in 5:
		var a := TAU * i / 5.0 + rng.randf() * 0.6
		var s := _piece(self, "sphere", Vector3(0.18, 0.05, 0.13), Vector3(cos(a), 0.03, sin(a)) * rng.randf_range(0.2, 0.45), CLAY)
		s.position.y = 0.03
		s.rotation.y = rng.randf() * TAU
	smashed.emit(self)
	return true


## The word that pops up when a blow breaks it.
func break_note() -> String:
	return "smash"
