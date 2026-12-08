class_name Minimap
extends Control
## Corner minimap (GDD 09, fixing the original's lack of a map). Rooms and paths are revealed
## as you come near them and stay revealed for the run. It turns with the camera so "up"
## is always the way the camera faces. Shows you (arrow), enemies (red), bosses (big red),
## chests, the shrine, locked doors, stalls and the return portal.

const PX_PER_M := 2.6
const REVEAL_MARGIN := 7.0
const KIND_COLORS := {"camp": Color(0.45, 0.55, 0.4), "path": Color(0.42, 0.44, 0.5),
	"room": Color(0.5, 0.52, 0.6), "boss": Color(0.6, 0.38, 0.42)}
const ICON_COLORS := {"chest": Color(1.0, 0.8, 0.3), "shrine": Color(0.4, 1.0, 1.0),
	"door": Color(0.6, 0.65, 1.0), "shop": Color(0.6, 0.9, 0.5), "portal": Color(0.5, 1.0, 0.9)}

var player: Node3D
var rig: CameraRig
## Shared with the level: {"rect": Rect2, "kind": String, "seen": bool}
var rects: Array = []


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	var p := Vector2(player.global_position.x, player.global_position.z)
	for r in rects:
		if not r.seen and r.rect.grow(REVEAL_MARGIN).has_point(p):
			r.seen = true
	queue_redraw()


## How much of the map has been seen (0..1); used by tests.
func explored_share() -> float:
	if rects.is_empty():
		return 0.0
	return rects.filter(func(r): return r.seen).size() / float(rects.size())


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.07, 0.72))
	if not is_instance_valid(player):
		return
	var center := size * 0.5
	var yaw: float = rig.rotation.y if is_instance_valid(rig) else 0.0
	var origin := Vector2(player.global_position.x, player.global_position.z)
	# World (x, z) → map: relative to the player, scaled, turned so the camera's forward is up.
	draw_set_transform(center, yaw, Vector2(PX_PER_M, PX_PER_M))
	for r in rects:
		if r.seen:
			var rr: Rect2 = r.rect
			draw_rect(Rect2(rr.position - origin, rr.size), KIND_COLORS.get(r.kind, Color.GRAY))
	for n in get_tree().get_nodes_in_group("interactables"):
		var icon: String = n.map_icon()
		if icon == "" or not _revealed(n.global_position):
			continue
		var at := Vector2(n.global_position.x, n.global_position.z) - origin
		draw_rect(Rect2(at - Vector2(1.1, 1.1), Vector2(2.2, 2.2)), ICON_COLORS.get(icon, Color.WHITE))
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_dead() or not _revealed(e.global_position):
			continue
		var at := Vector2(e.global_position.x, e.global_position.z) - origin
		var big: bool = e is Enemy and e.boss_rank != ""
		draw_circle(at, 1.9 if big else 0.8, Color(1.0, 0.25, 0.2))
	# The player: an arrow pointing where the creature faces.
	var f: Vector3 = -player.global_transform.basis.z
	var dir := Vector2(f.x, f.z).normalized()
	var side := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([dir * 2.2, -dir * 1.2 + side * 1.3, -dir * 1.2 - side * 1.3]),
		Color(1.0, 0.75, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.3, 0.75, 0.85), false, 2.0)


func _revealed(p: Vector3) -> bool:
	var v := Vector2(p.x, p.z)
	for r in rects:
		if r.seen and r.rect.grow(1.0).has_point(v):
			return true
	return false
