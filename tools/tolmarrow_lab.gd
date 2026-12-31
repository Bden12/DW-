extends SceneTree
## Tolmarrow's whole fight, logged and filmed (step 668): every move of every phase, the topple, the phase turns, the Knell and the death, in its own hall under
## the game's camera. For each it prints how high the body stands and the lowest and highest point of the MODEL (m over the floor), so "it hangs from the
## ceiling" is a number. Headless it only logs (about 20 s); with a renderer it also saves frames.
##   $GODOT --headless --path . --fixed-fps 30 --script res://tools/tolmarrow_lab.gd -- log
##   xvfb-run -a -s "-screen 0 1280x720x24" $GODOT --path . --rendering-driver vulkan --display-driver x11 --resolution 1280x720 --fixed-fps 30 \
##       --script res://tools/tolmarrow_lab.gd -- film <out_dir> <step>[,<step>...] [every seconds]
## A step is `<phase>:<move>`: 1:slam 1:roll 2:topple 3:knell 1:death ...; none given = all of them.

const MOVES := ["idle", "slam", "geysers", "cross", "storm", "bell", "roll", "topple"]
const MOST := {"idle": 3.0, "topple": 7.5, "phase": 3.0, "knell": 12.0, "death": 5.0}   # s; a move ends by itself

var arena: Node
var player: PlayerController
var e: Tolmarrow
var film := false
var dir := ""
var every := 0.25
var steps: Array = []
var at := -1
var t := 0.0
var shot_t := 0.0
var shots := 0
var waited := 0
var rows := {}
var points: Array = []      # [mesh instance, its points]
var ready_ := false


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	film = a.size() > 0 and a[0] == "film"
	dir = a[1] if a.size() > 1 else ""
	var want: PackedStringArray = a[2].split(",") if a.size() > 2 else PackedStringArray()
	every = float(a[3]) if a.size() > 3 else every
	for ph in [1, 2, 3]:
		if ph > 1:
			steps.append("%d:phase" % ph)
		for m in MOVES:
			steps.append("%d:%s" % [ph, m])
		steps.append("%d:knell" % ph)
	steps.append("3:death")
	if not want.is_empty():
		steps = Array(want)
	if film:
		DirAccess.make_dir_recursive_absolute(dir)
		RenderingServer.render_loop_enabled = false
	var p := SaveService.load_progress("res://tests/fixtures/spire_entry.json")
	p.modes_unlocked.append(Enums.Mode.HARD)
	p.mode = Enums.Mode.HARD
	p.level = 58
	var scratch := "user://tolmarrow_lab_%d.json" % OS.get_process_id()
	SaveService.save(p, scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	root.add_child(arena)


func _process(delta: float) -> bool:
	waited += 1
	player = arena.player
	if player == null or waited < 3:
		return false
	player.max_hp = 1.0e7
	player.hp = player.max_hp
	if not ready_:
		ready_ = true
		arena.travel_to_region(player, RegionDef.by_key("saltmere").id)
		SmokeUnder.above(arena, player)
		arena.enter_dungeon(player)
		arena.dungeon.run.start()
		arena.dungeon.open_portal()
		UnderTrip.open_stair(arena)
		UnderTrip.go_down(arena, player)
		_stand(Vector3(0, 0, 8.5))
		return false
	if at >= 0 and not is_instance_valid(e):   # it fell, and is gone
		return _report()
	if e == null:
		for n in get_nodes_in_group("enemies"):
			if n is Tolmarrow:
				e = n
		if e == null:
			if waited % 20 == 0:
				_stand(Vector3(0, 0, 8.5))
			if waited > 900:
				print("no boss: at %s, middle %s, room %s, enemies %d" % [player.global_position, arena.dungeon.boss_centre(), arena.dungeon.boss_room.state if "state" in arena.dungeon.boss_room else "?", get_nodes_in_group("enemies").size()])
			return waited > 900
		e.hold = true
		for mi: MeshInstance3D in e.model.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh != null:
				var v := PackedVector3Array()
				for s in mi.mesh.get_surface_count():
					var all: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
					for i in range(0, all.size(), maxi(all.size() / 150, 1)):
						v.append(all[i])
				points.append([mi, v])
		waited = 0
		return false
	if waited < 60:   # the way in, the banner
		return false
	if film and waited == 60:
		arena.rig.frame_room(arena.dungeon.boss_centre(), arena.dungeon.boss_half() * 2.0, arena.dungeon.room_frame)
		arena.rig._current_distance = arena.rig.frame_distance
	if at < 0 or _over():
		at += 1
		if at >= steps.size():
			return _report()
		_begin()
	t += delta
	_measure()
	if film:
		_shoot(delta)
	return false


func _name() -> String:
	return steps[at].get_slice(":", 1)


func _stand(off: Vector3) -> void:
	var c: Vector3 = (arena.dungeon as UnderFloor).boss_centre()
	player.global_position = c + off + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO


func _begin() -> void:
	t = 0.0
	shot_t = 0.0
	shots = 0
	e.hold = false
	e.moves.cancel_all()
	e._idle(1.0)
	e._attack_timer = 1.0e6
	e._knell_next = false
	e.break_gauge = 0.0
	e.hp = e.max_hp
	var ph := int(steps[at].get_slice(":", 0))
	_stand(Vector3(5, 0, 5))
	e.global_position = e.center + Vector3(-2, 0, -4)
	match _name():
		"phase":
			e.phase = ph - 1
			e._advance_phase()
		"topple":
			e.phase = ph
			e._topple()
		"knell":
			e.phase = ph
			e._begin_knell()
		"death":
			e.phase = ph
			e._topple()
		"idle":
			e.phase = ph
		var move:
			e.phase = ph
			e.use(move)
	e._attack_timer = 1.0e6
	rows[steps[at]] = {"lo": INF, "hi": -INF, "body": 0.0, "open_lo": INF, "open_hi": -INF, "open_lo_most": -INF, "hangs": 0, "up": 1.0}


func _over() -> bool:
	if _name() == "death" and t > 2.0 and not e.is_dead():
		e.hp = 0.0
		e._die() if e.has_method("_die") else e._on_died()
	if MOST.has(_name()):
		return t > MOST[_name()]
	return t > 1.0 and e.stage == Knellborn.Stage.IDLE and t > 1.5 or t > 16.0


## [lowest, highest] point of the model, over the floor.
func _span() -> Vector2:
	var lo := INF
	var hi := -INF
	for p in points:
		if not is_instance_valid(p[0]) or not (p[0] as MeshInstance3D).is_visible_in_tree():
			continue
		var x: Transform3D = (p[0] as MeshInstance3D).global_transform
		for v in p[1]:
			var y: float = x.origin.y + x.basis.x.y * v.x + x.basis.y.y * v.y + x.basis.z.y * v.z
			lo = minf(lo, y)
			hi = maxf(hi, y)
	return Vector2(lo, hi)


func _measure() -> void:
	if not is_instance_valid(e) or not is_instance_valid(e.model):
		return
	var r: Dictionary = rows[steps[at]]
	var s := _span()
	r.lo = minf(r.lo, s.x)
	r.hi = maxf(r.hi, s.y)
	r.body = maxf(r.body, absf(e.global_position.y))
	r.up = minf(r.up, e.model.global_basis.y.normalized().y)
	if e.is_open():
		r.open_lo = minf(r.open_lo, s.x)
		r.open_lo_most = maxf(r.open_lo_most, s.x)
		r.open_hi = maxf(r.open_hi, s.y)
	if s.x > 0.25:
		r.hangs += 1


func _shoot(delta: float) -> void:
	shot_t -= delta
	RenderingServer.render_loop_enabled = shot_t <= delta * 2.0
	if shot_t <= 0.0:
		shot_t = every
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%03d.png" % [dir, steps[at].replace(":", "_"), shots])
		shots += 1


func _report() -> bool:
	print("%-12s %8s %8s %8s   %s" % ["step", "lowest", "highest", "body y", "while open: lowest point from..to, highest; frames wholly off the floor"])
	for k in rows:
		var r: Dictionary = rows[k]
		print("%-12s %8.2f %8.2f %8.2f   %s  %d" % [k, r.lo, r.hi, r.body, ("up %5.2f  " % r.up) + "-" if r.open_hi < 0.0 else ("up %5.2f  " % r.up) + "%.2f..%.2f, %.2f" % [r.open_lo, r.open_lo_most, r.open_hi], r.hangs])
	return true
