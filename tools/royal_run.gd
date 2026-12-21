extends SceneTree
## Step 360: scripted fights with the three Royals (the Solarch, Lunarch and Astrarch), no engine physics, like
## sovereign_run.gd: a stand-in player with endless HP deals `dps` x `hit` (the share of the time it is in reach; all of it in
## an opening or topple, where the boss's own opening multiplier applies on top). Prints per boss the time to kill, how long
## each phase lasted, the moves it got to make, the topples and the time its HP was held at a phase floor.
##   $GODOT --headless --path . --script res://tools/royal_run.gd [-- dps=330,3500 hit=0.8 lv=0 mode=0 boss=Lunarch]
## dps is before the opening multiplier. Reference: the balance bot (Lv 54-55, no build) is about 330; the owner's Lv 66
## Magmaul (a full build, playtest of 21 Dec 2026) is about 3500: 15 s a Royal before step 360.

## What-ifs, played by this tool only: hpx = HP x; cool = moves the boss must finish after a topple before its gauge fills again;
## floor = moves each phase must make before HP can pass that phase's threshold; notopple=1 = the gauge never fills.
var opt := {"hpx": 1.0, "cool": 0.0, "floor": 0.0, "notopple": 0.0}

const BOSSES := {"Solarch": 58, "Lunarch": 61, "Astrarch": 61}   # Normal: the band's floor + 3


## A bare stand-in for the Dawn Sanctum's court: no pillars, no mirrors.
class Court extends Node3D:
	var court_posts: Array = []
	var court_pillars: Array = []
	var court_live: Array = []
	func pillars_standing() -> int:
		return 0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var list := [330.0, 1000.0, 3500.0]
	var hit := 0.8
	var lv := 0
	var mode := 0
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dps="):
			list = Array(a.substr(4).split(",")).map(func(s): return float(s))
		if a.begins_with("hit="):
			hit = float(a.substr(4))
		if a.begins_with("lv="):
			lv = int(a.substr(3))
		if a.begins_with("mode="):
			mode = int(a.substr(5))
		if a.begins_with("boss="):
			only = a.substr(5)
		for k in opt:
			if a.begins_with(k + "="):
				opt[k] = float(a.substr(k.length() + 1))
	print("what-if: %s" % str(opt))
	for kind in BOSSES:
		if only != "" and kind != only:
			continue
		for dps in list:
			await _fight(kind, lv if lv > 0 else int(BOSSES[kind]), dps, hit, mode)
	quit(0)


func _fight(kind: String, lv: int, dps: float, hit: float, mode: int) -> void:
	var world := Court.new()   # the Solarch asks its arena for pillars and mirrors
	root.add_child(world)
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	world.add_child(pc)
	pc.global_position = Vector3(3, 0, 0)
	pc.max_hp = 1.0e9
	pc.hp = pc.max_hp
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, lv, Enums.Variant.NORMAL, 7, mode as Enums.Mode)
	world.add_child(e)
	e.global_position = Vector3.ZERO
	e.target = pc
	e.max_hp *= opt.hpx
	e.hp = e.max_hp
	var since_topple := 99
	var seen_topples := 0
	var dt := 0.05
	var t := 0.0
	var held := 0.0
	var phase_t := [0.0, 0.0, 0.0, 0.0]
	var moves_by := [0, 0, 0, 0]
	var last := 0
	while not e.is_dead() and t < 1800.0:
		e._physics_process(dt)
		for n in world.get_children():
			if n is AttackTelegraph:
				n._process(dt)
		t += dt
		phase_t[e.phase] += dt
		if e._move_index != last:   # a new phase may start the rotation over
			var made: int = e._move_index - last if e._move_index > last else e._move_index
			moves_by[e.phase] += made
			since_topple += made
		last = e._move_index
		if e.topples > seen_topples:
			seen_topples = e.topples
			since_topple = 0
		if opt.notopple > 0.0 or since_topple < opt.cool:
			e.break_gauge = 0.0
		var share: float = 1.0 if e.is_open() else hit
		e.receive({"damage": _allowed(e, dps * dt * share, moves_by[e.phase]), "crit": false, "blocked": false}, pc)
		if opt.floor > 0.0 and moves_by[e.phase] < opt.floor and e.hp <= _floor_hp(e) + 1.0:
			held += dt
	print("%-9s Lv %d HP %6d  dps %5d: %s %4d s  phases %s s  moves %s  topples %d  held %d s" % [kind, lv, e.max_hp, dps,
		"dead in" if e.is_dead() else "ALIVE", t, str(phase_t.slice(1).map(func(x): return roundi(x))), str(moves_by.slice(1)), e.topples, held])
	world.queue_free()
	await process_frame


## The HP this phase may not pass until it has made `floor` moves (the last phase's floor is 1 HP).
func _floor_hp(e: Enemy) -> float:
	return e.max_hp * float(e.PHASE_HP[e.phase]) if e.phase < e.MAX_PHASE else 1.0


func _allowed(e: Enemy, dmg: float, made: int) -> int:
	if opt.floor > 0.0 and made < opt.floor:
		var mult := 1.5 if e.is_open() else 1.0
		dmg = minf(dmg, maxf(0.0, e.hp - _floor_hp(e)) / mult)
		return int(dmg)
	return maxi(1, roundi(dmg))
