extends "res://tools/trailer.gd"
## Step 714: the ENDGAME SHOWCASE's shots (tools/endgame_cut.py): the siege, the four modes and every endgame activity, each doing the one
## thing that makes it different. Any shot of tools/trailer.gd can be recorded through here too (`sovereign`, `siege`, ...).
##   tools/sh/trailer_endgame.sh name[:seconds] ...        full recordings (<TRAILER_DIR>/<name>.avi, its .rec is the frame its time 0 is on)
##   STRIP=1 tools/sh/trailer_endgame.sh name[:seconds] ... a contact sheet instead, two pictures a second: about half a minute a shot
## A shot is a coroutine `s_<name>`: it sets the scene with the game's own calls, then `_rec(tick)` starts the clock; tick(tc, delta) runs
## every frame after that. Nothing is drawn before the clock starts (loading in a software renderer took longer than the shot).
## The HUD stays on where it is the point: HUD.

const HUD := ["c_run"]
const READY := 24                              # frames drawn before time 0, for lights and particles
const STRIP_EVERY := 30

var _own := false
var _tick := Callable()
var _strip := OS.get_environment("STRIP_DIR")
var _sheet := 0
var _from := float(OS.get_environment("FROM")) if OS.get_environment("FROM") != "" else 0.0   # s of a recording nobody will use: not drawn
var _aim := Vector3.INF                        # where the camera looks, eased
var _hits := 0
var _slip := 0.0
var _side := 1.0
var _press := 0.0
var _last_due := -1.0
var _home := Vector3.INF                       # a pack fight stays within HOME m of here, clear of the walls

const HOME := 7.5


func _initialize() -> void:
	shot = OS.get_cmdline_user_args()[0]
	_own = has_method("s_" + shot)
	root.disable_3d = true
	seed(hash(shot + OS.get_environment("SEED")))
	if not _own:
		super()
		return
	seconds = float(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 5.0
	GameSettings.ensure_loaded()
	GameSettings.values["numbers"] = 2
	GameSettings.values["overhead_hp"] = 2
	node_added.connect(_on_node)
	RenderingServer.frame_pre_draw.connect(_tame)
	call_deferred("s_" + shot)


func _process(delta: float) -> bool:
	if _fine > 1:
		CameraRig.shake_scale = 0.25   # a full shake jumps between the pictures of one blended frame: double images
	if not _own:
		var done := super(delta)
		_draws(rec_at > 0)
		return done
	_drawn += 1
	frames = _drawn / _fine   # sixtieths, also when RATE draws more of them
	if OS.get_environment("TIMES") != "" and frames % 7 == 0:
		print("MS f", frames, " ", Time.get_ticks_msec(), " proc ", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000, 1), " phys ", snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, 1), " 3d off ", root.disable_3d)
	if is_instance_valid(arena) and arena.player:
		if not shot in HUD:
			arena.player.max_hp = 1.0e7   # nobody is knocked out on camera
		arena.player.hp = arena.player.max_hp
		arena.player.caster.mp = arena.player.caster.max_mp
		if is_instance_valid(arena.hud):
			arena.hud.visible = shot in HUD
	if OS.get_environment("TIMES") != "" and rec_at > 0 and frames % 20 == 0:
		print("FIGHT ", frames - rec_at, " hits ", _hits, " cd ", snappedf(arena.player._swing_cd, 0.01), " foes ", get_nodes_in_group("enemies").filter(func(e): return e.global_position.distance_to(arena.player.global_position) < 12.0).map(func(e): return "%s %d/%d" % [e.kind, e.hp, e.max_hp]))
	if rec_at > 0 and _tick.is_valid():
		_tick.call(maxf((float(_drawn) / _fine - rec_at) / FPS, 0.0), delta)
	_draws(rec_at > 0)
	if rec_at > 0 and frames >= rec_at + int(seconds * FPS):
		Engine.time_scale = 1.0
		print("SFX ", Sfx.played)
		return true
	if frames > 9000:
		print("SCRIPT ERROR: shot %s never started" % shot)
		return true
	return false


## The world is not drawn until the shot is near, and in a strip only for the pictures it keeps (with two before each, for the particles). The
## frame itself still goes on: with the whole render loop off the engine's upload buffers never empty, and it stalls and swells to gigabytes.
func _draws(on: bool) -> void:
	if _strip == "":
		root.disable_3d = not (on and frames >= rec_at + int((_from - 0.4) * FPS))
		return
	var k := (frames - rec_at) % STRIP_EVERY
	if on and frames > rec_at and k == 1:
		root.get_texture().get_image().save_jpg("%s/%02d.jpg" % [_strip, _sheet], 0.85)
		_sheet += 1
		print("MS picture ", _sheet, " ", Time.get_ticks_msec())
	root.disable_3d = not (on and frames >= rec_at - 2 and k in [0, STRIP_EVERY - 1, STRIP_EVERY - 2])


## Whoever is nearest, not only a staged group (the parent's _foes).
func _near_foe(player: PlayerController) -> Enemy:
	var best: Enemy = null
	for e in get_nodes_in_group("enemies"):
		if e is Enemy and not e.is_dead() and (_home == Vector3.INF or e.global_position.distance_to(_home) < HOME) and (best == null or e.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
			best = e
	return best


func _tame() -> void:
	super()
	if _own and is_instance_valid(arena) and is_instance_valid(arena.hud):
		arena.hud.visible = shot in HUD


func _on_node(n: Node) -> void:
	if not (_own and (shot.begins_with("c_title") or _in_camp())):
		super(n)


func _in_camp() -> bool:
	return is_instance_valid(arena) and arena.get("zone") == "camp"


# --- Setting a scene ------------------------------------------------------------------------------------

func _frames(n: int) -> void:
	for i in n * _fine:
		await process_frame


func _until(ok: Callable, most := 1500) -> bool:
	for i in most * _fine:
		if ok.call():
			return true
		await process_frame
	print("SCRIPT ERROR: shot %s waited in vain" % shot)
	return false


## A save that has done everything (never the player's own), a grown form and its gear; then the real game scene.
func _world(form := "pyrefang", family := "Longblade", grade := Enums.Grade.ZETA, mode := Enums.Mode.NORMAL, core := "Bark Plate", tweak := Callable()) -> PlayerController:
	var p := SaveService.load_progress("res://tests/fixtures/skyreach_entry.json")
	p.level = 70
	for m in [Enums.Mode.HARD, Enums.Mode.VERY_HARD, Enums.Mode.NIGHTMARE]:
		if not m in p.modes_unlocked:
			p.modes_unlocked.append(m)
	p.mode = mode
	p.overload_open = true
	p.fault_key = 9
	p.fault_best = 8
	p.fault_time = 512.0
	p.add_kill(&"zenith_sovereign")
	p.add_kill(&"spire_leviathan")
	for id in FaultRooms.DATA:
		for m in Enums.Mode.values():
			p.record_clear(id, 655.0, m)
	for flag in [SkyreachField.TRIAL_FLAG, SkyreachField.SEAL_DAWN, SkyreachField.SEAL_MOONWELL, SkyreachField.SEAL_STARFALL]:
		p.quests_done[flag] = true
	for type in Enums.WeaponType.values():
		p.tech.values[type] = 2600.0
	if tweak.is_valid():
		tweak.call(p)
	var scratch := "user://showcase_%s_%d.json" % [shot, OS.get_process_id()]
	SaveService.save(p, scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	arena.forced_field_hunt = 0
	arena.forced_field_events = []
	root.add_child(arena)
	var bus := AudioServer.get_bus_index("Music")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, true)
	await _until(func(): return arena.player != null)
	await _frames(3)
	_unplug()
	var pc: PlayerController = arena.player
	pc.become(SliceContent.form(StringName(form)))
	pc.progress.equipment.core = GearItem.of_armor(SliceContent.armor(core, grade))
	pc.equip_weapon(GearItem.of_weapon(SliceContent.weapon(family, grade), Enums.Rarity.RARE, 3))
	pc.recompute_stats(true)
	return pc


func _put(pc: PlayerController, at: Vector3, look: Vector3) -> void:
	pc.global_position = at + Vector3(0, 0.1, 0)
	pc.velocity = Vector3.ZERO
	pc.rotation.y = atan2(-(look.x - at.x), -(look.z - at.z))
	pc.snap_visual()
	_aim = at
	arena.rig.clear_frame()
	arena.rig.target = null
	arena.rig.global_position = at


func _rec(tick: Callable) -> void:
	_tick = tick
	rec_at = frames + READY
	print("REC ", rec_at)
	print("MS ready ", Time.get_ticks_msec())


## The camera round a point that follows softly. from, to: [yaw, pitch, distance, fov, how high it looks].
func _ride(tc: float, delta: float, at: Vector3, from: Array, to: Array, soft := 3.0) -> void:
	_aim = at if _aim == Vector3.INF else _aim.lerp(at, MoveFeel.smooth(soft, delta))
	_cam(tc, [[0.0, V(0, from[4], 0), from[0], from[1], from[2], from[3]], [seconds, V(0, to[4], 0), to[0], to[1], to[2], to[3]]], _aim)


func _between(pc: PlayerController, e: Variant, share := 0.45) -> Vector3:
	if not is_instance_valid(e):
		return pc.global_position
	# In a pack (a small share) someone far off pulls the picture less, and past ten metres not at all.
	var d: float = e.global_position.distance_to(pc.global_position)
	return pc.global_position.lerp(e.global_position, share * (1.0 if share >= 0.45 else clampf((10.0 - d) / 5.0, 0.0, 1.0)))


## The camera yaw that looks over the hero's shoulder at e.
func _behind(pc: PlayerController, e: Node3D) -> float:
	var d := pc.global_position - e.global_position
	return rad_to_deg(atan2(d.x, d.z))


func _foe_list(names: Array, at: Vector3, hp := 1.0, mode := Enums.Mode.NORMAL, lv := 60) -> Array:
	var out := []
	for f in names:
		var e := SliceContent.make_enemy(f[0])
		e.setup(f[0], lv, f[3] if f.size() > 3 else Enums.Variant.NORMAL, hash(f) % 999, mode)
		arena.add_child(e)
		e.global_position = at + Vector3(f[1], 0.1, f[2])
		e.can_leash = false
		e.max_hp *= hp
		e.hp = e.max_hp
		e.target = arena.player
		e.wake()
		_no_bubble(e)
		out.append(e)
	return out


func _boss(kind: Variant) -> Enemy:
	for e in get_nodes_in_group("enemies"):
		if is_instance_of(e, kind):
			return e
	return null


## The small ones go down in a few blows, or a shot has no change in it.
func _frail(share := 0.16) -> void:
	for e in get_nodes_in_group("enemies"):
		if not e.has_meta("frail") and not e.is_dead():
			e.set_meta("frail", true)
			e.max_hp *= share
			e.hp = e.max_hp


## Plays like a person: closes in, a few blows, a charged one, a spell, slips round to a flank, parries now and then. `pack`: the flare when it
## is surrounded (the parry chain's burst), as in trailer.gd's p_burst.
func _fight(pc: PlayerController, delta: float, reach := 2.2, pack := false) -> void:
	for e in get_nodes_in_group("enemies"):
		if e is Enemy and e.shield > 0.0:
			_no_bubble(e)   # a big foe's shield hides it whole
	if frames < rec_at - 6:
		return
	var act := PlayerInput.action(0, "block")
	var foe := _near_foe(pc)
	if pack and foe and _siege == null and foe.global_position.distance_to(pc.global_position) > 13.0:
		foe = null   # the fight is here
	_press -= delta
	_slip -= delta
	if foe == null:
		var back := _home - pc.global_position if _home != Vector3.INF else Vector3.ZERO
		_steer(pc, back if back.length() > 2.0 else Vector3.ZERO)
		Input.action_release(act)
		return
	foe.wake()
	var to := foe.global_position - pc.global_position
	to.y = 0.0
	if pc.weapon.ranged:
		reach = 8.0
	var now := GroupTactics.now()
	var due := INF
	for b in GroupTactics._booked.get(pc.get_instance_id(), []):
		for x in b.hits:
			if x[0] > now and x[0] > _last_due + (2.4 if pack else 0.5):
				due = minf(due, x[0])
	if due - Tuning.PARRY_WINDOW * 0.5 <= now:
		_last_due = due
		_press = 0.22
		_look_at(pc, foe.global_position)
		Input.action_press(act)
		_steer(pc, Vector3.ZERO)
		return
	if _press > 0.0:
		return
	Input.action_release(act)
	var ready := pc._swing_cd <= 0.0 and pc._cast_lock <= 0.0
	if _slip > 0.0 or (pc.weapon.ranged and not ready):
		_steer(pc, to.normalized().rotated(Vector3.UP, _side * (1.9 if to.length() < 4.5 else 1.3)))
		return
	if to.length() > reach:
		_steer(pc, to)
		return
	_steer(pc, Vector3.ZERO)
	if not ready:
		return
	_look_at(pc, foe.global_position)
	_hits += 1
	if _hits % 8 == 4:
		pc.charge_attack()
	elif pack and _hits % 8 == 6:
		pc._chain = Tuning.PARRY_CHAIN_BURST - 1
		pc._chain_t = 1.0
		pc._window_caught = false
		pc._parry(foe)
	elif _hits % 8 == 7 and pc.progress.form_id != &"" and pc.cast(SliceContent.spell(&"inferno_pillar")):
		pass
	else:
		pc.attack_once()
	if _hits % 4 == 0:
		_slip = 0.4
		_side = -_side


# --- The camp: walk up to a device, and its page opens -----------------------------------------------------

func _device(at: Vector3, face: Vector3, page: Callable, page_at: float, from: Array, to: Array, walk := 0) -> void:
	var pc: PlayerController = arena.player
	_put(pc, at + face * 6.5, at)
	await _frames(20)
	_rec(func(tc: float, delta: float):
		if tc < page_at - 0.2:
			var left := at + face * 2.6 - pc.global_position
			left.y = 0.0
			_steer(pc, left if left.length() > 0.4 else Vector3.ZERO)
		elif not _did.has("page"):
			_did["page"] = true
			_steer(pc, Vector3.ZERO)
			GameSettings.values["text_size"] = 2   # a page has to read on a phone
			arena.menu.apply_text_size()
			arena.menu.offset.y = 46.0             # its title clear of the letterbox
			page.call(pc)
		var row := int((tc - page_at - 0.5) / 0.55)
		if tc > page_at + 0.5 and row < walk and not _did.has("row%d" % row):
			_did["row%d" % row] = true
			arena.menu.go_to_row(row)
		_ride(tc, delta, at.lerp(pc.global_position, 0.35), from, to))


func _stone() -> Vector3:
	for n in arena.camp.find_children("*", "", true, false):
		if n is Vendor and n.vendor_id == &"modes":
			return n.global_position
	print("SCRIPT ERROR: no Mode Stone")
	return FrontierCamp.ORIGIN


func s_m_stone() -> void:
	await _world("pyrefang", "Greatblade")
	_device(_stone(), Vector3(0, 0, 1), func(pc): GameMenus.open_modes(arena.menu, pc, arena), 3.4, [-34, 17, 8.5, 40, 1.4], [-4, 14, 5.6, 38, 1.4], 4)


## The Engine's roll for the Spire on Nightmare, and after two seconds the one reroll.
func s_d_page() -> void:
	await _world("magmaul", "Warhammer")
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var st := {"dungeon": DrownedSpire.ID, "mode": Enums.Mode.NIGHTMARE, "roll": Distortion.roll(dice, DrownedSpire.ID, Enums.Mode.NIGHTMARE)}
	_device(arena.camp.engine.global_position, Vector3(0, 0, 1), func(pc):
		arena.menu.footer = GameMenus.footer_for(pc)
		arena.menu.open("Distortion Engine", func(): return GameMenus._distort_page(arena.menu, pc, arena, st), "Distort a dungeon you have cleared: harder rolls pay more. Curses last the whole run.")
		create_timer(2.0, true, false, false).timeout.connect(func():
			st.roll = Distortion.roll(dice, DrownedSpire.ID, Enums.Mode.NIGHTMARE)
			st.roll.rerolled = true
			arena.menu.refresh()),
		1.9, [30, 17, 9.0, 40, 1.6], [6, 15, 6.4, 38, 1.6])


## The level climbs, and the page with it.
func s_v_page() -> void:
	await _world("pyrefang", "Greatblade", Enums.Grade.OMEGA)
	OverloadLadder.record_clear(arena.progress, DrownedSpire.ID, 40)
	var st := {"dungeon": DrownedSpire.ID, "name": "Drowned Spire", "level": 12}
	_device(_stone(), Vector3(0, 0, 1), func(pc):
		GameMenus.open_modes(arena.menu, pc, arena)
		arena.menu.push("Overload", func(): return GameMenus._overload_page(arena.menu, pc, arena, st), "Harder at every level, with no end. Each dungeon keeps its own best.")
		for i in 12:
			create_timer(0.9 + i * 0.2, true, false, false).timeout.connect(func():
				st.level += 1
				arena.menu.refresh()),
		0.7, [22, 16, 7.5, 40, 1.4], [4, 14, 5.6, 38, 1.4])


func s_f_gate() -> void:
	await _world("ashveil", "Staff", Enums.Grade.OMEGA)
	_device(arena.camp.fault_gate.global_position, Vector3(0, 0, 1), func(pc): GameMenus.open_fault(arena.menu, pc, arena), 2.4,
		[-30, 14, 9.5, 42, 2.0], [-4, 12, 7.0, 38, 2.0])


func s_f_weekly() -> void:
	await _world("ashveil", "Staff", Enums.Grade.OMEGA)
	arena.progress.fault_weeks = {2972: {"tier": 7, "time": 512.0, "level": 99, "form": "pyrefang", "family": "Longblade"}}
	FaultWeekly.forced_week = 2972
	_device(arena.camp.fault_gate.global_position, Vector3(0, 0, 1), func(pc):
		GameMenus.open_fault(arena.menu, pc, arena)
		arena.menu.push("This week's Fault", func(): return GameMenus._weekly_page(arena.menu, pc, arena, {"tier": 9})),
		0.3, [12, 13, 7.5, 40, 2.0], [0, 12, 6.6, 38, 2.0])


# --- The Gate Siege --------------------------------------------------------------------------------------

func _siege_field(key: String, form: String, family: String) -> PlayerController:
	var pc := await _world(form, family, Enums.Grade.DELTA)
	arena.progress.quests_done.erase(RegionDef.by_key(key).siege_flag if RegionDef.by_key(key).get("siege_flag") else &"")
	arena.travel_to_region(pc, RegionDef.by_key(key).id)
	await _until(func(): return is_instance_valid(arena.field))
	await _frames(20)
	_clear_enemies(pc.global_position, 400.0)
	return pc


## The stone is touched, the lanes light up, and the columns come down them onto the wards.
func s_s_wave() -> void:
	var pc := await _siege_field("saltmere", "pyrefang", "Greatblade")
	var s: GateSiege = arena.field.siege
	_siege = s
	if arena.field.has_method("skip_to_siege"):
		arena.field.skip_to_siege()
	s.start()
	s.sap = 9999
	var near := range(s.plinths.size())
	near.sort_custom(func(a, b): return s.plinths[a].distance_to(s.heart) < s.plinths[b].distance_to(s.heart))
	for k in mini(5, near.size()):
		s.build_ward(near[k], [&"ember", &"spark"][k % 2])
	s.wave = 3
	s.timer = 0.01
	await _until(func(): return s.walkers.any(func(e): return is_instance_valid(e) and e.global_position.distance_to(s.heart) < 17.0), 3600)
	_put(pc, s.heart + Vector3(-3.0, 0, 2.0), s.heart + Vector3(-12, 0, 2))
	_rec(func(tc: float, delta: float):
		s.heart_hp = GateSiege.HEART_MAX
		_frail()
		_fight(pc, delta, 2.2, true)
		_ride(tc, delta, _between(pc, _near_foe(pc), 0.4), [-52, 24, 13.0, 44, 1.0], [-20, 21, 9.0, 40, 1.0]))


func s_s_offer() -> void:
	await _siege_field("saltmere", "cindrel", "Longblade")
	var s: GateSiege = arena.field.siege
	if arena.field.has_method("skip_to_siege"):
		arena.field.skip_to_siege()
	s.start()
	s.add_sap(60)
	s.build_ward(0, &"spark")
	s.heart_hp = 62.0
	s._launch(2)
	s.offers.options = [&"overcharge", &"golden_lanes", &"mended"] as Array[StringName]
	_device(arena.field.waystone.global_position, Vector3(0.3, 0, 0.95), func(_pc): s.use_stone(), 1.6, [-26, 20, 9.0, 42, 1.4], [-6, 17, 7.0, 38, 1.4], 3)


## The heart up, its bare side turning: find it, tear it open.
func s_s_heart() -> void:
	var pc := await _siege_field(OS.get_environment("REGION") if OS.get_environment("REGION") != "" else "gloamfen", "pyrefang", "Double-Head Axe")
	arena.field.siege.set_process(false)
	arena.field.siege.set_physics_process(false)
	var at := _open_ground(pc, arena.field.siege.heart_spot())
	var h := RotHeart.new()
	h.blight = arena.field is GloamfenField
	h.core = arena.field is AetherworksField
	h.setup(at, 8, Enums.Mode.NORMAL, 5)
	arena.add_child(h)
	h.max_hp *= 15.0   # or one blow is a quarter of it, and the side turns at once
	h.hp = h.max_hp
	h.side = 1   # the left one: it turns to the camera while the hero is on it, and he goes round after it
	h.side_next = 0
	var a := h.side_angle(1)
	_put(pc, at + Vector3(cos(a), 0, sin(a)) * 5.5, at)
	await _until(func(): return h.stage != RotHeart.Stage.RISING)
	h._side_t = 30.0
	await _frames(40)
	_rec(func(tc: float, delta: float):
		if not is_instance_valid(h):
			return
		if not _did.has("turn"):
			_did["turn"] = true
			h._side_t = 4.2
		h._side_taken = 0.0
		h.hp = maxf(h.hp, h.max_hp * 0.55)
		_round_heart(pc, h, at)
		_ride(tc, delta, at.lerp(pc.global_position, 0.45), [-34, 24, 15.0, 42, 1.6], [6, 21, 12.5, 40, 1.6]))


## The nearest place to `near` with nothing solid within 7.5 m and floor all round it (the real spot can lie against a bog's edge).
func _open_ground(pc: PlayerController, near: Vector3) -> Vector3:
	var space := pc.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.7
	var spots: Array[Vector3] = []
	for x in range(-20, 21):
		for z in range(-20, 21):
			spots.append(near + Vector3(x, 0, z) * 2.0)
	spots.sort_custom(func(a: Vector3, b: Vector3): return a.distance_squared_to(near) < b.distance_squared_to(near))
	for s in spots:
		var ok := true
		for i: int in 25:
			var p: Vector3 = s + Vector3(cos(i * TAU / 12.0), 0, sin(i * TAU / 12.0)) * [0.0, 4.5, 7.5][(i + 11) / 12]
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = ball
			q.transform = Transform3D(Basis(), p + Vector3(0, 1.0, 0))
			q.exclude = [pc.get_rid()]
			var down := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), p + Vector3(0, -0.4, 0))
			if not space.intersect_shape(q, 1).is_empty() or space.intersect_ray(down).is_empty():
				ok = false
				break
		if ok:
			print("OPEN ", s, " ", snappedf(s.distance_to(near), 0.1), " m off")
			return s
	return near


## Round the heart to its bare side, then into it.
func _round_heart(pc: PlayerController, h: RotHeart, at: Vector3) -> void:
	var from := pc.global_position - at
	from.y = 0.0
	var mine := atan2(from.z, from.x)
	var off := wrapf(h.side_angle(h.side) - mine, -PI, PI)
	if absf(off) > 0.3:
		var ang := mine + clampf(off, -0.45, 0.45)
		var to := at + Vector3(cos(ang), 0, sin(ang)) * 4.8 - pc.global_position
		to.y = 0.0
		_steer(pc, to)
		return
	_steer(pc, -from if from.length() > 3.9 else Vector3.ZERO)
	_look_at(pc, at)
	if from.length() < 4.7 and pc._swing_cd <= 0.0:
		pc.attack_once()


# --- The modes: what a boss learns ---------------------------------------------------------------------------

func _hall(kind: String, mode: int, at_hero: Vector3, form: String, family: String) -> Array:
	var pc := await _world(form, family, Enums.Grade.ZETA)
	arena.travel_to_region(pc, SaltmereFlats.ID)
	await _until(func(): return is_instance_valid(arena.dungeon))
	arena.enter_dungeon(pc)
	await _frames(5)
	for r in arena.dungeon.rooms:
		r.process_mode = Node.PROCESS_MODE_DISABLED
	var spot: Vector3 = arena.dungeon.layout.room_center("C")
	for h in get_nodes_in_group("hazards"):
		if h.global_position.distance_to(spot) < 20.0:
			h.visible = false
			h.process_mode = Node.PROCESS_MODE_DISABLED
	_clear_enemies(spot, 400.0)
	var b := SliceContent.make_enemy(kind)
	b.setup(kind, 60, Enums.Variant.NORMAL, 7, mode)
	arena.dungeon.add_child(b)
	b.set_physics_process(false)
	b.global_position = spot + Vector3(0, 0, -3.0)
	b.rotation.y = PI
	b.target = pc
	_put(pc, spot + at_hero, b.global_position)
	await _frames(30)
	return [pc, b, spot]


## Nightmare's extra attack, three times in a row (GDD 18 "Hard's extra attack"). JUMPS: when the hero hops, in seconds.
func _learned(kind: String, form: String, family: String, at: Vector3, jumps: Array, from: Array, to: Array, wedge := false) -> void:
	var got := await _hall(kind, Enums.Mode.NIGHTMARE, at, form, family)
	var pc: PlayerController = got[0]
	var b: Enemy = got[1]
	var hop := PlayerInput.action(0, "jump")
	_rec(func(tc: float, delta: float):
		if tc > 0.2 and not _did.has("hard"):
			_did["hard"] = true
			b.hard_move_time()
			b.hard_move_time()
		Input.action_release(hop)
		for i in jumps.size():
			if tc >= jumps[i] and not _did.has(i):
				_did[i] = true
				Input.action_press(hop)
		if wedge:   # into the blue slice of the strike that lands next, as soon as it shows
			var blue := Vector3.ZERO
			if b.hard and b.hard.move:
				for x in b.hard.move.list:
					if x.state == 1:
						blue = b.hard.move.centre + x.dir * 5.0
						break
			var left := blue - pc.global_position if blue != Vector3.ZERO and tc > 0.8 else Vector3.ZERO
			left.y = 0.0
			_steer(pc, left if left.length() > 0.5 else Vector3.ZERO)
		_ride(tc, delta, _between(pc, b, 0.5), from, to))


func s_m_rings() -> void:
	_learned("Solarch", "pyrefang", "Greatblade", Vector3(1.0, 0, 4.0), [2.0, 2.8, 3.6], [-26, 20, 13.5, 42, 1.8], [10, 17, 11.0, 40, 1.8])


func s_m_wedge() -> void:
	_learned("Astrarch", "ashveil", "Staff", Vector3(-3.0, 0, 4.5), [], [16, 24, 18.0, 44, 2.6], [-6, 20, 15.0, 42, 2.8], true)


# --- Second floors --------------------------------------------------------------------------------------------

func _under(key: String, form: String, family: String) -> PlayerController:
	var pc := await _world(form, family, Enums.Grade.ZETA, Enums.Mode.HARD)
	arena.travel_to_region(pc, RegionDef.by_key(key).id)
	await _frames(5)
	SmokeUnder.above(arena, pc)
	arena.enter_dungeon(pc)
	await _frames(5)
	arena.dungeon.run.start()
	arena.dungeon.open_portal()
	return pc


func s_b_stair() -> void:
	var pc := await _under("saltmere", "cindrel", "Lance")
	_clear_enemies(pc.global_position, 400.0)
	arena.dungeon.rooms[4].process_mode = Node.PROCESS_MODE_DISABLED
	if _leviathan() != null:
		_leviathan().free()   # it has fallen: under the water it is no "enemy", so the line above misses it
	var s := UnderTrip.open_stair(arena)
	await _frames(20)
	_put(pc, s.global_position + Vector3(4.6, 0, 6.5), s.global_position)
	_rec(func(tc: float, delta: float):
		var to: Vector3 = s.global_position + Vector3(1.1, 0, 2.6) - pc.global_position
		to.y = 0.0
		_steer(pc, to if tc > 0.5 and to.length() > 0.5 else Vector3.ZERO)
		_ride(tc, delta, s.global_position.lerp(pc.global_position, 0.4), [34, 26, 10.0, 42, 0.8], [10, 30, 6.8, 38, 0.4]))


## The Spire Leviathan falls in its own hall, as it does in a run.
func s_b_fall() -> void:
	var pc := await _distorted([], "pyrefang", "Greatblade")
	var room: AmbushRoom = arena.dungeon.rooms[4]
	_put(pc, room.global_position + Vector3(0, 0, 2.5), room.global_position)
	await _until(func(): return _leviathan() != null and _leviathan().stage == SpireLeviathan.Stage.SURFACED, 2400)
	var yaw := _behind(pc, _leviathan())
	var l := _leviathan()
	var spot := l.global_position
	_rec(func(tc: float, delta: float):
		if tc < 0.9:
			l.hp = maxf(l.hp, l.max_hp * 0.5)
			_fight(pc, delta, 4.5)
		elif not _did.has("fell"):
			_did["fell"] = true
			_steer(pc, Vector3.ZERO)
			l.phase = 3
			l.hp = 0.0
			l._on_died()
		_ride(tc, delta, pc.global_position.lerp(spot, 0.5), [yaw - 80, 27, 14.5, 44, 1.6], [yaw - 58, 24, 11.5, 42, 1.6]))


func s_b_locks() -> void:
	var pc := await _under("saltmere", "cindrel", "Lance")
	UnderTrip.go_down(arena, pc)
	await _frames(10)
	_clear_enemies(pc.global_position, 400.0)
	var f: UnderFloor = arena.dungeon
	var c: Vector3 = f.locks.global_position
	_put(pc, c + TideLocks.ISLES["middle"] + Vector3(0, 0, 1), c)
	await _frames(40)
	_rec(func(tc: float, delta: float):
		if tc > 1.3 and not _did.has("turn"):
			_did["turn"] = true
			f.locks.turn()
		_ride(tc, delta, pc.global_position, [-30, 30, 15.0, 44, 0.5], [4, 27, 12.0, 42, 0.5]))


## The great door's other side: a Knellborn wakes, then its own big move.
func _knell(key: String, form: String, family: String, move: String, phase: int, from: Array, to: Array) -> void:
	var pc := await _under(key, form, family)
	UnderTrip.go_down(arena, pc)
	await _frames(10)
	var f: UnderFloor = arena.dungeon
	_put(pc, f.boss_centre() + Vector3(0, 0, 8.5), f.boss_centre())
	await _until(func(): return _boss(Knellborn) != null, 1200)
	var b := _boss(Knellborn) as Knellborn
	b.hold = true
	b.global_position = f.boss_centre() + Vector3(0, 0, 1)
	await _frames(90)
	_put(pc, f.boss_centre() + Vector3(1.5, 0, 7.5), b.global_position)
	_rec(func(tc: float, delta: float):
		if tc > 0.3 and not _did.has("go"):
			_did["go"] = true
			b.hold = false
			b.moves.cancel_all()
			b.phase = phase
			if move == "knell":
				b._begin_knell()
			else:
				b.use(move)
		b.hp = maxf(b.hp, b.max_hp * 0.4)
		_fight(pc, delta, 3.2)
		_ride(tc, delta, _between(pc, b, 0.55), from, to))


func s_b_tolmarrow() -> void:
	_knell("saltmere", "pyrefang", "Greatblade", "knell", 1, [-24, 17, 15.0, 42, 2.2], [8, 14, 11.5, 40, 2.4])


func s_b_klaxon() -> void:
	_knell("aetherworks", "flarelock", "Launcher", "hammerfall", 1, [24, 18, 15.0, 42, 2.2], [-6, 16, 12.0, 40, 2.2])


func s_b_bellwether() -> void:
	_knell("gloamfen", "magmaul", "Warhammer", "drive", 2, [-72, 27, 17.0, 44, 1.6], [-100, 24, 15.0, 42, 1.6])


func s_b_vesper() -> void:
	_knell("skyreach", "ashveil", "Staff", "starfall", 1, [20, 20, 16.0, 42, 2.2], [-10, 17, 12.5, 40, 2.2])


# --- Distorted dungeons ------------------------------------------------------------------------------------------

func _distorted(mods: Array, form: String, family: String) -> PlayerController:
	var pc := await _world(form, family, Enums.Grade.ZETA, Enums.Mode.HARD)
	var d := Distortion.new()
	d.dungeon_id = DrownedSpire.ID
	d.mode = Enums.Mode.HARD
	for m in mods:
		d.mods.append(StringName(m))
	arena.arm_distortion(d)
	arena.travel_to_region(pc, SaltmereFlats.ID)
	await _until(func(): return is_instance_valid(arena.dungeon))
	arena.enter_dungeon(pc)
	await _frames(10)
	arena.dungeon.run.start()
	return pc


func s_d_dark() -> void:
	var pc := await _distorted(["darkness", "hastened", "elite_leads"], "pyrefang", "Twinblades")
	for r in arena.dungeon.rooms:
		r.process_mode = Node.PROCESS_MODE_DISABLED
	var at: Vector3 = arena.dungeon.layout.room_center("C")
	_clear_enemies(at, 300.0)
	_put(pc, at + Vector3(0, 0, 3.0), at)
	await _frames(60)
	_foe_list([["Gristlehop", 1.5, -2.0], ["Gristlehop", -2.2, -1.0], ["Hexlantern", 3.8, -4.0], ["Rustcarapace", 0.5, -5.0, Enums.Variant.ELITE], ["Gristlehop", -4.0, -4.0]], at, 1.0)
	_home = at
	_rec(func(tc: float, delta: float):
		_frail(0.8)
		_fight(pc, delta, 2.2, true)
		_ride(tc, delta, _between(pc, _near_foe(pc), 0.4), [-36, 26, 9.5, 42, 0.9], [2, 22, 7.0, 38, 0.9]))


## Roused boss and Champion's court: the Leviathan already in its storm, with company.
func s_d_court() -> void:
	var pc := await _distorted(["boss_phase2", "boss_super"], "magmaul", "Warhammer")
	var room: AmbushRoom = arena.dungeon.rooms[4]
	_put(pc, room.global_position + Vector3(0, 0, 2.5), room.global_position)
	await _until(func(): return _leviathan() != null and _leviathan().stage == SpireLeviathan.Stage.SURFACED, 2400)
	var yaw := _behind(pc, _leviathan())
	_rec(func(tc: float, delta: float):
		var l := _leviathan()
		if l:
			l.hp = maxf(l.hp, l.max_hp * 0.5)
		_fight(pc, delta, 4.5)
		_ride(tc, delta, _between(pc, l, 0.5), [yaw - 80, 28, 15.0, 44, 1.6], [yaw - 52, 25, 12.5, 42, 1.8]))


# --- The Lantern Deep -----------------------------------------------------------------------------------------------

func _deep(cave: int, best := 0, form := "cindrel", family := "Longblade") -> PlayerController:
	var pc := await _world(form, family, Enums.Grade.ZETA, Enums.Mode.NORMAL, "Bark Plate", func(p): p.deep_best = best)
	if cave < 0:
		arena.enter_deep(pc)
	else:
		arena.enter_deep(pc, cave)
	await _frames(20)
	arena.dungeon.run.start()
	return pc


func s_e_walk() -> void:
	var pc := await _deep(-1)
	var d: DeepDungeon = arena.dungeon
	var b := d.seg.beetle
	_clear_enemies(pc.global_position, 300.0)
	b.go()
	await _frames(150)
	_put(pc, b.global_position - b.global_basis.x * 2.6, b.global_position)
	_rec(func(tc: float, delta: float):
		var to := b.global_position - b.global_basis.x * 2.4 - b.global_basis.z * 0.6 - pc.global_position
		to.y = 0.0
		_steer(pc, to if to.length() > 0.7 else Vector3.ZERO)
		_ride(tc, delta, b.global_position.lerp(pc.global_position, 0.35), [-22, 21, 10.5, 42, 1.3], [6, 17, 7.6, 38, 1.3]))


func s_e_ambush() -> void:
	var pc := await _deep(-1)
	var d: DeepDungeon = arena.dungeon
	_put(pc, d.seg.spot(7.4, 15.9), d.seg.spot(7.4, 14.0))
	d.seg.beetle.go()
	await _until(func():
		if d.seg.beetle.state == Glimmerwick.State.CRAWL:
			_put(pc, d.seg.beetle.global_position + d.seg.beetle.global_basis.x * 2.6, d.seg.beetle.global_position)
		return d.stops[0].logic.wave_index >= 0, 5400)
	await _frames(40)
	_rec(func(tc: float, delta: float):
		_frail(0.45)
		_fight(pc, delta, 2.2, true)
		_ride(tc, delta, _between(pc, d.seg.beetle, 0.35), [-24, 36, 11.0, 42, 0.9], [0, 33, 9.5, 40, 0.9])
		root.get_camera_3d().near = 6.0)   # the mine's beams cross right in front of the lens


## Three lamps lit: the lock turns and the doors, which are the beetle, lift their wings.
func s_e_gate() -> void:
	var pc := await _deep(DeepChart.GATE, 11)
	var d: DeepDungeon = arena.dungeon
	var b := d.seg.beetle
	d.stops[0].logic.state = AmbushRoomState.State.CLEARED
	b.place_at(b.halts[d.gate_stop()] - 1.0)
	b._halt = d.gate_stop()
	b.state = Glimmerwick.State.CRAWL
	for l in d.gate_lamps:
		if not d.carrying():
			d.take_flame(pc)
		_put(pc, l.global_position + Vector3(1.6, 0, 1.6), l.global_position)
		await _frames(20)
		l.interact(pc)
		await _frames(30)
	_clear_enemies(pc.global_position, 300.0)
	for tr in d.triggers:
		tr.logic.state = AmbushRoomState.State.CLEARED
	var g: Vector3 = d.gate.global_position
	_put(pc, g + Vector3(1.6, 0, 8.0), g)
	await _frames(int(OS.get_environment("WAIT")) if OS.get_environment("WAIT") != "" else 70)
	_rec(func(tc: float, delta: float):
		_steer(pc, Vector3(0, 0, -1) if tc > seconds - 1.6 else Vector3.ZERO)
		_ride(tc, delta, g.lerp(pc.global_position, 0.4), [-16, 13, 13.0, 46, 2.6], [6, 9, 10.5, 42, 3.0]))


## The Lode Warden in its own hall: a slam between the lamps. Set up as tools/screenshot_lode.gd does, in the real gate cave.
func s_e_lode() -> void:
	var pc := await _deep(DeepChart.GATE, 11, "pyrefang", "Greatblade")
	var d: DeepDungeon = arena.dungeon
	for st in d.stops:
		st.process_mode = Node.PROCESS_MODE_DISABLED
	for tr in d.triggers:
		tr.process_mode = Node.PROCESS_MODE_DISABLED
	d.seg.beetle.place_at(d.seg.road.get_baked_length())
	d.seg.beetle.state = Glimmerwick.State.DONE
	_clear_enemies(pc.global_position, 300.0)
	var c: Vector3 = d.hall.global_position
	_put(pc, c + Vector3(-1.0, 0, 5.0), c)
	var w := SliceContent.make_enemy("Lode Warden") as LodeWarden
	w.setup("Lode Warden", 30, Enums.Variant.NORMAL, 5)
	d.add_child(w)
	w.global_position = c + Vector3(0, 0, -2)
	w.rotation.y = PI
	w.target = pc
	w._attack_timer = 999.0
	w.max_hp *= 20.0   # one great blow would reach the end of a phase, where it raises the blue shell
	w.hp = w.max_hp
	await _frames(40)
	_rec(func(tc: float, delta: float):
		if not is_instance_valid(w):
			return
		if tc > 0.3 and not _did.has("slam"):
			_did["slam"] = true
			w.use("slam")
		if tc > 2.4:
			w._attack_timer = minf(w._attack_timer, 0.2)
		w.hp = w.max_hp
		_fight(pc, delta, 3.0)
		_ride(tc, delta, _between(pc, w, 0.5), [-26, 24, 14.0, 44, 1.8], [8, 20, 11.0, 40, 1.8]))


# --- The Long Wager ---------------------------------------------------------------------------------------------------

## Waves cleared one after another, each time taking the named burden.
func _wager(form: String, family: String, taken: Array, at_break := false) -> Array:
	var pc := await _world(form, family, Enums.Grade.ZETA)
	arena.enter_wager(pc, Enums.Mode.NORMAL)
	await _frames(5)
	var w: WagerArena = arena.wager
	for i in taken.size() + (1 if at_break else 0):
		await _until(func():
			for e in w.living():
				e.receive({"damage": 1e12, "crit": false, "blocked": false, "dot": true}, pc)
			return w.run.state == WagerRun.State.BREAK, 3600)
		if i < taken.size():
			w.run.offers = [taken[i]] as Array[StringName]
			arena.push_wager(taken[i])
			await _frames(5)
	return [pc, w]


func s_w_waves() -> void:
	var got := await _wager("magmaul", "Breakers", [&"crown", &"weakening_kills", &"pickpocket"])
	var pc: PlayerController = got[0]
	var w: WagerArena = got[1]
	await _until(func(): return w.living().size() > 6, 1200)
	_put(pc, w.global_position + Vector3(0, 0, -1), w.global_position)
	_home = w.global_position + Vector3(0, 0, -2)
	_rec(func(tc: float, delta: float):
		_frail()
		_fight(pc, delta, 2.2, true)
		_ride(tc, delta, _between(pc, _near_foe(pc), 0.3), [-34, 28, 14.0, 44, 0.8], [4, 24, 9.5, 40, 0.8]))


## The table rises with three burdens on it: push on, or cash out.
func s_w_offer() -> void:
	var got := await _wager("magmaul", "Breakers", [&"rolling_tide", &"crown", &"storm_chaser", &"weakening_kills"], true)
	var w: WagerArena = got[1]
	await _frames(40)
	_device(w.table.global_position, Vector3(0, 0, 1), func(p): GameMenus.open_wager_break(arena.menu, p, arena), 1.9, [-30, 22, 10.0, 42, 1.2], [-4, 18, 7.0, 38, 1.2], 4)


func s_w_tide() -> void:
	var got := await _wager("pyrefang", "Longblade", [&"rolling_tide", &"storm_chaser"])
	var pc: PlayerController = got[0]
	var w: WagerArena = got[1]
	var fx: WagerStorms = w.effects.get(&"storm_chaser")
	await _until(func(): return fx != null and fx.storms.size() > 0 and is_instance_valid(fx.storms[0]) and fx.storms[0].is_up() and fx.storms[0].global_position.distance_to(w.global_position) < 7.0, 4000)
	_put(pc, w.clamp_inside(fx.storms[0].global_position + Vector3(0, 0, 6.0)), fx.storms[0].global_position)
	_home = w.global_position + Vector3(0, 0, -2)
	_rec(func(tc: float, delta: float):
		_frail()
		_fight(pc, delta, 2.2, true)
		_ride(tc, delta, pc.global_position, [-40, 24, 13.0, 44, 1.4], [0, 20, 10.0, 42, 1.4]))


# --- Overload -----------------------------------------------------------------------------------------------------------

## An armed Crucible at level 15: Specimen Zero, and partway it breaks out of its harness.
func s_v_fight() -> void:
	var pc := await _world("pyrefang", "Greatblade", Enums.Grade.OMEGA)
	OverloadLadder.record_clear(arena.progress, &"crucible", 14)
	arena.arm_overload(&"crucible", 15)
	arena.travel_to_region(pc, RegionDef.by_key("aetherworks").id)
	await _until(func(): return is_instance_valid(arena.dungeon))
	arena.enter_dungeon(pc)
	await _frames(5)
	var c: Vector3 = (arena.dungeon as Crucible).layout.room_center("M")
	_put(pc, c + Vector3(2.0, 0, -9.0), c)
	await _until(func(): return _boss(SpecimenZero) != null, 1200)
	var z := _boss(SpecimenZero) as SpecimenZero
	await _frames(240)
	z._attack_timer = 0.4
	_rec(func(tc: float, delta: float):
		if z.gated():
			z.gate_adds.dismiss()
			z._end_elite_gate()
		if tc > seconds * 0.45 and z.phase < 2:
			z.hp = minf(z.hp, z.max_hp * 0.6)
			z._check_phase()
		z.hp = maxf(z.hp, z.max_hp * 0.4)
		_fight(pc, delta, 3.5)
		_ride(tc, delta, _between(pc, z, 0.45), [160, 24, 17.0, 46, 3.0], [190, 20, 13.5, 42, 3.4]))


# --- Aether Faults ---------------------------------------------------------------------------------------------------------

func _fault(look: String, warden: StringName, form: String, family: String) -> Array:
	var pc := await _world(form, family, Enums.Grade.OMEGA)
	var from := FaultRooms.open_for(arena.progress)
	var s := 1
	while String(FaultMap.make(s, from).look) != look and s < 500:
		s += 1
	arena.forced_fault_seed = s
	arena.forced_warden = warden
	arena.enter_fault(pc, 9)
	await _frames(5)
	arena.dungeon.run.start()
	arena.dungeon.fault.start()
	return [pc, arena.dungeon]


## A room from another dungeon seals, the clock runs, the meter stands at two thirds.
func s_f_room() -> void:
	var got := await _fault("starfall_sanctum", &"", "pyrefang", "Twinblades")
	var pc: PlayerController = got[0]
	var d: FaultDungeon = got[1]
	for i in 4:
		d.fault.clear_room(1, 0)
	d.fault.elapsed = 431.0
	var r: AmbushRoom = d.rooms[2]
	_put(pc, r.global_position + Vector3(0, 0, 2.0), r.global_position)
	await _until(func(): return r.alive() > 2, 1500)
	await _frames(50)
	_home = r.global_position
	_rec(func(tc: float, delta: float):
		_frail(0.025)
		_fight(pc, delta, 2.2, true)
		_ride(tc, delta, _between(pc, _near_foe(pc), 0.35), [-34, 27, 12.0, 44, 0.9], [4, 23, 8.8, 40, 0.9]))


func _warden_hall(look: String, warden: StringName, kind: Variant, form: String, family: String) -> Array:
	var got := await _fault(look, warden, form, family)
	var d: FaultDungeon = got[1]
	for i in 6:
		d.fault.clear_room(1, 0)
	_put(got[0], d.warden_room.global_position + Vector3(0, 0, 8.0), d.warden_room.global_position)
	await _until(func(): return _boss(kind) != null, 1800)
	await _frames(200)
	return [got[0], d, _boss(kind)]


func _warden_shot(look: String, warden: StringName, kind: Variant, form: String, family: String, from: Array, to: Array) -> void:
	var got := await _warden_hall(look, warden, kind, form, family)
	var pc: PlayerController = got[0]
	var b: Enemy = got[2]
	_rec(func(tc: float, delta: float):
		b.hp = maxf(b.hp, b.max_hp * 0.3)
		_fight(pc, delta, 3.5)
		_ride(tc, delta, _between(pc, b, 0.5), from, to))


func s_f_astrarch() -> void:
	_warden_shot("starfall_sanctum", &"starfall_sanctum", Astrarch, "ashveil", "Wand", [-22, 21, 18.0, 46, 2.4], [8, 18, 14.0, 42, 2.6])


func s_f_solarch() -> void:
	_warden_shot("dawn_sanctum", &"dawn_sanctum", Solarch, "pyrefang", "Greatblade", [24, 20, 17.0, 46, 2.4], [-8, 17, 12.5, 42, 2.6])


## The Warden falls with time on the clock: the key climbs.
func s_f_closed() -> void:
	var got := await _warden_hall("drowned_spire", &"sunken_belfry", Knellborn, "pyrefang", "Greatblade")
	var pc: PlayerController = got[0]
	(got[1] as FaultDungeon).fault.elapsed = 388.0
	var b := got[2] as Knellborn
	b.hold = true
	_put(pc, b.global_position + Vector3(0.6, 0, 3.4), b.global_position)
	_rec(func(tc: float, delta: float):
		if tc < 1.1 and is_instance_valid(b):
			b.hp = maxf(b.hp, b.max_hp * 0.2)
			_fight(pc, delta, 3.4)
		elif not _did.has("fell"):
			_did["fell"] = true
			_steer(pc, Vector3.ZERO)
			b.phase = 3
			b.hp = 0.0
			b._on_died()
		_ride(tc, delta, _between(pc, b, 0.5), [-24, 18, 12.0, 42, 1.8], [6, 15, 9.0, 40, 1.8]))


# --- Challenge Runs ------------------------------------------------------------------------------------------------------------

func s_c_title() -> void:
	ChallengeRecords.file = "user://showcase_book.json"
	ChallengeRecords.forget()
	var save := "user://showcase_title.json"
	var p := PlayerProgress.new()
	p.form_id = &"pyrefang"
	SliceContent.starter_kit(p)
	p.level = 70
	SaveService.save(p, save)
	title = load("res://scenes/title.tscn").instantiate()
	title.save_path = save
	title.run_path = "user://showcase_none.json"
	title.live = false
	var size := root.size
	root.add_child(title)
	root.size = size   # the title applies the window settings; a recording can't change size once it has begun
	await _frames(60)
	title.ui._enter_menu()
	await _frames(130)
	var ui: TitleUI = title.ui
	ui._set_focus(TitleUI.main_ids(true).find("challenge"))
	ui._activate()
	await _frames(20)
	var names := ["Speedrun", "One Life", "Fickle Arms", "Last Ember", "Glass Shard", "Nothing Given"]
	_rec(func(tc: float, _delta: float):
		var i := mini(int(tc / (seconds / names.size())), names.size() - 1)
		if not _did.has(i):
			_did[i] = true
			var row: int = ui._rows.find_custom(func(r): return r.entry.text == names[i])
			if row >= 0:
				ui._set_focus(row))


## A run out in the world: its clock, its next split, the ember burning down and a weapon that turns into another.
func s_c_run() -> void:
	ChallengeRecords.file = "user://showcase_book.json"
	ChallengeRecords.forget()
	ChallengeRun.launch = ChallengeRun.make(ChallengeRules.CUSTOM, &"spire", {&"one_life": 1, &"ember": 1, &"fickle": 1})
	ChallengeRun.entering = true
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = "user://showcase_run_%d.json" % OS.get_process_id()
	root.add_child(arena)
	current_scene = arena
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	await _until(func(): return arena.player != null and arena.director != null)
	await _frames(10)
	_unplug()
	var pc: PlayerController = arena.player
	arena.travel_to_region(pc, SaltmereFlats.ID)
	await _until(func(): return is_instance_valid(arena.field))
	await _frames(30)
	var at: Vector3 = arena.field.layout.center(20, 22)
	_hide_signs(at, 14.0)
	_clear_enemies(at, 300.0)
	_put(pc, at, at + Vector3.RIGHT)
	_foe_list([["Gristlehop", 3.0, 0.0], ["Gristlehop", 4.4, 1.8], ["Gristlehop", 4.8, -1.6], ["Rustcarapace", 7.0, 0.4]], at, 3.0, Enums.Mode.NORMAL, 4)
	arena.director.set_process(false)
	_rec(func(tc: float, delta: float):
		arena.hud._log.hide()
		arena.director._last_us = Time.get_ticks_usec() - int(delta * 1e6)   # a slow recording, and the run's clock is the real one:
		arena.director._process(delta)   # so it is stepped by hand
		if tc > seconds * 0.5 and not _did.has("turn"):
			_did["turn"] = true
			arena.director.turn_weapon(pc)
		_frail(1.0)
		_fight(pc, delta, 2.2, true)
		_ride(tc, delta, _between(pc, _near_foe(pc), 0.35), [-36, 26, 8.6, 42, 0.9], [0, 23, 6.8, 40, 0.9]))
