extends SceneTree
## Shots for patch-note videos (skill `patch-video`): crowd [region] | heart [region] | comp. Recorded with tools/patch_video/rec.sh.

var arena: Node
var mode := "crowd"
var key := "saltmere"
var frames := 0
var t := 0.0
var at := Vector3.INF
var h: RotHeart
var press := 0.0
var last := -1.0
var m: MenuScreen
var killed := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	mode = args[0]
	if args.size() > 1:
		key = args[1]
	if mode == "comp":
		m = MenuScreen.new()
		root.add_child(m)
		m.pauses_tree = false
		return
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	arena.forced_field_hunt = 0
	arena.forced_field_events = ["", "", "", "", "", "", "", "", ""]
	arena.rng.seed = 4
	root.add_child(arena)
	process_frame.connect(func(): if mode == "crowd" and t > 0.0: _guard(arena.player, root.get_process_delta_time()))


func _process(delta: float) -> bool:
	frames += 1
	if mode == "comp":
		return _comp()
	if frames == 1:
		arena.progress.level = 12
		var def := RegionDef.by_key(key)
		if def.unlock_after != &"" and not arena.progress.dungeon_records.has(def.unlock_after):
			arena.progress.dungeon_records[def.unlock_after] = {"best_time": 600.0, "best_mode": 0}
		arena.travel_to_region(arena.player, def.id)
		return false
	if not is_instance_valid(arena.field):
		frames = 2
		return false
	var pc: PlayerController = arena.player
	pc.hp = pc.max_hp
	arena.hud.visible = false
	if frames < 10:
		return false
	if at == Vector3.INF:
		for e in get_nodes_in_group("enemies"):
			e.queue_free()
		if mode == "heart":
			arena.field.siege.set_process(false)
			arena.field.siege.set_physics_process(false)
			at = arena.field.siege.heart_spot()
			h = RotHeart.new()
			h.blight = key == "gloamfen"
			h.setup(at, 8, Enums.Mode.NORMAL, 5)
			arena.add_child(h)
			pc.set_down(at + Vector3(0, 0.1, 5.5))
		else:
			var cells: Array = arena.field.layout.find("p")
			at = arena.field.layout.center_v(cells[int(OS.get_environment("PICK")) % cells.size()])
			at.y = arena.field.height_at(at.x, at.z) + 0.1
			pc.set_down(at)
		return false
	t += delta
	if mode == "heart":
		return _heart(pc)
	if frames == 14:
		var kinds := {"saltmere": ["Gristlehop", "Gristlehop", "Gristlehop", "Rustcarapace", "Mirebulb", "Gristlehop", "Stormwing"],
			"gloamfen": ["Gloomtoad", "Gloomtoad", "Gristlehop", "Gristlehop", "Rootstalker", "Sporewing", "Hexlantern"]}
		var list: Array = kinds[key]
		for i in list.size():
			var e := SliceContent.make_enemy(list[i])
			e.setup(list[i], 10, Enums.Variant.NORMAL, 40 + i, Enums.Mode.NORMAL)
			e.can_leash = false
			arena.add_child(e)
			var p := at + GroupTactics.toward(TAU * i / list.size()) * (4.0 if i < 5 else 6.0)
			p.y = arena.field.height_at(p.x, p.z) + 0.1
			e.global_position = p
			e.max_hp *= 3.0
			e.hp = e.max_hp
			e.target = pc
	return false


## Parries each booked blow as it lands, and strikes the nearest enemy when nothing is due.
func _guard(pc: PlayerController, delta: float) -> void:
	var act := PlayerInput.action(pc.player_id, "block")
	press -= delta
	var now := GroupTactics.now()
	var due := INF
	for b in GroupTactics._booked.get(pc.get_instance_id(), []):
		for x in b.hits:
			if x[0] > now and x[0] > last + 0.3:
				due = minf(due, x[0])
	if due - Tuning.PARRY_WINDOW * 0.5 <= now:
		last = due
		press = 0.32
		var near := _near(pc)
		if near:
			_face(pc, near.global_position)
		Input.action_press(act)
	elif press <= 0.0:
		Input.action_release(act)
		if due - now > 0.6:
			var e := _near(pc)
			if e and Wayside.flat(e.global_position, pc.global_position) < 2.4 and pc._swing_cd <= 0.0:
				_face(pc, e.global_position)
				pc.attack_once()


func _near(pc: PlayerController) -> Enemy:
	var best: Enemy = null
	for e in get_nodes_in_group("enemies"):
		if e is Enemy and not e.is_dead() and (best == null or e.global_position.distance_to(pc.global_position) < best.global_position.distance_to(pc.global_position)):
			best = e
	return best


func _face(pc: PlayerController, p: Vector3) -> void:
	var to := p - pc.global_position
	pc.rotation.y = atan2(-to.x, -to.z)


func _heart(pc: PlayerController) -> bool:
	if not is_instance_valid(h) or h.is_queued_for_deletion():
		_steer(pc, Vector3.ZERO)
		return false
	if t > 20.0 and not killed:
		killed = true
		h.hp = 1.0
		h.receive({"damage": h.max_hp * 9.0, "crit": false, "blocked": false}, null)
	var a := h.side_angle(h.side)
	var from := pc.global_position - at
	var mine := atan2(from.z, from.x)
	var off := wrapf(a - mine, -PI, PI)
	var goal: Vector3
	if absf(off) > 0.35:   # round it, not through it
		var step := mine + clampf(off, -0.5, 0.5)
		goal = at + Vector3(cos(step), 0, sin(step)) * 4.4
	else:
		goal = at + Vector3(cos(mine), 0, sin(mine)) * 3.3
	var to := goal - pc.global_position
	to.y = 0.0
	if to.length() > 0.5:
		_steer(pc, to)
	else:
		_steer(pc, Vector3.ZERO)
		_face(pc, at)
		if pc._swing_cd <= 0.0 and h.stage != RotHeart.Stage.RISING:
			pc.attack_once()
	return false


func _steer(pc: PlayerController, world: Vector3) -> void:
	var v := Vector2.ZERO
	if world.length() > 0.05:
		var local: Vector3 = world.normalized().rotated(Vector3.UP, -arena.rig.rotation.y)
		v = Vector2(local.x, local.z)
	for pair in [["left", -v.x], ["right", v.x], ["up", -v.y], ["down", v.y]]:
		var act := PlayerInput.action(pc.player_id, pair[0])
		if pair[1] > 0.0:
			Input.action_press(act, pair[1])
		else:
			Input.action_release(act)


func _comp() -> bool:
	var p := Compendium.sample_progress()
	if frames == 2:
		Compendium.open_alone(m, p)
	var ids := CompendiumText.SECTIONS.map(func(s): return s.id)
	if frames == 3:
		print("sections ", ids)
	if frames == 150:
		var c := Compendium.context(p)
		c["menu"] = m
		Compendium.open_section(c, String(ids[4]))
	return false
