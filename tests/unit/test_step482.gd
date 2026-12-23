extends TestCase
## Step 482: a rush in lanes (LaneRush) always ends. With its back to nothing but a wall, and you between it and the wall a few degrees
## off straight, the lane is only centimetres long; it used to wait for ever to run it.

const DT := 1.0 / 60.0
const RUSHES := {"Tolmarrow": "roll", "Bellwether": "drive", "Lode Warden": "rush", "Wickgulper": "lunge"}

var _stage: Node3D


func _root() -> Node:
	if not is_instance_valid(_stage):
		_stage = Node3D.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(_stage)
	return _stage


## The boss against the north wall, you `deg` degrees off straight behind it. True if its rush opens it (or is over) in good time.
func _ends(kind: String, deg: float) -> bool:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.set_physics_process(false)
	pc.max_hp = 1.0e7
	pc.hp = pc.max_hp
	var e: Enemy = SliceContent.make_enemy(kind)
	e.setup(kind, 40, Enums.Variant.NORMAL, 7, Enums.Mode.NORMAL)
	_root().add_child(e)
	e.set_physics_process(false)
	if kind == "Lode Warden":
		var h := LodeHall.new()
		h.light = DeepLight.new()
		h.add_child(h.light)
		_root().add_child(h)
		e.set_hall(h)
	elif kind == "Wickgulper":
		var l := GulperLair.new()
		l.light = DeepLight.new()
		l.add_child(l.light)
		_root().add_child(l)
		l.set_physics_process(false)
		e.set_lair(l)
	e.target = pc
	e._physics_process(0.0)
	e.global_position = e.move_clamp(Vector3(0, 0, -100))
	pc.global_position = e.global_position + Vector3(0, 0, -2.6).rotated(Vector3.UP, deg_to_rad(deg))
	e.set("_last_at", e.global_position)
	check(e.use(RUSHES[kind]), "%s starts its %s" % [kind, RUSHES[kind]])
	var rush := e._cur as LaneRush
	var out := false
	for i in 900:
		if not rush.is_running() or rush.is_open():
			out = true
			break
		e._physics_process(DT)
	if e.has_method("clear_arena"):
		e.clear_arena()
	_stage.free()
	return out


func test_a_rush_into_the_wall_behind_you_still_ends() -> void:
	for kind in RUSHES:
		var froze := []
		for deg in [0.0, 2.0, 3.0, 4.0, 5.0, 6.0, 8.0, -4.0]:
			if not _ends(kind, deg):
				froze.append(deg)
		eq(froze, [], "%s froze at these degrees" % kind)
