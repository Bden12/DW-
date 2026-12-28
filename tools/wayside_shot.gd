extends SceneTree
## Step 564: a wayside from the game camera and a real ride of it (GDD 09 "Waysides"). Walks the player to
## one of the trip's waysides with the movement keys, lets the pads or the wind do their work and prints
## what was caught. With a PNG path it saves <out>_see (from a few metres off), <out>_ride (part way) and
## <out>_end; with "-" it only rides (headless is fine then).
##   tools/sh/render.sh wayside_shot <saltmere|gloamfen|aetherworks|skyreach> <launch|gust> out.png
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/wayside_shot.gd -- saltmere gust -

var arena: Node
var frames := 0
var key := "saltmere"
var want: StringName = &"launch"
var out_path := "-"
var way: Wayside
var phase := "see"
var _t := 0
var _shot := {}
var _held: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		key = args[0]
	if args.size() > 1:
		want = StringName(args[1])
	if args.size() > 2:
		out_path = args[2]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	arena.forced_field_hunt = 0
	arena.forced_field_events = ["", "", "", "", "", "", "", "", ""]
	arena.rng.seed = int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 4
	root.add_child(arena)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1:
		var def := RegionDef.by_key(key)
		if def.unlock_after != &"" and not arena.progress.dungeon_records.has(def.unlock_after):
			arena.progress.dungeon_records[def.unlock_after] = {"best_time": 600.0, "best_mode": 0}
		arena.travel_to_region(arena.player, def.id)
		return false
	if not is_instance_valid(arena.field):
		frames = 2
		return false
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	if frames < 10:
		return false
	if way == null:
		var picks: Array = arena.field.waysides.filter(func(w): return w.kind == want)
		if picks.is_empty():
			print("no %s wayside this trip" % want)
			return true
		picks.sort_custom(func(a, b): return a.points().size() > b.points().size())   # the longest first
		way = picks[int(OS.get_environment("PICK")) % picks.size()]
		for e in get_nodes_in_group("enemies"):
			e.queue_free()
		_place(player, _start() - _dir() * 5.0 + Vector3(0, 0.1, 0))
		print("%s %s at cell %s" % [key, want, arena.field.layout.cell_of(_start())])
		return false
	_t += 1
	match phase:
		"see":
			if _t == 70:
				_save("see")
				phase = "go"
				_t = 0
		"go":
			return _ride(player)
		"end":
			if _t == 30:
				_save("end")
				if way is WaysideLaunch:
					var line := way as WaysideLaunch
					print("RIDE launch: %d of %d shards, done %s, paid %d" % [line.got.count(true), line.got.size(), line.done, line.paid])
				else:
					var lane := way as WaysideGust
					print("RIDE gust: %d of %d lights, done %s, paid %d" % [lane.lit.count(true), lane.lit.size(), lane.done, lane.paid])
				return true
	return false


func _start() -> Vector3:
	return (way as WaysideLaunch).layout.pads[0] if way is WaysideLaunch else (way as WaysideGust).path[0]


func _dir() -> Vector3:
	var next: Vector3 = (way as WaysideLaunch).layout.pads[1] if way is WaysideLaunch else (way as WaysideGust).path[4]
	return (next - _start()).normalized()


func _place(player: PlayerController, at: Vector3) -> void:
	player.set_down(at)


func _ride(player: PlayerController) -> bool:
	var goal := Vector3.INF
	if way is WaysideLaunch:
		var line := way as WaysideLaunch
		var pads: Array = line.layout.pads
		if _t < 90 and Wayside.flat(player.global_position, pads[0]) > 0.5 and line.got.count(true) == 0:
			goal = pads[0]
		if not _shot.has("ride") and line.got.count(true) >= 2 and not player.is_on_floor():
			_save("ride")
		if line.done or _t > 600:
			phase = "end"
			_t = 0
	else:
		var lane := way as WaysideGust
		var i := lane.nearest(player.global_position)
		goal = lane.path[mini(i + 3, lane.path.size() - 1)]
		if not _shot.has("ride") and i >= lane.path.size() / 3:
			print("in the wind: speed x%.2f" % player.terrain_mult)
			_save("ride")
		if i >= lane.path.size() - 2 or _t > 600:
			goal = Vector3.INF
			phase = "end"
			_t = 0
	_steer(player, goal)
	return false


## Holds the movement keys toward `goal` (Vector3.INF lets go).
func _steer(player: PlayerController, goal: Vector3) -> void:
	for a in _held:
		Input.action_release(a)
	_held.clear()
	if goal == Vector3.INF:
		return
	var d := goal - player.global_position
	d.y = 0.0
	if d.length() < 0.15:
		return
	d = d.normalized()
	var x: float = d.dot(arena.rig.to_world(Vector2(1, 0)))
	var y: float = d.dot(arena.rig.to_world(Vector2(0, 1)))
	for side in [["right", x], ["left", -x], ["down", y], ["up", -y]]:
		if side[1] > 0.05:
			var a := PlayerInput.action(player.player_id, side[0])
			Input.action_press(a, side[1])
			_held.append(a)


func _save(tag: String) -> void:
	_shot[tag] = true
	if out_path != "-" and DisplayServer.get_name() != "headless":
		root.get_viewport().get_texture().get_image().save_png(out_path.replace(".png", "_%s.png" % tag))
