extends SceneTree
## Step 540 (plan row F5): guns as a gunner uses them. power_table.gd stands at one distance and never aims; this holds Aim, lets it go,
## stands near or far, and shoots at groups and at enemies that die, so aim, distance, blast and kill pieces all count.
##
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/gun_table.gd -- [guns | pieces] [stage=hard tier=expected weapon=Rifle arm=sight|powder|point part=1/3]
##
## A hit looks at every enemy, so many fights in one world are very slow: give one weapon= a run, `pieces` in parts, side by side.
## guns    each gun in each form's hands, and each form's own blade first.
## pieces  one gun, one Flarelock kit, one piece changed at a time (tree arm, keystone, ascendancy arm, minor trait).
## Places: near 3 m, far 85% of the gun's reach (9 m at most), pack = four that die and are replaced, 6 m or the reach. hip = no Aim, aim = held
## throughout, snap = held, let go for the last 2 s of every four,
## charge = every shot held to a full charge (hip). A charge a kill has made ready is always used. Numbers = damage a second (a pack's: HP taken off it, overkill not counted).
## The enemy has no resistances. Not counted: movement, being hit.

const SECS := 30.0
const POOL := 1.0e7
const SEEDS := 2
const GUNS := SliceContent.GUNNER_ARMS

var cells: Array = []
var stage := {}
var tier := &"expected"


func _initialize() -> void:
	_go.call_deferred()


func _process(_d: float) -> bool:
	_thaw()
	return false


func _thaw(_v: float = 0.0) -> void:
	Engine.time_scale = 1.0   # a hit's freeze must not slow the other fights (power_table.gd)


func _go() -> void:
	var opt := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else ""
	stage = BuildStages.stage(StringName(opt.get("stage", "hard")))
	tier = StringName(opt.get("tier", "expected"))
	BuildStages.arm_instead = opt.get("arm", "")
	for id in 3:
		PlayerInput.ensure(id)
	create_tween().tween_method(_thaw, 0.0, 1.0, 1.0e6)
	await process_frame
	var world := Node3D.new()
	root.add_child(world)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(shape)
	world.add_child(floor_body)
	var rows: Array = _piece_rows(opt.get("weapon", "Rifle")) if "pieces" in opt else _gun_rows(opt.get("weapon", ""))
	var of: PackedStringArray = opt.get("part", "1/1").split("/")
	rows = [rows[0]] + range(1, rows.size()).filter(func(n): return n % int(of[1]) == int(of[0]) - 1).map(func(n): return rows[n])
	for r in rows:
		for c in r.cols:
			for i in SEEDS:
				_add(world, r, c, i)
	Input.action_press(PlayerInput.action(1, "aim"))
	var t := 0.0
	while t < SECS:
		await physics_frame
		var step := 1.0 / Engine.physics_ticks_per_second
		t += step
		Reactions.clock_override = t
		if fmod(t, 4.0) < 2.0:
			Input.action_press(PlayerInput.action(2, "aim"))
		else:
			Input.action_release(PlayerInput.action(2, "aim"))
		for c in cells:
			_tick(world, c, step)
	_print(rows)
	quit(0)


func _gun_rows(only: String) -> Array:
	var rows := [
		{"name": "Longblade, Pyrefang", "form": &"pyrefang", "weapon": "Longblade", "cols": [["near", "hip"], ["pack", "hip"]]},
		{"name": "Double-Head Axe, Magmaul (charged)", "form": &"magmaul", "weapon": "Double-Head Axe", "play": "charge", "cols": [["near", "hip"], ["pack", "hip"]]}]
	for g in GUNS if only == "" else [only]:
		for f in [&"pyrefang", &"magmaul", &"flarelock"]:
			rows.append({"name": "%s, %s" % [g, String(f).capitalize()], "form": f, "weapon": g,
				"cols": [["near", "hip"], ["near", "aim"], ["far", "aim"], ["far", "snap"], ["near", "snap"], ["pack", "aim"], ["pack", "snap"], ["pack", "charge"]]})
	return rows


func _piece_rows(gun: String) -> Array:
	var cols := [["near", "hip"], ["near", "aim"], ["far", "aim"], ["far", "snap"], ["pack", "aim"], ["pack", "charge"], ["near", "charge"]]
	var base := {"form": &"flarelock", "weapon": gun, "cols": cols}
	var rows := [base.merged({"name": "no tree, no ascendancy", "nodes": [], "asc": []})]
	var t := PassiveTrees.for_form(&"flarelock")
	for id in t.nodes:
		var n: Dictionary = t.nodes[id]
		if n.kind != PassiveTree.SMALL:
			rows.append(base.merged({"name": "+ " + n.name, "nodes": [id], "asc": []}))
	for a in Ascendancy.tree_for(&"flarelock").nodes.values():
		rows.append(base.merged({"name": "* " + a.name, "nodes": [], "asc": [a.id]}))
	for m in FormTraits.minors(&"flarelock"):
		rows.append(base.merged({"name": "- " + m.name, "nodes": [], "asc": [], "minor": m.id}))
	return rows


func _add(world: Node3D, r: Dictionary, col: Array, i: int) -> void:
	BuildStages.weapon_instead = r.weapon
	var p := BuildStages.make(stage.key, tier, r.form, r.get("kind", &"crit"))
	if r.has("nodes"):
		var held := {}
		for id in r.nodes:
			held[StringName(id)] = 0
		p.tree_nodes[r.form] = held
	if r.has("asc"):
		p.ascendancy[r.form] = r.asc.map(func(n): return StringName(n))
	if r.has("minor"):
		p.minor_traits[r.form] = StringName(r.minor)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(p.form_id))
	pc.player_id = {"aim": 1, "snap": 2}.get(col[1], 0)   # after setup, which makes it player 0
	world.add_child(pc)
	pc.rng.seed = 534 + i
	pc.build.rng.seed = 534 + i
	var at := Vector3(60.0 * (cells.size() % 40), 0.0, 60.0 * (cells.size() / 40))
	var c := {"row": r, "col": col, "pc": pc, "at": at, "foes": [], "done": 0.0, "kills": 0, "hold": 0.0, "held": false, "charge": r.get("play", "") == "charge" or col[1] == "charge"}
	_spawn(world, c)
	var reach: float = pc.weapon.reach
	var gap: float = {"near": minf(3.0, reach * 0.6), "far": minf(9.0, reach * 0.85), "pack": minf(6.0, reach * 0.6)}[col[0]]
	c.from = at + Vector3(0, 0, gap + c.foes[0].hit_radius())
	pc.global_position = c.from
	cells.append(c)


func _spawn(world: Node3D, c: Dictionary) -> void:
	var lv := BuildStages.enemy_level(stage.key, c.pc.progress.level)
	for off in [Vector3.ZERO, Vector3(1.7, 0, -0.6), Vector3(-1.7, 0, -0.6), Vector3(0, 0, -2.0)] if c.col[0] == "pack" else [Vector3.ZERO]:
		var e := SliceContent.make_enemy("Stormwing")
		e.setup("Stormwing", lv, Enums.Variant.NORMAL, 3, stage.mode)
		world.add_child(e)
		e.global_position = c.at + off
		e.set_physics_process(false)
		e.stats.resistances.fill(0.0)
		if c.col[0] != "pack":
			e.max_hp = POOL
			e.hp = POOL
		c.foes.append(e)
		c["full"] = e.max_hp


func _tick(world: Node3D, c: Dictionary, step: float) -> void:
	var pc: PlayerController = c.pc
	pc.hp = pc.max_hp
	pc.global_position = c.from
	var alive: Array = c.foes.filter(func(e): return is_instance_valid(e) and not e.is_dead())
	c.kills += c.foes.size() - alive.size()
	c.foes = alive
	if alive.is_empty():
		_spawn(world, c)
	var foe: Combatant = c.foes[0]
	var to := foe.global_position - pc.global_position
	pc.look_at(foe.global_position, Vector3.UP)
	pc.aim_yaw = pc.rotation.y
	pc.aim_dist = clampf(Vector2(to.x, to.z).length(), 3.0, pc.weapon.reach)
	c.hold -= step
	if pc._swing_cd > 0.0 or c.hold > 0.0:
		return
	var ready := pc.build.mod(BuildEvents.MOD_CHARGE_READY) > 0.0
	if ready:
		pc.build.consume(BuildEvents.MOD_CHARGE_READY)
	if ready or c.charge and c.held:
		pc.charge_attack()
	else:
		pc.attack_once()
		c.hold = pc.charge_needed() if c.charge else 0.0
	c.held = c.charge and not c.held


func _dps(c: Dictionary) -> float:
	var hurt := 0.0
	for e in c.foes:
		if is_instance_valid(e):
			hurt += e.max_hp - maxf(e.hp, 0.0)
	return (hurt + c.kills * float(c.full)) / SECS


func _print(rows: Array) -> void:
	print("\nGUNS  %s, %s kit, %d x %d s a number" % [stage.name, tier, SEEDS, int(SECS)])
	var base: Dictionary = {}
	for r in rows:
		var parts: Array = []
		for col in r.cols:
			var mine := cells.filter(func(c): return c.row == r and c.col == col)
			var d: float = mine.reduce(func(a, c): return a + _dps(c), 0.0) / mine.size()
			var key := "%s %s" % col
			if r.has("nodes"):
				base[key] = base.get(key, d)
				parts.append("%s %5d %+4d%%" % [key, d, roundi((d / base[key] - 1.0) * 100)])
			else:
				parts.append("%s %5d" % [key, d])
		print("%-36s %s" % [r.name, " | ".join(parts)])
