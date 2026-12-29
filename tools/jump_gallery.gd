extends SceneTree
## The jump kit's gallery (step 124; GDD 09 Jump courses): the teaching course (JumpCourse.teaching,
## every platform kind) set on open ground in the Saltmere field, seen from the game camera.
##   tools/sh/render.sh jump_gallery out.png <pad|pool|states>
##     pad:    the player in the air over the static pad (the closed, safe landing ring)
##     pool:   the player in the air over the pool (the broken ring with a cross)
##     states: the moving kinds caught mid-move: the sinking pad going under, the log mid-drift,
##             the cap crumbling, the vent puffing
##     shaped: the shape rules' model course (JumpCourse.shaped) framed whole, the player in the
##             air over its rest pad
##     kit2:   Movement kit 2's model course (JumpCourse.kit2), framed whole mid-throw
##   godot --headless --path . --script res://tools/jump_gallery.gd -- - cross [shaped]
##     cross:  the bot (JumpBot) crosses every link from the ramp; prints each link's landings and
##             falls, and exits 1 unless every link was landed. `shaped` crosses the model course (`kit2`: the Region 3 course;
##             `saltmere`: the Broken Aqueduct, where it stands in the field).

var arena
var frames := 0
var time := 0.0
var out_path := "user://jump_gallery.png"
var mode := "pad"
var which := "teaching"
var course: JumpCourse
var bot := JumpBot.new()
var wps: Array = []
var wpi := 0
var per_link := []
var _settle := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		mode = args[1]
	if args.size() > 2:
		which = args[2]
	if mode == "shaped":
		which = "shaped"
	if mode == "kit2":
		which = "kit2"
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	root.add_child(arena)


func _physics_process(delta: float) -> bool:
	time += delta
	if not is_instance_valid(arena.field) or arena.zone != "field":
		if arena.player and frames == 0:
			arena.travel_to_region(arena.player, SaltmereFlats.ID)
			frames = 1
		if time > 60.0:
			quit(1)
		return false
	frames += 1
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	if course == null:
		_place(player)
		return false
	if mode == "cross":
		return _cross(player, delta)
	return _pose(player)


## The course goes on the flat open ground a little ahead of where the field starts you.
func _place(player: PlayerController) -> void:
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.visible = false
	if which == "saltmere":   # step 567: the field's own course, where it stands
		course = arena.field.course
		player.global_position = course.position + SaltmereCourses.RAMP_BASE + Vector3(0, 0.1, 0)
		player.snap_visual()
		wps = course.bot_waypoints()
		for i in wps.size():
			per_link.append([0, 0])
		return
	course = JumpCourse.shaped() if which == "shaped" else (JumpCourse.kit2() if which == "kit2" else JumpCourse.teaching())
	var base := player.global_position
	course.position = _open_spot(player, base, _footprint(course))
	arena.field.add_child(course)
	player.global_position = course.position + Vector3(-7.5, 0.1, 0)
	player.snap_visual()
	wps = course.bot_waypoints()
	for i in wps.size():
		per_link.append([0, 0])
	print("course at ", course.position, " errors: ", course.validate())


## The course's local XZ footprint: every platform (a log's whole swing), the pool and the ramp's
## foot, with a metre round it.
func _footprint(c: JumpCourse) -> Rect2:
	var r := c.pool
	for pl in c.platforms:
		r = r.merge(Rect2(pl._home.x - pl.size.x * 0.5, pl._home.z - pl.size.z * 0.5, pl.size.x, pl.size.z))
		if pl.moves():
			r = r.expand(Vector2(pl.end_b.x, pl.end_b.z))
	return r.expand(Vector2(-7.5, 0)).grow(1.0)


## The nearest spot to `base` where the whole footprint `fp` (local XZ) has bare flat ground at 0
## under it and nothing standing on it.
func _open_spot(player: PlayerController, base: Vector3, fp: Rect2) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var cands := []
	for dx in range(-80, 81, 4):
		for dz in range(-80, 81, 4):
			cands.append(Vector3(base.x + dx, 0, base.z + dz))
	cands.sort_custom(func(a, b): return a.distance_squared_to(base) < b.distance_squared_to(base))
	for o in cands:
		var ok := true
		for x in range(int(fp.position.x), int(fp.end.x) + 1, 3):
			for z in range(int(fp.position.y), int(fp.end.y) + 1, 3):
				var from: Vector3 = o + Vector3(x, 12, z)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 20))
				if hit.is_empty() or absf(hit.position.y) > 0.05:
					ok = false
					break
			if not ok:
				break
		if ok:
			return o
	return base


func _walk(player: PlayerController, p: Vector3) -> void:
	var to := p - player.global_position
	to.y = 0
	if to.length() > 0.01:
		var dt := 1.0 / Engine.physics_ticks_per_second
		var step := to.normalized() * minf(player.move_speed() * dt, to.length())
		player.global_position += step
		player.velocity.x = step.x / dt
		player.velocity.z = step.z / dt


func _cross(player: PlayerController, delta: float) -> bool:
	if wpi >= wps.size():
		_report(true)
		return false
	if time > 90.0 and which == "saltmere" or time > 240.0:
		_report(false)
		return false
	var falls_before := bot.fell
	if frames % 120 == 0:
		print("t %.1f link %d phase %s pos %s floor %s ready %s" % [time, wpi, bot.phase,
				player.global_position - course.position, player.is_on_floor(), course.ready_for(wps[wpi].link)])
	if bot.step(player, wps[wpi], delta, _walk):
		per_link[wpi][0] += 1
		print("link %d landed at %.1f s" % [wpi, time])
		wpi += 1
	if bot.fell > falls_before:
		per_link[wpi][1] += 1
		print("link %d fell at %.1f s" % [wpi, time])
	if bot.rewind:
		bot.rewind = false
		wpi = JumpBot.resume_index(wps, course, player)
	return false


func _report(done: bool) -> void:
	print("jump course cross: %s, links landed %d/%d, falls %d, per link [landed, fell] %s, course falls %d" % [
		"done" if done else "TIMED OUT", wpi, wps.size(), bot.fell, per_link, course.falls])
	quit(0 if done else 1)


func _pose(player: PlayerController) -> bool:
	var c := course.position
	if frames == 4:
		arena.rig.yaw = 0.0
	var marker := player._marker
	match mode:
		"pad":
			player.global_position = c + Vector3(5.2, 2.2, 0.3)
		"pool":
			player.global_position = c + Vector3(8.25, 1.9, 0.3)
		"shaped":
			player.global_position = c + Vector3(9.3, 3.4, -10.6)
			if frames == 4:
				var fp := _footprint(course)
				arena.rig.frame_room(c + Vector3(fp.get_center().x, 0, fp.get_center().y), fp.size * 0.8)
		"kit2":
			# Mid-throw over the launch arc, the pad pulsing, the gantry half out, the rail mid-run.
			player.global_position = c + Vector3(8.1, 3.6, -8.5)
			if frames == 4:
				var fp := _footprint(course)
				arena.rig.frame_room(c + Vector3(fp.get_center().x, 0, fp.get_center().y), fp.size * 0.8)
			if frames == 10:
				var p := course.platforms
				p[3].state = "pulse"
				p[3]._t = 0.3
				p[5]._log_s = 0.5
				p[5]._move_to(p[5]._home.lerp(p[5].end_b, 0.5))
				p[7].powered = true
				p[7]._gs = 0.55
				p[7].state = "slide"
				p[7].visible = true
				p[7]._move_to(p[7].end_b.lerp(p[7]._home, 0.55))
				p[1].state = "cracking"
				p[1]._t = 0.5
				p[8].state = "hiss"
				p[8]._t = 0.4
				for pl in p:
					pl.set_physics_process(false)
		"states":
			player.global_position = c + Vector3(17.0, 3.0, 4.5)
			if frames == 10:
				var p := course.platforms
				p[2].state = "sinking"
				p[2]._move_to(p[2]._home + Vector3(0, -0.6, 0))
				p[3]._log_s = 0.5
				p[3]._move_to(p[3]._home.lerp(p[3].end_b, 0.5))
				p[4].state = "cracking"
				p[4]._t = 0.5
				p[6].state = "puff"
				p[6]._t = 0.15
				for pl in p:
					pl.set_physics_process(false)
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	if marker == null:
		marker = LandingMarker.new()
		marker.player = player
		player.add_child(marker)
		player._marker = marker
	marker.force_air = mode != "states"
	marker.track()
	for pl in course.platforms:
		pl._animate()
	arena.rig.target = player
	if frames == 100:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		quit()   # returning true from _physics_process does not end a SceneTree script
	elif time > 90.0:
		quit(1)
	return false
