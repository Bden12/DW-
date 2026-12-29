extends SceneTree
## Step 562 (GDD 17 H "Attack timing"): can a crowd's attacks be parried one by one? Real recipes of all four regions, on all four
## modes, with fixed seeds, fight a player who holds their ground (every second seed with the guard up, so guard breaks come) and
## can't die. Logs the moment each enemy's attack lands on that player, and every tick the red shapes that cover them.
##
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/parry_audit.gd [-- secs=40 seeds=2 regions=saltmere,skyreach
##       recipes=swarm,elite modes=0,3 move=1 why=1 batch=8 json=<file> solo=all|<Kind>,<Kind> jobs=0 kindjobs=0 stir=1 spoil=1]
##
## Columns: hits/s = contacts a second; bad = share of neighbouring contacts by two DIFFERENT enemies more than TOGETHER s but less
## than the mode's gap apart (the ones no fresh parry can answer); pair = share within TOGETHER s (one parry answers both); over =
## the most attacks whose red shapes covered the player at once (an attack's shapes that land in one moment count once, a trail's
## one each; SPECIAL_TOKENS is the budget); shapes = the same, every shape counted; dmg/s = raw damage aimed, % of max HP a second,
## before guard, parry or dodge; wait = the longest an enemy asked for a slot, or for room in the schedule, before it attacked (s). `why=1` lists what made the bad gaps. `move=1`: the player runs a slow ring instead of standing.
## The last line counts the jobs waiting enemies took (step 566) and the crossings of a fence; `jobs=0` turns the jobs off, to compare.
## Then the jobs of each kind's own (step 580); `kindjobs=0` turns those alone off, `stir=1` gives them all something to work on
## (loose shards, hurt, fallen and stunned friends), `spoil=1` strikes whoever is at one now and then.
## `extra=0`: without the one more enemy of step 570.
## Only blows a parry could meet count: lingering hazards and status ticks don't (GDD 17 H).

const TOGETHER := 0.12
const GAPS := [0.85, 0.80, 0.75, 0.70]     # the owner's (docs/PLAN-revision-1.md), written out so the tool also judges older code
const CELL := 300.0
const TICK := 1.0 / 60.0
const REGIONS := {"saltmere": &"spire", "gloamfen": &"gloamfen", "aetherworks": &"aetherworks", "skyreach": &"skyreach"}
const PREFIX := {"fen_": "gloamfen", "aw_": "aetherworks", "sky_": "skyreach"}
const MODES := ["Normal", "Hard", "Very Hard", "Nightmare"]


## The player: everything an enemy throws at them is logged as it lands, before a parry, a guard or a dodge.
class Target extends PlayerController:
	var log_hit: Callable
	var crossings: Callable

	func receive(result: Dictionary, from: Node = null) -> void:
		if result.get("by", "") == "Fence":
			crossings.call()
		if from is Enemy and not result.get("dot", false) and not result.get("heal", false) and not result.get("hazard", false):
			log_hit.call(from, result)
		super.receive(result, from)


var secs := 40.0
var seeds := 2
var batch := 8
var move := false
var why := false
var json := ""
var solo := ""
var stir := false        # give every kind's job (step 580) something to work on: loose shards, hurt, fallen and stunned friends
var spoil := false       # strike whoever is at its job now and then
var jobs: Array = []
var crossed := 0         # fences touched, each a small hit the columns leave out
var misbooked := {}      # "kind, state" -> how late (+) or early (-) its blows landed against what it booked


func _initialize() -> void:
	_go.call_deferred()


static func region_of(id: String) -> String:
	for pre in PREFIX:
		if id.begins_with(pre):
			return PREFIX[pre]
	return "saltmere"


func _go() -> void:
	var regions: Array = REGIONS.keys()
	var recipes: Array = []
	var modes: Array = [0, 1, 2, 3]
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		match kv[0]:
			"secs": secs = float(kv[1])
			"seeds": seeds = int(kv[1])
			"batch": batch = int(kv[1])
			"move": move = kv[1] == "1"
			"why": why = kv[1] == "1"
			"json": json = kv[1]
			"jobs": GroupTactics.jobs_on = kv[1] == "1"
			"kindjobs": GroupTactics.kind_jobs_on = kv[1] == "1"
			"extra": Tuning.EXTRA_BODIES[&"field_pack"] = int(kv[1])
			"stir": stir = kv[1] == "1"
			"spoil": spoil = kv[1] == "1"
			"solo": solo = kv[1]
			"regions": regions = Array(kv[1].split(","))
			"recipes": recipes = Array(kv[1].split(","))
			"modes": modes = Array(kv[1].split(",")).map(func(m): return int(m))
	if solo != "":   # one enemy of each kind on its own, twice a kind: does every blow land when it booked? (read with why=1)
		for k in (EnemyProfiles.DATA.keys().filter(func(x): return SliceContent.ENEMIES.has(x) and EnemyProfiles.of(x).get("special", "") != "boss") if solo == "all" else Array(solo.split(","))):
			for m in modes:
				jobs.append({"id": k, "region": "saltmere", "mode": m, "seed": 562, "guard": false, "solo": true})
	for id in (Encounter.RECIPES if solo == "" else {}):
		if not region_of(id) in regions or not (recipes.is_empty() or id in recipes):
			continue
		for n in seeds:
			for m in modes:
				jobs.append({"id": id, "region": region_of(id), "mode": m, "seed": 562 + n, "guard": n % 2 == 1})
	for i in range(0, jobs.size(), batch):
		seed(562 + i)
		await _fight(jobs.slice(i, i + batch))
		printerr("%d / %d fights" % [mini(i + batch, jobs.size()), jobs.size()])
	_report()
	quit(0)


func _fight(set_: Array) -> void:
	var world := Node3D.new()
	root.add_child(world)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(shape)
	world.add_child(floor_body)
	for i in set_.size():
		@warning_ignore("integer_division")
		_open(set_[i], world, Vector3(CELL * (i % 4), 0.0, CELL * (i / 4)))
	for f in int(secs / TICK):
		await physics_frame
		Engine.time_scale = 1.0          # no hitstop: it would slow every fight in the batch
		for j in set_:
			_watch(j, f * TICK)
	for j in set_:
		for k in ["pc", "foes", "node", "tells", "was"]:
			j.erase(k)
	world.queue_free()
	await process_frame
	await process_frame


func _open(j: Dictionary, world: Node3D, at: Vector3) -> void:
	var stage: StringName = REGIONS[j.region]
	var node := Node3D.new()
	world.add_child(node)
	var p := BuildStages.make(stage, &"expected")
	var pc := Target.new()
	pc.setup(p, SliceContent.form(p.form_id))
	pc.position = at   # before it enters the tree: bodies that appear on one spot throw each other far away
	node.add_child(pc)
	pc.rng.seed = j.seed
	pc.set_meta(&"stood", at)
	j.merge({"pc": pc, "node": node, "at": at, "real_hp": pc.max_hp, "foes": [], "tells": [], "was": {}, "hits": [], "over": 0, "shapes": 0, "wait": 0.0, "waiter": "", "now": 0.0})
	pc.crossings = func(): crossed += 1
	pc.log_hit = func(e: Enemy, r: Dictionary):
		if not j.has("tells"):   # the fight is over
			return
		var how := _check_booking(pc, e)
		j.hits.append({"t": j.now, "who": e.get_instance_id(), "kind": e.kind, "dmg": float(r.get("damage", 0)) / j.real_hp, "how": how})
	node.child_entered_tree.connect(func(n: Node):
		if n is AttackTelegraph and j.has("tells"):
			j.tells.append({"t": n, "born": j.now, "who": 0}))
	var rng := RandomNumberGenerator.new()
	rng.seed = j.seed
	var wave: Array = [{"kind": j.id, "count": 1}] if j.has("solo") else Encounter.waves(j.id, rng, j.mode, Tuning.AFFINITY_WEIGHTS.saltmere, &"field_pack")[0]
	var total := wave.reduce(func(a, w): return a + int(w.get("count", 1)), 0) as int
	for w in wave:
		for _n in int(w.get("count", 1)):
			var e := SliceContent.make_enemy(w.kind)
			e.setup(w.kind, BuildStages.enemy_level(stage), w.get("variant", Enums.Variant.NORMAL), j.seed * 50 + j.foes.size() + 1, j.mode, w.get("affinity", 0))
			e.can_leash = false
			var gap := 5.0 if e.profile.get("rooted", false) else 7.0
			e.position = at + Vector3(0, 0.1, gap).rotated(Vector3.UP, TAU * j.foes.size() / total)
			node.add_child(e)
			j.foes.append(e)


## `why=1`: how far off its booking each blow landed (GroupTactics "Attack timing"): a new special that books wrong shows here.
func _check_booking(pc: Target, e: Enemy) -> String:
	var off := INF
	for b in GroupTactics.booked_by(pc, e):
		for h in b.hits:
			var d: float = clampf(GroupTactics.now(), h[0], h[1]) - GroupTactics.now()
			if absf(d) < absf(off):
				off = -d
	if absf(off) > 0.06:
		var k := "%s, %s" % [e.kind, Enemy.State.keys()[e._state]]
		misbooked[k] = misbooked.get(k, []) + ["never" if off == INF else "%+.2f" % off]
	var moved := pc.global_position.distance_to(pc.get_meta(&"stood", pc.global_position))
	return "%s %s%s" % [Enemy.State.keys()[e._state], "never" if off == INF else "%+.2f" % off, " shoved %.1f" % moved if moved > 0.5 else ""]


## `stir=1`, `spoil=1`: what a real fight would bring and a player who can't kill doesn't.
func _stir(j: Dictionary, now: float) -> void:
	if j.has("solo") or fmod(now, 2.0) >= TICK:
		return
	var foes: Array = j.foes.filter(func(e): return is_instance_valid(e) and not e.is_dead())
	var rng: RandomNumberGenerator = j.pc.rng
	if stir:
		var some: Enemy = foes[rng.randi() % foes.size()]
		some.hp = minf(some.hp, some.max_hp * 0.6)
		if some._stun_guard <= 0.0:
			some.stun(2.0)
		KindJob.note_fall(foes[rng.randi() % foes.size()])
		var p := Pickup.new()
		p.kind = Pickup.Kind.SHARDS
		p.on_collect = func(_who): return true
		j.node.add_child(p)
		p.global_position = j.at + Vector3(0, 0.2, 7.5).rotated(Vector3.UP, rng.randf() * TAU)
	if spoil:
		for e in foes:
			if e.job != null and e.hit_radius() > 0.0:
				e.receive({"damage": 1, "crit": false, "blocked": false}, j.pc)
				break


func _watch(j: Dictionary, now: float) -> void:
	_stir(j, now)
	var pc: Target = j.pc
	_place_tells(j)
	j.now = now
	if pc.global_position.distance_to(j.at) > (9.0 if move else 2.5):      # pulls and shoves work on it; then it is put back
		pc.global_position = j.at
	if move:
		var a := now * 0.6
		pc.shove(Vector3(-sin(a), 0, cos(a)) * 3.5)
	pc.max_hp = 1e9
	pc.hp = 1e9
	pc.guarding = j.guard
	pc.guard_held = now if j.guard else 0.0
	for e in j.foes:
		if is_instance_valid(e) and not e.is_dead():
			e.hp = e.max_hp
			j.was[e.get_instance_id()] = e._state
			for k in e._want:
				if e.want_rank(k) >= 0 and GroupTactics.now() - float(e._want[k][0]) > j.wait:
					j.wait = GroupTactics.now() - float(e._want[k][0])
					j.waiter = "%s, a %s slot (%s %s)" % [e.kind, k, j.id, MODES[j.mode]]
	var shapes := 0
	var attacks := {}
	j.tells = j.tells.filter(func(d): return is_instance_valid(d.t) and not d.t.is_queued_for_deletion())
	for d in j.tells:
		if d.who == -1 or not _covers(d.t, pc):
			continue
		shapes += 1
		attacks["%d %d" % [d.who, roundi((d.born + d.t.duration) * 10.0)]] = true
	if attacks.size() > j.over and why:
		printerr("%s %s t=%.1f: %s" % [j.id, MODES[j.mode], now, attacks.keys().map(func(k):
			var o := instance_from_id(int(k.split(" ")[0]))
			return "%s lands %.1f" % [o.kind if o is Enemy else "?", int(k.split(" ")[1]) * 0.1])])
	j.over = maxi(j.over, attacks.size())
	j.shapes = maxi(j.shapes, shapes)


static func _covers(t: AttackTelegraph, pc: Combatant) -> bool:
	var p := pc.global_position
	var m := pc.telegraph_margin()
	match t.shape:
		AttackTelegraph.Shape.LINE: return AttackTelegraph.point_in_line(p, t.global_position, t.direction, t.length, t.width, m)
		AttackTelegraph.Shape.CONE: return AttackTelegraph.point_in_cone(p, t.global_position, t.direction, t.radius, t.angle_degrees, m)
	return AttackTelegraph.point_in_circle(p, t.global_position, t.radius, m)


## Whose each new red shape is: the enemy its landing calls, or the one that has just begun a special (nearest first). Not danger
## (a ward's blue circle), a fence's line (crossing it is counted apart) or nobody's (a flashfire over two fields): -1, it doesn't count.
func _place_tells(j: Dictionary) -> void:
	for d in j.tells:
		if d.who != 0 or not is_instance_valid(d.t):
			continue
		d.who = -1
		var t: AttackTelegraph = d.t
		if t.has_meta(&"fence") or not t.color.is_equal_approx(SignalPalette.map_signal(AttackTelegraph.DANGER)) \
				or FieldEffect.live_fields(self).any(func(f): return f.reacting and f.global_position.distance_to(t.global_position) < t.radius + 1.0):
			continue
		for c in t.landed.get_connections():
			var o = (c.callable as Callable).get_object()
			if o is Enemy:
				d.who = o.get_instance_id()
		if d.who != -1:
			continue
		var best := INF
		for e in j.foes:
			if not is_instance_valid(e) or e.is_dead() or not e._state in [Enemy.State.SPECIAL, Enemy.State.TRAVEL]:
				continue
			var far: float = e.global_position.distance_to(t.global_position) + (0.0 if j.was.get(e.get_instance_id(), -1) != e._state else 100.0)
			if far < best:
				best = far
				d.who = e.get_instance_id()


# --- The report -------------------------------------------------------------------------------------------------------------------

func _sum(list: Array) -> Dictionary:
	var out := {"fights": list.size(), "hits": 0, "pairs": 0, "bad": 0, "together": 0, "over": 0, "shapes": 0, "dmg": 0.0, "wait": 0.0, "waiter": "", "why": {}}
	for j in list:
		out.over = maxi(out.over, j.over)
		out.shapes = maxi(out.shapes, j.shapes)
		if j.wait > out.wait:
			out.wait = j.wait
			out.waiter = j.waiter
		out.hits += j.hits.size()
		for i in j.hits.size():
			out.dmg += j.hits[i].dmg
			if i == 0 or j.hits[i].who == j.hits[i - 1].who:
				continue
			out.pairs += 1
			var dt: float = j.hits[i].t - j.hits[i - 1].t
			if dt <= TOGETHER + 0.001:
				out.together += 1
			elif dt < GAPS[j.mode] - 0.001:
				out.bad += 1
				var k := "%s > %s" % [j.hits[i - 1].kind, j.hits[i].kind]
				out.why[k] = out.why.get(k, []) + ["%s %d t=%.2f +%.2f (%s, %s)" % [j.id, j.mode, j.hits[i].t, dt, j.hits[i - 1].how, j.hits[i].how]]
	return out


func _row(name: String, list: Array) -> Dictionary:
	var s := _sum(list)
	var t := maxf(1.0, s.fights * secs)
	print("%-12s %-10s %6d %7.2f %6.1f%% %6.1f%% %5d %6d %8.1f%% %6.1f" % [name, MODES[list[0].mode], s.fights, s.hits / t,
		100.0 * s.bad / maxf(1.0, s.pairs), 100.0 * s.together / maxf(1.0, s.pairs), s.over, s.shapes, 100.0 * s.dmg / t, s.wait])
	return s


func _report() -> void:
	print("\nPARRY AUDIT  %d s a fight, %d seeds, the player %s; gaps %s" % [int(secs), seeds, "running a ring" if move else "holding their ground", GAPS])
	print("%-12s %-10s %6s %7s %7s %7s %5s %6s %9s %6s" % ["region", "mode", "fights", "hits/s", "bad", "pair", "over", "shapes", "dmg/s", "wait"])
	var all := {}
	for r in REGIONS:
		for m in 4:
			var mine: Array = jobs.filter(func(j): return j.region == r and j.mode == m)
			if not mine.is_empty():
				all["%s %d" % [r, m]] = _row(r, mine)
	for m in 4:
		var mine: Array = jobs.filter(func(j): return j.mode == m)
		if not mine.is_empty():
			var s := _row("ALL", mine)
			if why:
				print("    waited longest: %s" % s.waiter)
				var keys: Array = s.why.keys()
				keys.sort_custom(func(a, b): return s.why[a].size() > s.why[b].size())
				for k in keys.slice(0, 12):
					print("    %3d  %s   %s" % [s.why[k].size(), k, ", ".join(s.why[k].slice(0, 3))])
	var hours := jobs.size() * secs / 60.0
	print("jobs, a minute of fight: %.1f sides blocked, %.1f shots beside the player, %.1f fences (crossed %.2f)" % [GroupTactics.job_count.block / hours,
		GroupTactics.job_count.herd / hours, GroupTactics.job_count.fence / hours, crossed / hours])
	var n: Dictionary = GroupTactics.job_count
	print("jobs of their own, a minute of fight: %.1f (%s)" % [n.kind.values().reduce(func(x, y): return x + y, 0) / hours,
		", ".join(n.kind.keys().map(func(k): return "%s %.1f" % [k, n.kind[k] / hours]))])
	print("  cut short by a turn %.1f, spoiled %.1f, helped a friend %.1f, pushed %.1f, hurt %.1f, shots stopped %.1f" % [n.cut / hours, n.spoiled / hours,
		n.helped / hours, n.push / hours, n.hurt / hours, n.stopped / hours])
	if why:
		for k in misbooked:
			print("  off its booking  %-34s %3d  %s" % [k, misbooked[k].size(), ", ".join(misbooked[k].slice(0, 6))])
	if json != "":
		var f := FileAccess.open(json, FileAccess.WRITE)
		f.store_string(JSON.stringify(all))
