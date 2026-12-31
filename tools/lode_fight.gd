extends SceneTree
## Step 667: the Lode Warden fought by a stand-in that plays it like a person: it steps out of the red it has noticed (after REACT s; a share of the
## marks it never notices), goes to a light when the Hush is on it, kills what carries one, and hits the boss when it is in reach. Real hall, real
## Hush, real physics; endless tries (a fall fills it up and is counted). For before-and-after numbers, not for "is it fun".
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/lode_fight.gd [-- kit=gloamfen lv=24 mode=0 dps=200 runs=3 seed=1 miss=0.25]
## Prints a run: time, phases, falls, the share of max HP lost a minute (and by the Hush), and what the room and the light bearers did.

const REACT := 0.45
const WALK := 6.0
const STAY := 0.75            # s a mark is still kept out of after it has landed (what runs down a lane comes after it)
const MOST := 900.0

var kit := "gloamfen"
var lv := 24
var mode := 0
var dps := 200.0
var runs := 3
var seed0 := 1
var miss := 0.25

var pc: PlayerController
var boss: LodeWarden
var hall: LodeHall
var light: DeepLight
var rng := RandomNumberGenerator.new()
var marks := {}               # telegraph id -> {g: outline, from: when it is noticed (INF never), till}
var lost := 0.0
var falls := 0
var by := {}                 # s spent on what
var hit_by := {}             # and the shares of max HP lost to what, before a guard
var bearer_hp := 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var k := a.get_slice("=", 0)
		if k in ["kit", "lv", "mode", "dps", "runs", "seed", "miss"]:
			set("seed0" if k == "seed" else k, type_convert(a.get_slice("=", 1), typeof(get("seed0" if k == "seed" else k))))
	_go.call_deferred()


func _go() -> void:
	await process_frame
	for i in runs:
		await _fight(seed0 + i)
	quit(0)


func _fight(s: int) -> void:
	rng.seed = s
	seed(s)
	marks.clear()
	lost = 0.0
	falls = 0
	var stage := Node3D.new()
	root.add_child(stage)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	stage.add_child(floor_body)
	hall = LodeHall.new()
	light = DeepLight.new()
	hall.light = light
	hall.mode = mode as Enums.Mode
	hall.overload = DeepChart.overload(12)
	stage.add_child(light)
	stage.add_child(hall)
	var pr := SaveService.load_progress("res://tests/fixtures/%s_entry.json" % kit)
	pr.level = lv
	pc = PlayerController.new()
	pc.setup(pr, SliceContent.form(pr.form_id))
	stage.add_child(pc)
	pc.recompute_stats(true)
	pc.set_physics_process(false)
	pc.global_position = Vector3(0, 0, 8)
	var band := DeepChart.band(12, mode as Enums.Mode)
	boss = SliceContent.make_enemy("Lode Warden") as LodeWarden
	boss.overload = DeepChart.overload(12)
	boss.setup("Lode Warden", Difficulty.enemy_level(band.x, band.y, lv, mode as Enums.Mode) + 3, Enums.Variant.NORMAL, s, mode as Enums.Mode)
	stage.add_child(boss)
	boss.global_position = Vector3(0, 0, -4)
	var hush := DeepHush.new()
	var t := 0.0
	var phase_t := [0.0, 0.0, 0.0, 0.0]
	var hush_lost := 0.0
	var phase_falls := [0, 0, 0, 0]
	var owed := 0.0
	var pay := 0.0
	var disk := 0.0
	var worst := 0.0
	var extra := ""
	var caught := 0
	var topples := 0
	by = {"dodge": 0, "light": 0, "bearer": 0, "boss": 0, "walk": 0}
	hit_by = {}
	pc.damaged.connect(func(_w, r: Dictionary) -> void:
		var k := "room" if r.get("hazard", false) else "blow" if r.get("telegraphed", false) else "other"
		hit_by[k] = snappedf(hit_by.get(k, 0.0) + r.get("damage", 0) / pc.max_hp, 0.01))
	var hp := pc.hp
	var dt := 1.0 / 60.0
	while is_instance_valid(boss) and not boss.is_dead() and t < MOST:
		await physics_frame
		if not is_instance_valid(boss) or boss.is_dead():
			break
		t += dt
		phase_t[boss.phase] += dt
		caught = boss.caught
		topples = boss.topples
		if "carts_hit" in boss:
			extra = "  room %s hit %d, carts into it %d, snuffed %d, baited %d, bearers %d, killed %d, HP %d" % [str(hall.room.ran), hall.room.hits, boss.carts_hit, boss.snuffed,
				boss.baited, boss.bearers_called, hall.drops_made, bearer_hp]
		lost += maxf(hp - pc.hp, 0.0) / pc.max_hp
		owed += hush.tick(dt, light.light_at(pc.global_position) > -DeepDungeon.SLACK)
		worst = maxf(worst, hush.stacks)
		pay += dt
		if pay >= 1.0:
			pay = 0.0
			if owed > 0.0:
				var d := FloorHazard.damage_for(pc, owed, Enums.Element.DARK)
				pc.hp -= d
				lost += d / pc.max_hp
				hush_lost += d / pc.max_hp
			owed = 0.0
		disk -= dt
		if pc.hp < pc.max_hp * 0.45 and pc.hp > 0.0 and disk <= 0.0:
			disk = 20.0
			pc.hp = minf(pc.hp + pc.max_hp * 0.35, pc.max_hp)
		if pc.hp <= 0.0:
			falls += 1
			phase_falls[boss.phase] += 1
			pc.hp = pc.max_hp
			hush.clear()
		hp = pc.hp
		_play(t, dt, hush)
		hp = pc.hp
	print("%s Lv %d mode %d dps %d seed %d: %s %d s  phases %s  falls %d %s  HP lost a minute %d%% (Hush %d%%, most stacks %d)  caught %d topples %d%s" % [kit, lv, mode, dps, s,
		"won in" if t < MOST else "NOT WON", t, str(phase_t.slice(1).map(func(x): return roundi(x))), falls, str(phase_falls.slice(1)), roundi(lost / t * 6000.0),
		roundi(hush_lost / t * 6000.0), ceili(worst), caught, topples, extra + "  time on: %s  hits: %s" % [str(by), str(hit_by)]])
	stage.queue_free()
	await process_frame
	await process_frame


## One step of the stand-in.
func _play(t: float, dt: float, hush: DeepHush) -> void:
	for m in get_nodes_in_group("telegraphs"):
		if not (m is AttackTelegraph) or not m.is_danger():
			continue
		var id: int = m.get_instance_id()
		if not marks.has(id):
			marks[id] = {"from": INF if rng.randf() < miss else t + REACT, "till": 0.0, "g": {}}
		marks[id].g = m.outline()
		marks[id].till = t + float(m.get_meta("stay", STAY))
	var red: Array = []
	for id in marks.keys():
		if marks[id].till < t:
			marks.erase(id)
		elif marks[id].from <= t:
			red.append(marks[id].g)
	for h in get_nodes_in_group("hazards"):      # the roof's own rings
		if h is DeepFall and h.look() == &"warn":
			var id: int = h.get_instance_id()
			if not marks.has(id):
				marks[id] = {"from": INF if rng.randf() < miss else t + REACT}
			marks[id].till = t + 0.1
			marks[id].g = {"shape": AttackTelegraph.Shape.CIRCLE, "o": h.global_position, "r": DeepFall.RADIUS[h.kind] + (DeepFall.STRIDE if h.marks.size() > 1 else 0.0)}
			if marks[id].from <= t:
				red.append(marks[id].g)
	var here := pc.global_position
	var margin := pc.telegraph_margin() + 0.35
	var goal := here
	var foe: Enemy = null
	var bad := func(p: Vector3) -> bool: return red.any(func(g): return AttackTelegraph.inside(g, p, margin))
	if bad.call(here):
		goal = _nearest_clear(here, bad)
	else:
		var carriers := get_nodes_in_group("enemies").filter(func(e): return e != boss and e is Enemy and not e.is_dead() and e.hit_radius() > 0.0)
		carriers.sort_custom(func(a, b): return a.global_position.distance_to(here) < b.global_position.distance_to(here))
		var want_light: bool = hush.stacks >= 3.0 or (hush.stacks > 0.0 and light.light_at(here) > 0.0)
		var spot := _nearest_light(here) if want_light else here
		if want_light and (light.light_at(here) > 0.3 or spot.distance_to(here) < 9.0):
			goal = spot
			foe = boss
		elif not carriers.is_empty() and (want_light or carriers[0].global_position.distance_to(here) < 5.0):
			foe = carriers[0]
		else:
			foe = boss
		if foe != null and goal == here and not (want_light and foe == boss) and foe.hit_radius() > 0.0:
			var off := here - foe.global_position
			off.y = 0.0
			goal = foe.global_position + off.normalized() * (foe.hit_radius() + 0.9)
	if foe != null and foe != boss:
		bearer_hp = foe.max_hp
	by["dodge" if bad.call(here) else "light" if goal != here and foe == boss and light.light_at(here) < 0.3 and hush.stacks >= 3.0 else "boss" if foe == boss else "bearer"] += dt
	goal.y = 0.0
	var next := here.move_toward(Vector3(clampf(goal.x, -hall.half.x + 0.6, hall.half.x - 0.6), here.y, clampf(goal.z, -hall.half.y + 0.6, hall.half.y - 0.6)), WALK * dt)
	if boss.hit_radius() > 0.0:      # never through it
		var o := next - boss.global_position
		o.y = 0.0
		if o.length() < boss.body_radius + 0.4:
			next = boss.global_position + (o.normalized() if o.length() > 0.05 else Vector3.BACK) * (boss.body_radius + 0.4)
			next.y = here.y
	if not bad.call(next) or bad.call(here):
		pc.global_position = next
	if foe != null and foe.hit_radius() > 0.0 and Vector2(foe.global_position.x - here.x, foe.global_position.z - here.z).length() < foe.hit_radius() + 1.6:
		_owe += dps * dt
		if _owe >= dps * 0.4:      # a blow every 0.4 s
			foe.receive({"damage": roundi(_owe), "crit": false, "blocked": false}, pc)
			_owe = 0.0


var _owe := 0.0


func _nearest_clear(here: Vector3, bad: Callable) -> Vector3:
	for d: float in [1.0, 2.0, 3.0, 4.5, 6.0, 8.0]:
		for i in 16:
			var p := here + Vector3(sin(TAU * i / 16.0), 0, cos(TAU * i / 16.0)) * d
			if absf(p.x) < hall.half.x - 0.6 and absf(p.z) < hall.half.y - 0.6 and not bad.call(p):
				return p
	return here


func _nearest_light(here: Vector3) -> Vector3:
	var best := here
	var near := INF
	for l in light.lamps:
		if l.power <= 0.3 or l.radius < 2.0 or l.node is LodeWarden or l.radius > 20.0:
			continue
		var s := DeepLight.spot(l)
		s.y = here.y
		var d: float = s.distance_to(here) - float(l.radius) * l.power * 0.7
		if d < near:
			near = d
			best = s + (here - s).limit_length(float(l.radius) * l.power * 0.6)
	return best
