extends SceneTree
## Step 396 (GDD 08 "Threat points"): what each regular kind is worth in threat points, measured in live fights. Every kind
## runs its own brain, alone, against a player of the build its region expects (BuildStages `expected`) who stands still
## (pulls and shoves move them) and can't die; the damage is weighted as balance_run.gd's skilled player takes it. About a minute.
##
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/threat_table.gd [-- secs=60 seeds=4 variant=2 kinds=Siltmaw,Mirebulb]
##   ... -- packs seeds=6      every recipe's first wave fought to the end (wards, heals, orders and all) by a player who kills at
##                             the expected build's pace: its points against the share of max HP it really costs
##
## points = sqrt(damage a second x seconds to kill), against a Gristlehop's at the same level and build (= 1). The square
## root is what adds up over a pack: N alike cost about N x N x damage x time, because the last waits for the others to die.
## Columns: hurt = skilled damage a second against the yardstick's; life = its HP behind its defence (and plates), over the
## share of the time it can be hit at all, likewise; bind = share of the time you are Bound; now = Encounter.THREAT (its
## measured part and its hand-set bonus). `!` = the measured part is more than TOLERANCE off.
## Not seen here, so set by hand (Encounter.THREAT_BONUS): what a kind does for its pack (wards, heals, orders), Bind, a front guard.

const CELL := 90.0
const BATCH := 48              # fights at once
const TOLERANCE := 0.35        # share the table may differ from the measurement before it is flagged
const DODGE_TAKEN := 0.25      # as balance_run.gd: telegraphed hits a skilled player still takes (and the statuses they leave)
const PARRIED := 0.25
const GUARDED := 0.5
const TRAP_TAKEN := 0.15
const YARDSTICK := "Gristlehop"

## `packs`: damage a second of the expected build (tools/power_table.gd, behind the middle regular's defence), the share of the
## time a person spends hitting, and how fast they reach the next enemy.
# From before step 509, when power_table.gd read builds about 1.9x too weak. Kept: the pack costs of step 396 are fitted to them.
const DPS := {&"spire": 249.0, &"gloamfen": 330.0, &"aetherworks": 702.0, &"skyreach": 936.0}
const HITTING := 0.6
const WALK := 6.0
const SWING := 0.5
const PACK_SECS := 120.0
const PACK_BATCH := 8          # small: every enemy looks through all the others, so big batches crawl

var secs := 60.0
var packs := false
var seeds := 4
var variant := 0
var world: Node3D


func _initialize() -> void:
	_go.call_deferred()


static func stage_of(kind: String) -> StringName:
	if kind in Encounter.REGION2_KINDS:
		return &"gloamfen"
	if kind in Encounter.REGION3_KINDS:
		return &"aetherworks"
	return &"skyreach" if kind in Encounter.REGION4_KINDS else &"spire"


static func skilled(r: Dictionary) -> float:
	if r.get("hazard", false):
		return TRAP_TAKEN
	if r.get("telegraphed", false) or r.get("dot", false):
		return DODGE_TAKEN
	if not r.get("guardable", false):
		return 1.0
	return GUARDED * (1.0 if r.get("blocked", false) else Tuning.GUARD_DAMAGE_MULT) + (1.0 - PARRIED - GUARDED)


func _go() -> void:
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		match kv[0]:
			"packs": packs = true
			"secs": secs = float(kv[1])
			"seeds": seeds = int(kv[1])
			"variant": variant = int(kv[1])
			"kinds": only = kv[1].split(",")
	seed(396)
	if packs:
		await _go_packs()
		quit(0)
		return
	var jobs: Array = []
	for s in [&"spire", &"gloamfen", &"aetherworks", &"skyreach"]:
		for n in seeds * 2:   # the yardstick divides everything: measure it twice as long
			jobs.append({"kind": YARDSTICK, "stage": s, "seed": 100 + n, "v": Enums.Variant.NORMAL, "yard": true})
	for k in Encounter.ROLES:
		if only.is_empty() or k in only:
			for n in seeds:
				jobs.append({"kind": k, "stage": stage_of(k), "seed": 200 + n, "v": variant, "yard": false})
	for i in range(0, jobs.size(), BATCH):
		await _fight(jobs.slice(i, i + BATCH))
	_report(jobs)
	quit(0)


func _open_world() -> void:
	world = Node3D.new()
	root.add_child(world)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(shape)
	world.add_child(floor_body)


func _player(stage: StringName, seed_: int, at: Vector3) -> PlayerController:
	var p := BuildStages.make(stage, &"expected")
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(p.form_id))
	world.add_child(pc)
	pc.rng.seed = seed_
	pc.global_position = at
	return pc


func _fight(batch: Array) -> void:
	_open_world()
	for i in batch.size():
		var j: Dictionary = batch[i]
		var at := Vector3(CELL * (i % 8), 0.0, CELL * (i / 8))
		var pc := _player(j.stage, j.seed, at)
		var e := SliceContent.make_enemy(j.kind)
		e.setup(j.kind, BuildStages.enemy_level(j.stage), j.v, j.seed)
		world.add_child(e)
		# A rooted kind can't come to you: near enough for a whip, past a turret's blind spot.
		var gap := 5.0 if e.profile.get("rooted", false) else 7.0
		e.global_position = at + Vector3(0, 0.1, gap).rotated(Vector3.UP, float(j.seed))
		var hard := e.max_hp / DamageCalc.mitigation(e.stats.defense)
		if EnemyProfiles.is_robot(j.kind):   # plates: this much more damage before it falls
			hard *= 1.0 + float(Tuning.ROBOT.plate_share) * (1.0 - float(Tuning.ROBOT.plate_taken))
		j.merge({"pc": pc, "e": e, "at": at, "drift": 1.5 if gap < 6.0 else 5.0, "hp": pc.max_hp, "hurt": 0.0, "raw": 0.0, "hard": hard, "up": 0, "bound": 0, "n": 0})
		pc.damaged.connect(func(_w, r: Dictionary):
			if not r.get("heal", false):
				j.raw += float(r.damage) / j.hp
				j.hurt += float(r.damage) / j.hp * skilled(r))
	for f in int(secs * Engine.physics_ticks_per_second):
		await physics_frame
		for j in batch:
			var pc: PlayerController = j.pc
			if pc.global_position.distance_to(j.at) > j.drift:   # pulls and shoves work on it; then it is put back
				pc.global_position = j.at
			pc.hp = pc.max_hp
			j.n += 1
			j.bound += 1 if pc.statuses.has(Enums.Status.BIND) else 0
			if is_instance_valid(j.e) and not j.e.is_dead():
				j.e.hp = j.e.max_hp
				j.up += 1 if j.e.collision_layer != 0 or j.e._latch_host != null else 0
	for j in batch:
		j.erase("pc")
		j.erase("e")
	world.queue_free()
	await process_frame
	await process_frame


func _mean(jobs: Array, key: String) -> float:
	return jobs.reduce(func(a, j): return a + float(j[key]), 0.0) / maxf(1.0, jobs.size())


func _life(jobs: Array) -> float:
	return _mean(jobs, "hard") / maxf(0.1, _mean(jobs, "up") / maxf(1.0, _mean(jobs, "n")))


func _report(jobs: Array) -> void:
	print("\nTHREAT TABLE  %s, %d fights of %d s a kind; 1 = a %s of the same level" % [Enums.VARIANT_NAMES[variant], seeds, int(secs), YARDSTICK])
	print("%-20s %-12s %-10s %6s %6s %6s %6s %5s %8s %12s" % ["kind", "stage", "role", "raw%/s", "hurt", "life", "up", "bind", "points", "now"])
	var off := 0
	var ratios: Array = []
	for s in [&"spire", &"gloamfen", &"aetherworks", &"skyreach"]:
		var yard: Array = jobs.filter(func(j): return j.yard and j.stage == s)
		print("-- %s: a %s takes %.2f%% of max HP a second (skilled)" % [s, YARDSTICK, _mean(yard, "hurt") / secs * 100.0])
		for k in Encounter.ROLES:
			var mine: Array = jobs.filter(func(j): return not j.yard and j.kind == k and j.stage == s)
			if mine.is_empty():
				continue
			var hurt := _mean(mine, "hurt") / maxf(0.0001, _mean(yard, "hurt"))
			var life := _life(mine) / _life(yard)
			var pts := sqrt(hurt * life)
			var now := Encounter.threat_measured(k) * Encounter.variant_mult(variant)
			ratios.append(pts / maxf(0.01, now))
			var bad := absf(pts - now) > maxf(0.3, now * TOLERANCE)
			off += 1 if bad else 0
			print("%-20s %-12s %-10s %6.2f %6.2f %6.2f %5d%% %4d%% %8.2f %6.2f +%.2f%s" % [k, s, Encounter.role(k), _mean(mine, "raw") / secs * 100.0, hurt, life,
				roundi(_mean(mine, "up") / _mean(mine, "n") * 100.0), roundi(_mean(mine, "bound") / _mean(mine, "n") * 100.0), pts, now,
				float(Encounter.THREAT_BONUS.get(k, 0.0)), "  !" if bad else ""])
	ratios.sort()
	print("median measured / table: %.2f; %d of %d flagged" % [ratios[ratios.size() / 2], off, ratios.size()])


# --- packs: do the points add up? -------------------------------------------------------------------

static func stage_of_recipe(id: String) -> StringName:
	for pre in {"fen_": &"gloamfen", "aw_": &"aetherworks", "sky_": &"skyreach"}:
		if id.begins_with(pre):
			return {"fen_": &"gloamfen", "aw_": &"aetherworks", "sky_": &"skyreach"}[pre]
	return &"spire"


func _go_packs() -> void:
	var jobs: Array = []
	for id in Encounter.RECIPES:
		for n in seeds:
			jobs.append({"id": id, "stage": stage_of_recipe(id), "seed": 300 + n})
	for i in range(0, jobs.size(), PACK_BATCH):
		await _fight_packs(jobs.slice(i, i + PACK_BATCH))
	print("\nPACKS  each recipe's first wave, Normal, %d fights; cost = share of max HP a skilled player loses" % seeds)
	print("%-20s %-12s %7s %7s %7s %7s %6s" % ["recipe", "band", "points", "cost", "secs", "cost/p", "left"])
	var rows: Array = []
	for id in Encounter.RECIPES:
		var mine: Array = jobs.filter(func(j): return j.id == id)
		rows.append({"id": id, "p": _mean(mine, "points"), "c": _mean(mine, "hurt") * 100.0, "t": _mean(mine, "t"), "left": _mean(mine, "left")})
	for r in rows:
		print("%-20s %-12s %7.1f %6.1f%% %6.1fs %7.2f %6.1f" % [r.id, Encounter.RECIPES[r.id].get("size", "-"), r.p, r.c, r.t, r.c / r.p, r.left])
	print("rank agreement of points and cost (1 = same order): %.2f" % _spearman(rows))


static func _spearman(rows: Array) -> float:
	var ranks := {}
	for key in ["p", "c"]:
		var sorted := rows.duplicate()
		sorted.sort_custom(func(a, b): return a[key] < b[key])
		for i in sorted.size():
			ranks[key + sorted[i].id] = i
	var d := 0.0
	for r in rows:
		d += pow(ranks["p" + r.id] - ranks["c" + r.id], 2.0)
	var n := float(rows.size())
	return 1.0 - 6.0 * d / (n * (n * n - 1.0))


func _fight_packs(batch: Array) -> void:
	_open_world()
	for i in batch.size():
		var j: Dictionary = batch[i]
		var at := Vector3(CELL * (i % 4), 0.0, CELL * (i / 4))
		var pc := _player(j.stage, j.seed, at)
		var lv := BuildStages.enemy_level(j.stage)
		var rng := RandomNumberGenerator.new()
		rng.seed = j.seed
		var wave: Array = Encounter.waves(j.id, rng, Enums.Mode.NORMAL)[0]
		var foes: Array = []
		var total := wave.reduce(func(a, w): return a + int(w.get("count", 1)), 0) as int
		for w in wave:
			for _n in int(w.get("count", 1)):
				var e := SliceContent.make_enemy(w.kind)
				e.setup(w.kind, lv, w.get("variant", Enums.Variant.NORMAL), j.seed * 50 + foes.size() + 1, Enums.Mode.NORMAL, w.get("affinity", 0))
				world.add_child(e)
				var gap := 5.0 if e.profile.get("rooted", false) else 7.0
				e.global_position = at + Vector3(0, 0.1, gap).rotated(Vector3.UP, TAU * foes.size() / total)
				foes.append(e)
		var yard := SliceContent.make_enemy(YARDSTICK)
		yard.setup(YARDSTICK, lv, Enums.Variant.NORMAL, 3)
		j.merge({"pc": pc, "at": at, "hp": pc.max_hp, "hurt": 0.0, "points": Encounter.wave_cost(wave), "foes": foes, "t": 0.0, "wait": 1.0, "on": null,
			"blow": DPS[j.stage] / DamageCalc.mitigation(yard.stats.defense) * HITTING * SWING, "left": 0})
		yard.free()
		pc.damaged.connect(func(_w, r: Dictionary):
			if j.has("foes") and not j.foes.is_empty() and not r.get("heal", false):
				j.hurt += float(r.damage) / j.hp * skilled(r))
	var step := 1.0 / Engine.physics_ticks_per_second
	for f in int(PACK_SECS / step):
		await physics_frame
		var busy := false
		for j in batch:
			j.foes = j.foes.filter(func(e): return is_instance_valid(e) and not e.is_dead())
			if j.foes.is_empty():
				continue
			busy = true
			j.t += step
			var pc: PlayerController = j.pc
			if pc.global_position.distance_to(j.at) > 5.0:
				pc.global_position = j.at
			pc.hp = pc.max_hp
			j.wait -= step
			if j.wait <= 0.0:
				_strike(j)
		if not busy:
			break
	for j in batch:
		j.left = j.foes.size()
		for k in ["pc", "foes", "on"]:
			j.erase(k)
	world.queue_free()
	await process_frame
	await process_frame


## One swing at the enemy in hand; when it is gone, warded or under the ground, the next one after the walk to it: healers and
## warders first, then the commander, then whoever is nearest. Every other swing gets round a front guard.
func _strike(j: Dictionary) -> void:
	var up: Array = j.foes.filter(func(e): return (e.collision_layer != 0 or e._latch_host != null) and not e.shielded())
	if up.is_empty():
		j.wait = 0.1
		return
	if not is_instance_valid(j.on) or not j.on in up:
		var me: Vector3 = j.pc.global_position
		up.sort_custom(func(a, b): return _order(a, me) < _order(b, me))
		j.on = up[0]
		j.wait = maxf(0.0, j.on.global_position.distance_to(me) - 2.0) / WALK + 0.1
		return
	j.swings = int(j.get("swings", 0)) + 1
	j.on.receive({"damage": roundi(j.blow * DamageCalc.mitigation(j.on.stats.defense)), "crit": false, "blocked": false},
		j.pc if j.swings % 2 == 0 else null)
	j.wait = SWING


static func _order(e: Enemy, me: Vector3) -> float:
	var first: float = {"underling": 0.0, "commander": 100.0, "support": 200.0}.get(Encounter.role(e.kind), 300.0)
	return first + e.global_position.distance_to(me)
