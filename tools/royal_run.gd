extends SceneTree
## Step 360: scripted fights with the three Royals (the Solarch, Lunarch and Astrarch), no engine physics, like
## sovereign_run.gd: a stand-in player with endless HP deals `dps` x `hit` (the share of the time it is in reach; all of it in
## an opening or topple, where the boss's own opening multiplier applies on top). Prints per boss the time to kill, how long
## each phase lasted, the moves it got to make, the topples and the time its HP was held at a phase floor.
##   $GODOT --headless --path . --script res://tools/royal_run.gd [-- dps=330,3500 hit=0.8 lv=0 mode=0 boss=Lunarch]
## dps is before the opening multiplier. Reference: the balance bot (Lv 54-55, no build) is about 330; the owner's Lv 66
## Magmaul (a full build, playtest of 21 Dec 2026) is about 3500: 15 s a Royal before step 360.

const BOSSES := {"Solarch": 58, "Lunarch": 61, "Astrarch": 61,   # Normal: the band's floor + 3
	"Tolmarrow": 63,   # step 427: its Hard band + 3 + 3; run it with mode=1
	"Lode Warden": 25,   # step 435: depth 12 at the levels it is first met
	"Wickgulper": 36,   # step 474: depth 20 (its Overload is added below), the levels it is first met
	"Bellwether": 73,   # step 434: its Hard level + 3 + 3; mode=1 too
	"Vesper": 89,   # step 445: likewise; mode=1 too
	"Klaxon": 80,   # step 438: likewise; mode=1 too
	"Gloam Matriarch": 25}   # step 391: she shares the Royals' hold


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
	if kind == "Lode Warden":
		e.overload = DeepChart.overload(12)
	elif kind == "Wickgulper":
		e.overload = DeepChart.overload(20)
	e.setup(kind, lv, Enums.Variant.NORMAL, 7, mode as Enums.Mode)
	world.add_child(e)
	e.global_position = Vector3.ZERO
	e.target = pc
	var dt := 0.05
	var t := 0.0
	var held := 0.0
	var phase_t := [0.0, 0.0, 0.0, 0.0]
	var moves_by := [0, 0, 0, 0]
	var last := 0
	while not e.is_dead() and t < 1800.0:
		e._physics_process(dt)
		if e.hard != null:
			e.hard.tick(dt)   # step 388: from Hard up
		for n in world.get_children():
			if n.is_queued_for_deletion():
				n.free()   # the whole fight runs inside one frame
			elif n is AttackTelegraph:
				n._process(dt)
		t += dt
		phase_t[e.phase] += dt
		pc.hp = pc.max_hp   # step 438: three Knells left to ring killed the stand-in, and the boss then stood without a target
		if e._move_index != last:   # a new phase may start the rotation over
			moves_by[e.phase] += e._move_index - last if e._move_index > last else e._move_index
		last = e._move_index
		if e.pressure.holding():
			held += dt
		var share: float = 1.0 if e.is_open() else hit
		e.receive({"damage": maxi(1, roundi(dps * dt * share)), "crit": false, "blocked": false}, pc)
	print("%-9s Lv %d HP %6d  dps %5d: %s %4d s  phases %s s  moves %s  topples %d  held %d s  strikes %d  extra %d" % [kind, lv, e.max_hp, dps,
		"dead in" if e.is_dead() else "ALIVE", t, str(phase_t.slice(1).map(func(x): return roundi(x))), str(moves_by.slice(1)), e.topples, held, e.pressure.strikes,
		e.hard.uses if e.hard != null else 0])
	world.queue_free()
	await process_frame
