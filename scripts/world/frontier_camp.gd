class_name FrontierCamp
extends Node3D
## The Frontier Camp: the game's hub, a standalone walled camp loaded on its own (never in
## the tree together with a region's field or dungeon). The stalls (shops, Shardkeeper, Forge,
## Evolution Shrine, Mode Stone) stand round it and the Realm Portal on its north side takes you
## to a region's field area. Dungeons aren't on the portal: you walk to them through their field.

## Far from any region's ground, so nothing of one could ever show here.
const ORIGIN := Vector3(0, 0, 1000)
const SIZE := Vector2(22, 12)
const RECT := Rect2(ORIGIN.x - 11.0, ORIGIN.z - 6.0, 22, 12)
## Where you stand on arrival (in front of the portal, facing in).
const SPAWN := Vector3(ORIGIN.x, 0.1, ORIGIN.z - 1.5)

var vendors: Array[Vendor] = []
var portal: RealmPortal


func _ready() -> void:
	var c := ORIGIN
	LevelGeometry.floor_rect(self, c, SIZE, LevelGeometry.FLOOR_COLOR,
		EnvMaterials.ground(SaltmereFlats.THEME.grass, SaltmereFlats.THEME.dry, SaltmereFlats.THEME.earth,
			SaltmereFlats.THEME.sand, null, Rect2(), 0.75))
	# Closed on every side: the only way out is the portal.
	LevelGeometry.room_walls(self, c, SIZE, {}, 5.0, Color(0.42, 0.33, 0.22))
	var stalls := [
		[&"shardkeeper", "Shardkeeper", Color(0.3, 0.8, 0.9), c + Vector3(0, 0, 4.5), 0.0],
		[&"forge", "Forge", Color(0.9, 0.55, 0.25), c + Vector3(-4.5, 0, 4.5), 0.0],
		[&"evolution", "Evolution Shrine", Color(0.95, 0.8, 0.4), c + Vector3(4.5, 0, 4.5), 0.0],
		[&"modes", "Mode Stone", Color(0.75, 0.55, 0.95), c + Vector3(5.0, 0, -4.7), PI],
		[&"disk_shop", "Disk Shop", Color(0.4, 0.8, 0.4), c + Vector3(-8.5, 0, 3), PI / 2],
		[&"chip_shop", "Chip Shop", Color(0.4, 0.9, 0.8), c + Vector3(-8.5, 0, -2.5), PI / 2],
		[&"armory", "Armory", Color(0.75, 0.6, 0.4), c + Vector3(8.5, 0, 3), -PI / 2],
		[&"arms_dealer", "Arms Dealer", Color(0.85, 0.45, 0.35), c + Vector3(8.5, 0, -2.5), -PI / 2],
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
	portal.position = c + Vector3(0, 0, -4.9)
	add_child(portal)


## The camp as a minimap shape (always fully seen).
static func map_rects() -> Array:
	return [{"rect": RECT, "kind": "camp", "seen": true}]
