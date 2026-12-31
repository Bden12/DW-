extends SceneTree
## The Dawn Sanctum's flare run (step 672), played in the real game with the stick held, not by moving the body: prints how it
## went and, with a screen, saves pictures on the way.
##   tools/sh/render.sh screenshot_flare_run out.png [late=2] [only=mid,end]     with a screen the run is stepped by hand between pictures (a
##       software-drawn frame takes too long to play it live): out_plate, _start, _mid, _mirror, _late, _end. late=N: N s behind.
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/screenshot_flare_run.gd -- out.png [run|slow]
## run: down the line without dawdling. slow: waits 6 s on the way, so the light passes over (shades, heat, a mirror).

var SHOTS := {"plate": -1.0, "start": 1.9, "mid": 5.6, "mirror": 6.3, "late": 9.4, "end": 99.0}
var arena: Node
var out_path := "user://flare.png"
var style := "run"
var entered := false
var frames := 0
var time := 0.0
var fr: FlareRun
var ended := -1
var mode := 0
var behind := 0.0
var shot := 0
var settle := 0
var opened_at := 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.ends_with(".png"): out_path = a
		elif a.begins_with("only="):
			for k in SHOTS.keys():
				if not k in a.trim_prefix("only=").split(","):
					SHOTS.erase(k)
		elif a.begins_with("late="): behind = float(a.trim_prefix("late="))
		elif a.begins_with("mode="): mode = int(a.trim_prefix("mode="))
		else: style = a
	GameSettings.ensure_loaded()
	var scratch := "user://flare_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress(RegionDef.by_key("skyreach").entry_fixture()), scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	arena.tool_films = false
	root.add_child(arena)


func _stick(p: PlayerController, to: Vector3) -> void:
	var acts := {"left": maxf(-to.x, 0.0), "right": maxf(to.x, 0.0), "up": maxf(-to.z, 0.0), "down": maxf(to.z, 0.0)}
	for a in acts:
		var n := PlayerInput.action(p.player_id, a)
		if acts[a] > 0.02:
			Input.action_press(n, acts[a])
		else:
			Input.action_release(n)


func _shot(key: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(out_path.replace(".png", "_%s.png" % key))


func _process(delta: float) -> bool:
	frames += 1
	time += delta
	var p: PlayerController = arena.player
	if p == null or time > 60.0:
		return time > 60.0
	if not entered:
		if frames < 3:
			return false
		arena.mode = mode
		arena.travel_to_region(p, RegionDef.by_key("skyreach").id)
		arena.dungeon_key = "sun"
		arena.build_dungeon()
		arena.enter_dungeon(p)
		entered = arena.dungeon != null
		frames = 0
		return false
	var d := arena.dungeon as DawnSanctum
	fr = d.flare_run
	if frames == 5:
		var w := d.secret_walls["X"] as BreakableWall
		while not w.is_broken:
			w.strike()
		opened_at = time
		p.set_down(fr.to_global(Vector3(3.0, 0.1, 0)))
	if DisplayServer.get_name() != "headless":
		return _pictures(p) if frames > 8 and time > opened_at + 1.5 else false   # the roof lifts first
	if frames < 90:
		return false
	var at := fr.local_of(p)
	if ended >= 0:
		ended += 1
		_stick(p, Vector3.ZERO)
		if ended > 42:
			print("flare run %s: finished %d, lost %d, %.2f s, burns %d, clean %s, grade %d, chest %s, hp %.0f/%.0f, frames %d" % [
				style, fr.finishes, fr.losses, fr.elapsed, fr.burns, fr.last_clean, fr.last_grade, fr.chest.loot_table, p.hp, p.max_hp, frames])
			return true
		return false
	if fr.finishes > 0 or fr.losses > 0:
		ended = 0
		return false
	if fr.state != FlareRun.State.RUNNING:
		var to := FlareRun.PLATE_AT - at
		_stick(p, to.normalized() if Vector2(to.x, to.z).length() > 0.3 else Vector3.ZERO)
		return false
	var goal := fr.guide(at)
	if style == "slow" and at.x > 21.5 and fr.elapsed < 7.0:   # wait in the first shade
		var c := FlareRun.shade_rect(0).get_center()
		goal = Vector3(c.x, 0, c.y)
	if style == "slow" and at.x > 28.5 and at.x < 31.0 and not fr.mirrors[0].spent and fr.mirrors[0].in_range(p):
		fr.mirrors[0].interact(p)
	var to2 := goal - at
	to2.y = 0.0
	_stick(p, to2.normalized() if to2.length() > 0.15 else Vector3.ZERO)
	return false


## One picture after another: step the run to its moment, give the camera a few drawn frames, save.
func _pictures(p: PlayerController) -> bool:
	var key: String = SHOTS.keys()[shot]
	if settle == 0:
		p.set_physics_process(false)
		fr.set_physics_process(false)
		if key == "plate":
			p.set_down(fr.to_global(FlareRun.PLATE_AT))
		else:
			if fr.state != FlareRun.State.RUNNING:
				fr.start(p)
			while fr.state == FlareRun.State.RUNNING and fr.elapsed < SHOTS[key]:
				if fr.elapsed >= behind:
					var at := fr.local_of(p)
					var to := at.move_toward(fr.guide(at), FlareRun.RUN_SPEED / 60.0)
					p.global_position = fr.to_global(Vector3(to.x, at.y, to.z))
				fr.advance(1.0 / 60.0, [p])
			if key == "mirror":
				fr.mirrors[0].interact(p)
				for i in 20:
					fr.advance(1.0 / 60.0, [p])
			p.rotation.y = -PI * 0.5
			p.snap_visual()
		arena.get_tree().call_group("camera_rig", "snap")
	settle += 1
	if settle < 14:
		return false
	_shot(key)
	print("%s: at %s, %.1f s, front %.1f, burns %d, pillars %d" % [key, fr.local_of(p), fr.elapsed, fr.front, fr.burns, fr.pillars_up()])
	settle = 0
	shot += 1
	return shot >= SHOTS.size()
