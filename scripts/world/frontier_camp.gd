class_name FrontierCamp
extends Node3D
## The Frontier Camp: the game's hub, a standalone walled outpost loaded on its own (never in
## the tree together with a region's field or dungeon). The stalls (shops, Shardkeeper, Forge,
## Evolution Shrine, Mode Stone) stand round it and the Realm Portal on its north side takes you
## to a region's field area. Dungeons aren't on the portal: you walk to them through their field.
## The look (art README 6, Camp): an aether-tech outpost. Alloy deck and wall plating with glowing
## aether conduits, pylons with light strips, kiosk stalls with holo signs in their menu colour,
## a holo table at the centre, cargo by the walls, and the station's towers beyond the north wall.

## Far from any region's ground, so nothing of one could ever show here.
const ORIGIN := Vector3(0, 0, 1000)
const SIZE := Vector2(22, 12)
const RECT := Rect2(ORIGIN.x - 11.0, ORIGIN.z - 6.0, 22, 12)
## Where you stand on arrival (in front of the portal, facing in).
const SPAWN := Vector3(ORIGIN.x, 0.1, ORIGIN.z - 1.5)
const WALL_H := 2.5
## Colours. The glow is aether blue (blue: safe and friendly); nothing glows red.
const THEME := {
	"deck": Color(0.5, 0.54, 0.58), "deck_dark": Color(0.43, 0.47, 0.52),
	"wall": Color(0.46, 0.5, 0.56), "wall_dark": Color(0.36, 0.4, 0.46),
	"apron": Color(0.27, 0.3, 0.34), "apron_dark": Color(0.23, 0.26, 0.3),
	"trim": Color(0.2, 0.22, 0.26), "glow": Color(0.3, 0.75, 1.0),
	"cargo": [Color(0.36, 0.46, 0.56), Color(0.62, 0.6, 0.52), Color(0.32, 0.4, 0.38)],
	"tower": Color(0.24, 0.27, 0.32),
}

var vendors: Array[Vendor] = []
var portal: RealmPortal
## The four perimeter walls (collision), for tests.
var walls: Array[StaticBody3D] = []
var _deck: ShaderMaterial
var _plate: ShaderMaterial
var _trim: StandardMaterial3D
var _glow: StandardMaterial3D


func _ready() -> void:
	_deck = EnvMaterials.tech_panel(THEME.deck, THEME.deck_dark, THEME.glow, 2.0, 0.1, 2.2, 0.28)
	_plate = EnvMaterials.tech_panel(THEME.wall, THEME.wall_dark, THEME.glow, 1.25, 0.0, 0.0, 0.4)
	_trim = EnvMaterials.flat(THEME.trim, Color.BLACK, 0.0, 0.4, 0.2)
	_glow = EnvMaterials.flat(THEME.glow, THEME.glow, 2.6)
	var c := ORIGIN
	LevelGeometry.floor_rect(self, c, SIZE, THEME.deck, _deck)
	_build_apron()
	_build_walls()
	_build_centre()
	_build_cargo()
	_build_towers()
	var stalls := [
		[&"shardkeeper", "Shardkeeper", Color(0.3, 0.8, 0.9), c + Vector3(0, 0, 4.5), 0.0],
		[&"forge", "Forge", Color(0.9, 0.55, 0.25), c + Vector3(-4.5, 0, 4.5), 0.0],
		[&"evolution", "Evolution Shrine", Color(0.95, 0.8, 0.4), c + Vector3(4.5, 0, 4.5), 0.0],
		[&"modes", "Mode Stone", Color(0.75, 0.55, 0.95), c + Vector3(5.0, 0, -4.7), PI],
		[&"disk_shop", "Disk Shop", Color(0.4, 0.8, 0.4), c + Vector3(-8.5, 0, 3), PI / 2],
		[&"chip_shop", "Chip Shop", Color(0.4, 0.9, 0.8), c + Vector3(-8.5, 0, -2.5), PI / 2],
		[&"armory", "Armory", Color(0.75, 0.6, 0.4), c + Vector3(8.5, 0, 3), -PI / 2],
		# Steel blue, not red: a red glow would read as danger.
		[&"arms_dealer", "Arms Dealer", Color(0.62, 0.72, 0.95), c + Vector3(8.5, 0, -2.5), -PI / 2],
	]
	for st in stalls:
		var v := Vendor.new()
		v.vendor_id = st[0]
		v.display_name = st[1]
		v.color = st[2]
		v.position = st[3]
		v.rotation.y = st[4]
		add_child(v)
		vendors.append(v)
	portal = RealmPortal.new()
	portal.tech = true
	portal.position = c + Vector3(0, 0, -4.9)
	add_child(portal)


## The camp as a minimap shape (always fully seen).
static func map_rects() -> Array:
	return [{"rect": RECT, "kind": "camp", "seen": true}]


## A box that's only seen (no collision).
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


## The station deck the camp sits on, so the ground carries on past the walls.
func _build_apron() -> void:
	var apron := EnvMaterials.tech_panel(THEME.apron, THEME.apron_dark, THEME.glow, 4.0, 0.06, 1.8, 0.35)
	_mesh(ORIGIN + Vector3(0, -0.56, 0), Vector3(90, 1.0, 70), apron, false)


func _build_walls() -> void:
	var c := ORIGIN
	var hx := SIZE.x * 0.5
	var hz := SIZE.y * 0.5
	var t := 1.0
	var sides := [
		[Vector3(0, 0, -hz - t * 0.5), Vector3(SIZE.x + t * 2, WALL_H, t)],
		[Vector3(0, 0, hz + t * 0.5), Vector3(SIZE.x + t * 2, WALL_H, t)],
		[Vector3(hx + t * 0.5, 0, 0), Vector3(t, WALL_H, SIZE.y)],
		[Vector3(-hx - t * 0.5, 0, 0), Vector3(t, WALL_H, SIZE.y)],
	]
	for s in sides:
		var at: Vector3 = c + s[0] + Vector3(0, WALL_H * 0.5, 0)
		walls.append(LevelGeometry.box(self, at, s[1], THEME.wall, _plate))
		# A dark cap and a thin conduit along the top.
		var sz: Vector3 = s[1]
		_mesh(at + Vector3(0, WALL_H * 0.5 + 0.06, 0), Vector3(sz.x + 0.1, 0.12, sz.z + 0.1), _trim)
		var line := Vector3(sz.x - 0.5, 0.04, 0.08) if sz.x > sz.z else Vector3(0.08, 0.04, sz.z - 0.5)
		_mesh(at + Vector3(0, WALL_H * 0.5 + 0.13, 0), line, _glow, false)
	# Pylons at the corners and along the walls, each with a light strip facing in.
	for x in [-hx - 0.5, -hx * 0.5, hx * 0.5, hx + 0.5]:
		for z in [-hz - 0.5, hz + 0.5]:
			_pylon(c + Vector3(x, 0, z), Vector3(0, 0, -signf(z)))
	for x in [-hx - 0.5, hx + 0.5]:
		_pylon(c + Vector3(x, 0, 0), Vector3(-signf(x), 0, 0))


func _pylon(at: Vector3, inward: Vector3) -> void:
	_mesh(at + Vector3(0, 1.75, 0), Vector3(1.3, 3.5, 1.3), _plate)
	_mesh(at + Vector3(0, 3.55, 0), Vector3(1.5, 0.15, 1.5), _trim)
	_mesh(at + Vector3(0, 3.7, 0), Vector3(0.5, 0.18, 0.5), _glow, false)
	var face := at + inward * 0.66
	var strip := Vector3(0.12, 2.4, 0.04) if absf(inward.z) > 0.5 else Vector3(0.04, 2.4, 0.12)
	_mesh(face + Vector3(0, 1.75, 0), strip, _glow, false)


## A ring of light set into the deck and a holo table at the centre.
func _build_centre() -> void:
	var c := ORIGIN + Vector3(0, 0, 0.8)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.9
	tm.outer_radius = 3.05
	tm.rings = 48
	ring.mesh = tm
	ring.scale = Vector3(1, 0.05, 1)
	ring.position = c + Vector3(0, 0.005, 0)
	ring.material_override = EnvMaterials.flat(THEME.glow, THEME.glow, 1.6)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	# The table: a short pedestal (solid) with a turning hologram of a crystal above it.
	var body := LevelGeometry.box(self, c + Vector3(0, 0.45, 0), Vector3(1.1, 0.9, 1.1), THEME.wall, _plate)
	body.rotation.y = PI / 4
	_mesh(c + Vector3(0, 0.93, 0), Vector3(1.0, 0.06, 1.0), _glow, false).rotation.y = PI / 4
	var holo := MeshInstance3D.new()
	var prism := CylinderMesh.new()
	prism.top_radius = 0.0
	prism.bottom_radius = 0.32
	prism.height = 0.55
	prism.radial_segments = 6
	holo.mesh = prism
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color(THEME.glow.r, THEME.glow.g, THEME.glow.b, 0.45)
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.emission_enabled = true
	hm.emission = THEME.glow
	hm.emission_energy_multiplier = 1.5
	holo.material_override = hm
	holo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holo.position = c + Vector3(0, 1.45, 0)
	add_child(holo)
	# Its lower half: the same point, upside down (a double-ended crystal).
	var low := MeshInstance3D.new()
	low.mesh = prism
	low.material_override = hm
	low.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	low.rotation.x = PI
	low.position = Vector3(0, -0.55, 0)
	holo.add_child(low)
	holo.create_tween().set_loops().tween_property(holo, "rotation:y", TAU, 6.0).from(0.0)
	var light := OmniLight3D.new()
	light.light_color = THEME.glow
	light.light_energy = 1.2
	light.omni_range = 5.0
	light.position = c + Vector3(0, 1.6, 0)
	add_child(light)


## Cargo crates stacked by the walls, clear of the stalls and the portal.
func _build_cargo() -> void:
	var c := ORIGIN
	var spots := [
		[Vector3(-6.3, 0, -5.0), Vector3(1.4, 1.1, 1.1), 0.0], [Vector3(-7.7, 0, -5.1), Vector3(1.1, 0.9, 0.9), 0.15],
		[Vector3(-6.9, 1.1, -5.0), Vector3(0.9, 0.7, 0.8), -0.2],
		[Vector3(-10.0, 0, 5.1), Vector3(0.9, 0.9, 0.9), 0.3], [Vector3(10.0, 0, 5.1), Vector3(0.9, 1.1, 0.9), -0.25],
		[Vector3(2.7, 0, 5.3), Vector3(1.0, 0.8, 0.7), 0.1], [Vector3(-2.6, 0, 5.3), Vector3(0.8, 0.9, 0.7), -0.1],
	]
	for i in spots.size():
		var s: Array = spots[i]
		var size: Vector3 = s[1]
		var col: Color = THEME.cargo[i % THEME.cargo.size()]
		var mat := EnvMaterials.flat(col, Color.BLACK, 0.0, 0.55, 0.1)
		var body := LevelGeometry.box(self, c + s[0] + Vector3(0, size.y * 0.5, 0), size, col, mat)
		body.rotation.y = s[2]
		# Corner bands and a small status light (blue: all's well).
		var band := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(size.x + 0.04, 0.08, size.z + 0.04)
		band.mesh = bm
		band.material_override = _trim
		band.position = Vector3(0, size.y * 0.5 - 0.12, 0)
		body.add_child(band)
		var lamp := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.14, 0.08, 0.02)
		lamp.mesh = lm
		lamp.material_override = _glow
		lamp.position = Vector3(size.x * 0.3, size.y * 0.15, size.z * 0.5 + 0.01)
		body.add_child(lamp)


## The station beyond the north wall: tall dark towers with lit windows and beacons, seen over
## the wall from the camp (the camera faces north, so they never hide the play area).
func _build_towers() -> void:
	var mat := EnvMaterials.tech_panel(THEME.tower, THEME.apron_dark, THEME.glow, 1.5, 0.22, 1.8, 0.4)
	var towers := [
		[Vector3(-14, 0, -16), Vector3(5, 14, 5)], [Vector3(-5, 0, -22), Vector3(4, 22, 4)],
		[Vector3(6, 0, -18), Vector3(6, 11, 5)], [Vector3(16, 0, -24), Vector3(5, 18, 5)],
		[Vector3(-24, 0, -12), Vector3(4, 8, 6)], [Vector3(25, 0, -10), Vector3(5, 7, 5)],
	]
	for t in towers:
		var size: Vector3 = t[1]
		var at: Vector3 = ORIGIN + t[0]
		_mesh(at + Vector3(0, size.y * 0.5, 0), size, mat)
		_mesh(at + Vector3(0, size.y + 0.15, 0), Vector3(size.x + 0.3, 0.3, size.z + 0.3), _trim)
		_mesh(at + Vector3(0, size.y + 0.9, 0), Vector3(0.2, 1.2, 0.2), _trim)
		_mesh(at + Vector3(0, size.y + 1.55, 0), Vector3(0.3, 0.3, 0.3), _glow, false)
