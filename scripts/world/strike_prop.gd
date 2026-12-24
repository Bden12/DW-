class_name StrikeProp
extends Node3D
## Step 513: something in an event you answer with a blow. Swings reach it ("breakables"), and so do
## rounds, spells and blasts (ShotBreak.GROUP), so every weapon can play every event. It rocks on each
## hit and is gone from both groups while `live` is false. The look hangs on it as children.

signal struck(left: int)
signal broken

var hits := 3
var radius := 0.8
var height := 1.6
## The word over the blow that finishes it.
var note := "smashed!"
var sound := "strike_metal"
var break_sound := "crystal_shatter"
var pitch := 1.0
var live := true: set = set_live


static func make(parent: Node3D, at: Vector3, p_hits: int, p_radius: float, p_sound := "strike_metal") -> StrikeProp:
	var s := StrikeProp.new()
	s.hits = p_hits
	s.radius = p_radius
	s.sound = p_sound
	s.position = at
	parent.add_child(s)
	return s


func _ready() -> void:
	set_live(live)


func set_live(on: bool) -> void:
	live = on
	for g in [&"breakables", ShotBreak.GROUP]:
		if on and not is_in_group(g):
			add_to_group(g)
		elif not on and is_in_group(g):
			remove_from_group(g)


func surface_distance(from: Vector3) -> float:
	var c := WorldPos.of(self)
	return maxf(Vector2(from.x - c.x, from.z - c.z).length() - radius, 0.0)


func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
	if not live:
		return false
	var c := WorldPos.of(self)
	var q := Geometry3D.get_closest_point_to_segment(Vector3(c.x, from.y, c.z), from, to)
	return Vector2(q.x - c.x, q.z - c.z).length() <= radius + pad and q.y <= c.y + height + pad


func break_note() -> String:
	return note


func strike() -> bool:
	if not live:
		return false
	hits -= 1
	var at := WorldPos.of(self) + Vector3(0, height * 0.5, 0)
	if hits <= 0:
		set_live(false)
		if is_inside_tree():
			Sfx.play(break_sound, at, -1.0, pitch)
		broken.emit()
		return true
	if is_inside_tree():
		Sfx.play(sound, at, -4.0, pitch)
		var tw := create_tween()
		tw.tween_property(self, "rotation:z", 0.09 * (1.0 if hits % 2 else -1.0), 0.05)
		tw.tween_property(self, "rotation:z", 0.0, 0.14)
	struck.emit(hits)
	return false
