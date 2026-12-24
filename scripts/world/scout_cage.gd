class_name ScoutCage
extends Interactable
## The caged scout's cage (step 68): stays shut while its guards stand; once they are down,
## HITS_TO_BREAK melee blows smash it and the scout inside cheers.

signal broken(cage: ScoutCage)

const HITS_TO_BREAK := 3
var hits := 0
var is_broken := false
## Asks the event whether the guards are down (the cage opens to blows only then).
var guard_down: Callable = Callable()
var prisoner: CreatureModel
var _bars: Node3D


func _ready() -> void:
	add_to_group("breakables")
	talk_range = 2.8
	prisoner = ModelLibrary.build(&"scout_wren", Color(0.4, 0.5, 0.4), Enums.Element.WATER)
	prisoner.position.y = 0.3
	add_child(prisoner)
	_bars = Node3D.new()
	add_child(_bars)
	for x in [-0.7, 0.0, 0.7]:
		LevelGeometry.box(_bars, Vector3(x, 1.2, 0.7), Vector3(0.1, 2.4, 0.1), Color(0.35, 0.33, 0.3))
		LevelGeometry.box(_bars, Vector3(x, 1.2, -0.7), Vector3(0.1, 2.4, 0.1), Color(0.35, 0.33, 0.3))
	LevelGeometry.box(_bars, Vector3(0, 2.4, 0), Vector3(1.6, 0.1, 1.6), Color(0.35, 0.33, 0.3))
	LevelGeometry.box(_bars, Vector3(0, 0.15, 0), Vector3(1.6, 0.3, 1.6), Color(0.4, 0.3, 0.2))


func is_unlocked() -> bool:
	return not guard_down.is_valid() or guard_down.call()


func prompt() -> String:
	if is_broken:
		return ""
	return "smash the cage" if is_unlocked() else "the cage is guarded: clear the pack first"


func needs_button() -> bool:
	return false


func surface_distance(p: Vector3) -> float:
	var local := to_local(p)
	return Vector2(maxf(absf(local.x) - 0.8, 0.0), maxf(absf(local.z) - 0.8, 0.0)).length()


## One melee hit. Returns true if this hit broke it.
func strike() -> bool:
	if is_broken or not is_unlocked():
		return false
	hits += 1
	if is_inside_tree():
		Sfx.play("strike_metal", global_position + Vector3(0, 1.2, 0), -3.0, 0.9 + 0.1 * hits)
		var tw := _bars.create_tween()
		tw.tween_property(_bars, "rotation:z", 0.07 * (1.0 if hits % 2 else -1.0), 0.05)
		tw.tween_property(_bars, "rotation:z", 0.0, 0.16)
	if hits < HITS_TO_BREAK:
		return false
	is_broken = true
	enabled = false
	remove_from_group("breakables")
	_fling_bars()
	prisoner.position.y = 0.0
	prisoner.trigger("cheer")
	broken.emit(self)
	return true


## The bars go (with their colliders: an unseen cage used to stay standing round the scout) and clatter away.
func _fling_bars() -> void:
	if is_inside_tree():
		Sfx.play("iron_burst", global_position + Vector3(0, 1.2, 0), 0.0)
		EventStage.thud(self, Vector3.ZERO, 1.6)
		for i in 8:
			var bar := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.1, 1.5, 0.1)
			bar.mesh = b
			bar.material_override = EnvMaterials.flat(Color(0.35, 0.33, 0.3))
			add_child(bar)
			var a := TAU * i / 8.0
			var out := Vector3(cos(a), 0, sin(a))
			bar.position = out * 0.8 + Vector3(0, 1.3, 0)
			var tw := bar.create_tween().set_parallel(true)
			tw.tween_property(bar, "position", out * (2.4 + 0.5 * (i % 3)) + Vector3(0, 0.08, 0), 0.5).set_ease(Tween.EASE_OUT)
			tw.tween_property(bar, "rotation", Vector3(PI * 0.5, a, 0.6 * i), 0.5)
			tw.chain().tween_interval(4.0)
			tw.chain().tween_callback(bar.queue_free)
	_bars.queue_free()
	_bars = null


## Free: runs to `at` (this node's parent space) and waves you over.
func lead_to(at: Vector3) -> void:
	if not is_inside_tree() or prisoner == null:
		return
	var to := at - position
	var secs := maxf(to.length() / 4.2, 0.6)
	if prisoner is PersonModel:
		(prisoner as PersonModel).walk_toward = to.normalized()
	var tw := prisoner.create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(prisoner, "position", to, secs)
	tw.tween_callback(func():
		if prisoner is PersonModel:
			(prisoner as PersonModel).walk_toward = Vector3.ZERO
		prisoner.trigger("cheer"))
