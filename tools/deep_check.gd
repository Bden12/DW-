extends SceneTree
## Step 404: a trip down the Lantern Deep end to end in the real scene, headless. Enemies are felled by script: this
## checks the plumbing (the shaft, the beetle's halts, the Hush, seams, lamps, the cache, the save), not the fight.
## Run the parts side by side: $GODOT --headless --fixed-fps 60 --path . --script res://tools/deep_check.gd -- run
## and the same with -- fall (the way in from the Spire, a knock-out, leaving early), and -- gen [seed...] (generated
## caves, step 408: each played from the shaft to the lampstead and home; at depths and kinds from the chart, step 413),
## -- endless [depth...] (step 446: the same played below the Drowned Gate, the Basalt Organ first),
## -- bad [depth...] (step 460: the same in a hazard cave),
## -- gate [hard] (step 435: the Lode Warden's hall as a trip meets it: bars, posts, each phase, the way home),
## -- colossus [depth] [nightmare] (step 474: the Wickgulper as a trip meets it, and the Fault Key it drops),
## and -- chart (step 413: choosing, paying, pressing on from a held lampstead, great lamps, glowmoss from region 1).

var arena
var p: PlayerController
var fails := 0
var fall := "fall" in OS.get_cmdline_user_args()
var bad := "bad" in OS.get_cmdline_user_args()
var endless := bad or "endless" in OS.get_cmdline_user_args()
var gen := endless or "gen" in OS.get_cmdline_user_args()
var chart := "chart" in OS.get_cmdline_user_args()
var gate := "gate" in OS.get_cmdline_user_args()
var colossus := "colossus" in OS.get_cmdline_user_args()
var part := "colossus" if colossus else "fall" if fall else ("bad" if bad else "endless" if endless else "gen" if gen else ("chart" if chart else ("gate" if gate else "run")))
var SAVE := "user://deep_check_%s_%d.json" % [part, OS.get_process_id()]
var _ticks := 0


func _ok(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _initialize() -> void:
	SaveService.erase(SAVE)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = SAVE
	root.add_child(arena)
	_run.call_deferred()


## A script error stops `_run` without ending the process: give up after a while.
func _physics_process(_delta: float) -> bool:
	_ticks += 1
	if _ticks > 60 * (1600 if gen else (800 if gate or colossus else 400)):
		print("FAIL ran out of time")
		quit(1)
		return true
	return false


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _stand(at: Vector3) -> void:
	p.global_position = at + Vector3(0, 0.1, 0)
	p.velocity = Vector3.ZERO
	p.snap_visual()


## Dies as it would to a blow: the signal, then its own end (which frees it; without that a dead body can walk home and heal).
func _fell(e: Enemy) -> void:
	e.hp = 0.0
	e.died.emit(e)
	e._on_died()


func _heal() -> void:
	if colossus or (gate and "hard" in OS.get_cmdline_user_args()):      # its blows are boss_hits.gd's to judge: at this level one on Nightmare would end the trip
		p.max_hp = 1.0e7
	p.hp = p.max_hp


func _deep() -> DeepDungeon:
	return arena.dungeon as DeepDungeon


## Keeps you two metres beside the beetle until `until` holds, felling whatever comes. Returns whether it did, the
## closest any enemy arrived to the rock, and how many there were.
func _follow(until: Callable, seconds: float) -> Dictionary:
	var d := _deep()
	var seen := {}
	var rock := -INF
	for i in int(seconds * 60.0):
		if until.call():
			return {"ok": true, "seen": seen.size(), "rock": rock}
		_heal()
		var b := d.seg.beetle
		var at := b.global_position + b.global_basis.x * 2.2
		if p.global_position.distance_to(at) > 0.4:
			_stand(at)
		await physics_frame
		for e in get_nodes_in_group("enemies"):
			if e is Enemy and not e.is_dead() and not seen.has(e.get_instance_id()):
				seen[e.get_instance_id()] = true
				var gap: float = d.seg.rock.edge_distance(e.global_position.x, e.global_position.z)
				rock = maxf(rock, gap)
				if gap > -0.9:      # close to the wall: say who, and who is about
					print("     %s (variant %d) arrived %.2f m clear of rock; others: %s" % [e.kind, e.variant, -gap, get_nodes_in_group("enemies").filter(
						func(o): return o is Enemy and o != e and not o.is_dead()).map(func(o): return "%s v%d at %.1f m, %.2f clear" % [o.kind, o.variant,
							o.global_position.distance_to(e.global_position), -d.seg.rock.edge_distance(o.global_position.x, o.global_position.z)])])
			elif e is Enemy and not e.is_dead() and i % 20 == 0:
				_fell(e)
	return {"ok": false, "seen": seen.size(), "rock": rock}


func _run() -> void:
	await _frames(5)
	p = arena.player
	arena.progress.level = 20
	p.recompute_stats(true)
	if fall:
		await _fall_run()
		return
	if gen:
		await _gen_run()
		return
	if chart:
		await _chart_run()
		return
	if gate:
		await _gate_run()
		return
	if colossus:
		await _colossus_run()
		return
	var pr: PlayerProgress = arena.progress
	_ok(arena.enter_deep(p), "down from camp")
	var d := _deep()
	_ok(arena.zone == "dungeon" and not arena.camp.is_inside_tree() and pr.deep_open, "the camp waits outside, and the way stays known")
	_ok(arena.score.area == &"deep", "the Deep plays its own score")   # step 592
	await _frames(120)
	_ok(d.seg.beetle.state == Glimmerwick.State.WAIT and d.hush.count() == 0, "the beetle waits for you at the foot of the shaft")
	await _marrow(d, pr)
	_stand(d.seg.spot(7.4, 15.9))
	await _frames(10)
	_ok(d.seg.beetle.state == Glimmerwick.State.CRAWL, "and sets off with you")
	for n in 2:
		var r: Dictionary = await _follow(func(): return d.seg.beetle.state == Glimmerwick.State.HALT, 30.0)
		_ok(r.ok and not d.stops[n].is_cleared(), "it halts at stop %d" % (n + 1))
		r = await _follow(func(): return d.stops[n].is_cleared(), 40.0)
		_ok(r.ok and r.seen > 0, "stop %d is won over %d enemies" % [n + 1, r.seen])
		_ok(r.rock < -0.6, "nobody came up inside the rock (%.1f m clear)" % -r.rock)
		r = await _follow(func(): return d.seg.beetle.state == Glimmerwick.State.CRAWL, 5.0)
		_ok(r.ok, "and the beetle moves on")
	_ok(arena._timer_text().contains("Stops 2 / 2"), "the panel counts them")
	# Out in the dark, with nothing about.
	d.seg.beetle.state = Glimmerwick.State.WAIT
	for t in d.triggers:
		t.set_physics_process(false)
	_stand(d.seg.spot(18.5, 8.5))
	_heal()
	await _frames(100)
	_ok(p.hp == p.max_hp and d.hush.count() == 0 and d.seg.light.grip > 0.2, "the grace: a warning, no hurt (HP %d/%d, %d stacks, grip %.2f, on you: %s)" % [
		roundi(p.hp), roundi(p.max_hp), d.hush.count(), d.seg.light.grip, p.statuses.active.keys()])
	await _frames(300)
	_ok(p.hp < p.max_hp and p.statuses.has(Enums.Status.HUSH), "then the Hush builds (%d stacks) and drains (%d%% HP left)" % [
		d.hush.count(), roundi(100.0 * p.hp / p.max_hp)])
	var lamp: DeepWaylamp = d.seg.waylamps.filter(func(w): return w.position.distance_to(d.seg.spot(15.4, 8.2)) < 0.5)[0]
	_stand(lamp.global_position + Vector3(0, 0, 1.4))
	await _frames(2)
	_ok(arena._nearest_interactable(p) == lamp, "the waylamp is in reach")
	arena._on_interact(p)
	await _frames(240)
	var hp := p.hp
	await _frames(90)
	_ok(lamp.lit and d.hush.count() == 0 and not p.statuses.has(Enums.Status.HUSH) and p.hp >= hp, "a lit waylamp takes the Hush off")
	# Seams, and the cache behind the cracked one.
	var glass := d.glass
	var seam: DeepSeam = d.seg.seams.filter(func(s): return s.amount == Tuning.DEEP_SEAM_GLASS[1])[0]
	seam.interact(p)
	seam.interact(p)
	_ok(d.glass == glass + Tuning.DEEP_SEAM_GLASS[1], "a seam pays once, more in a pocket")
	var cell := Vector2i(16, 3)
	_ok(d.is_blocked(cell), "the cracked seam shuts the cache")
	await _throws(d)
	_ok(not d.is_blocked(cell), "and gives way to a blast cap")
	d.chests[0].interact(p)
	await _frames(5)
	_ok(d.chests[0].opened, "the cache's chest opens")
	await _gear(d, pr)
	# The last stand.
	pr.deep_dry = Tuning.DEEP_GEAR_DROP.sure - 1      # step 676: this is the trip that is sure to pay
	d.seg.beetle.go()
	var end: Dictionary = await _follow(func(): return d.seg.beetle.state == Glimmerwick.State.DONE, 40.0)
	_ok(end.ok, "the beetle docks")
	await _frames(150)
	_ok(d.seg.light.light_at(d.seg.spot(9.5, 5.5)) > 1.0, "and the lampstead's circle opens")
	end = await _follow(func(): return d.done, 60.0)
	_ok(end.ok and end.seen >= 7, "the lampstead is held against %d" % end.seen)
	_ok(d.portal != null and d.chest != null and pr.deep_best == 1, "a chest, a way up, and the depth on record")
	_ok(pr.deep_dry == Tuning.DEEP_GEAR_DROP.sure, "the trip counts as a dry one until something drops")
	d.chest.interact(p)
	await _frames(5)
	var deep_drops: Array = arena.find_children("*", "Pickup", true, false).filter(func(k): return k.loot.get("item") is GearItem and DeepGear.is_deep(k.loot.item))
	_ok(d.chest.opened and pr.deep_dry == 0 and (deep_drops.size() == 1 or pr.inventory.gear.any(func(g): return DeepGear.is_deep(g))), "and the lampstead's chest gives a piece of Deep gear (%s)" % [
		deep_drops.map(func(k): return k.loot.name)])
	var total := d.glass
	var held := pr.deepglass
	arena._on_portal_used(p)
	await _frames(200)
	_ok(pr.inventory.gear.any(func(g): return DeepGear.is_deep(g)), "it comes home with you")
	_ok(not arena.in_deep() and arena.region == &"" and arena.zone == "camp" and arena.camp.is_inside_tree(), "home")
	_ok(pr.deepglass == held + total and total > 0, "with all %d deepglass" % total)
	_ok(arena._sun.shadow_enabled and not arena._env.volumetric_fog_enabled, "and the camp's own light")
	_ok(pr.inventory.quick_slots == _slots, "the camp's quick slots are back")
	_ok(get_nodes_in_group("enemies").is_empty() and not p.statuses.has(Enums.Status.HUSH), "nothing followed")
	var back := SaveService.load_progress(SAVE)
	_ok(back != null and back.deepglass == held + total and back.deep_open and back.deep_best == 1 and back.deep_ranks == {&"lamp": 1}, "the save has it")
	_done()


var _slots: Array = []


## Marrow at the foot of the shaft: the gift, a purchase that the beetle feels at once, and the light he keeps.
func _marrow(d: DeepDungeon, pr: PlayerProgress) -> void:
	_slots = pr.inventory.camp_slots()
	_stand(d.marrow.global_position + d.marrow.global_basis * Vector3(0, 0, -1.6))
	await _frames(3)
	_ok(arena._nearest_interactable(p) == d.marrow, "Marrow is in reach")
	pr.deepglass = Tuning.DEEP_PRICES[0] + 2 * int(Tuning.DEEP_STOCK[DeepShop.CAP].price)
	arena._on_interact(p)
	_ok(arena.menu.is_open() and pr.inventory.disk_count(DeepShop.SEED) == 2, "he trades, and gives a newcomer something to throw")
	var page := GameMenus._marrow_page(arena.menu, p, arena)
	page[0].action.call()
	page[6].action.call()
	arena.menu.close()
	_ok(pr.inventory.quick_slots.has(DeepShop.SEED) and pr.inventory.quick_slots.has(DeepShop.CAP), "both are on a quick slot")
	await _frames(100)
	_ok(is_equal_approx(d.seg.beetle.radius, 10.0), "a wider lamp shows at once (%.1f m)" % d.seg.beetle.radius)
	_ok(d.seg.light.light_at(d.marrow.global_position) > 4.0, "his own lamp is a safe place")


## Step 676: the Lampwright Plate widens the beetle's own lamp the moment it is worn, and light a kill leaves is lent.
func _gear(d: DeepDungeon, pr: PlayerProgress) -> void:
	var drop := {"rarity": Enums.Rarity.RARE, "grade": 0, "prime": false, "chip_slots": 0, "stat_roll": 1.0, "affixes": 0}
	var core := pr.equipment.core
	var board := pr.equipment.board
	var wide := d.seg.beetle.radius
	pr.equipment.core = DeepGear.make(arena.rng, &"deep_lamplighter", drop)
	pr.equipment.board = DeepGear.make(arena.rng, &"deep_afterglow", drop)
	p._sync_chip_rules()
	await _frames(100)
	_ok(is_equal_approx(d.seg.beetle.radius, wide + 1.5), "the Lampwright Plate: the lamp reaches %.1f m" % d.seg.beetle.radius)
	_stand(d.seg.spot(18.5, 8.5))
	var foe := d.stops[0]._materialize("Rustcarapace", 5, 0, d.seg.spot(18.5, 7.5))
	foe.set_physics_process(false)
	_heal()
	d.hush.clear()      # what the walk here put on you
	_ok(d.seg.light.light_at(p.global_position) < 0.0, "dark, before the kill")
	p.build.fire(BuildEvents.KILL, {"enemy": foe, "result": {}})
	await _frames(20)
	_ok(d.seg.light.light_at(p.global_position) > 3.0 and d.seg.light.lent > 0.2 and d.hush.count() == 0, "a kill lights you, on loan (%.1f s used, %.1f m, %d stacks)" % [d.seg.light.lent, d.seg.light.light_at(p.global_position), d.hush.count()])
	for i in 32:
		p.build.fire(BuildEvents.KILL, {"enemy": foe, "result": {}})
		_heal()
		await _frames(30)
	_ok(d.seg.light.guttered and d.hush.count() > 3 and d.seg.light.light_at(p.global_position) < 0.0, "kills without end: it gutters out, and the Hush builds all the same (%d stacks)" % d.hush.count())
	_fell(foe)
	pr.equipment.core = core
	pr.equipment.board = board
	p._sync_chip_rules()
	await _frames(100)
	_ok(is_equal_approx(d.seg.beetle.radius, wide), "taken off, the lamp draws in again")


## A seed in the dark, and a cap on the cracked seam beside an enemy, with you in the blast.
func _throws(d: DeepDungeon) -> void:
	var inv: Inventory = p.progress.inventory
	_stand(d.seg.spot(15.5, 7.6))
	_heal()
	p.rotation.y = 0.0
	_ok(d.seg.light.light_at(d.seg.spot(15.5, 6.2)) < 0.0, "dark, before the seed")
	_ok(p.use_disk(inv.quick_slots.find(DeepShop.SEED)) and inv.disk_count(DeepShop.SEED) == 1, "a glowseed leaves the bag")
	await _frames(80)
	var s: DeepThrown = d.find_children("*", "DeepThrown", true, false)[0]
	_ok(s.landed and d.seg.light.light_at(s.global_position) > 5.0 and d.seg.rock.edge_distance(s.position.x, s.position.z) < -0.6, "it lights its circle, clear of rock")
	s.left = 0.3
	await _frames(40)
	_ok(d.seg.light.light_at(d.seg.spot(15.5, 6.2)) < 0.0, "and burns down")
	_stand(d.seg.spot(16.5, 5.2))
	await _frames(2)
	var hp := p.hp
	var foe := d.stops[0]._materialize("Rustcarapace", 40, 0, d.seg.spot(16.5, 4.8))
	foe.set_physics_process(false)      # so any hurt to you would be the cap's
	_ok(p.use_disk(inv.quick_slots.find(DeepShop.CAP)), "a blast cap follows")
	await _frames(110)
	_ok(d.seg.cracks[0].is_broken and p.hp >= hp, "the seam breaks and you are unhurt (%d of %d HP before)" % [roundi(p.hp), roundi(hp)])
	_ok(foe.is_dead() or foe.hp < foe.max_hp, "the enemy beside it is not")
	if not foe.is_dead():
		_fell(foe)


func _gen_run() -> void:
	var pr: PlayerProgress = arena.progress
	pr.deep_best = 1
	var seeds: Array = Array(OS.get_cmdline_user_args()).filter(func(a): return a.is_valid_int()).map(func(a): return int(a))
	if seeds.is_empty():
		seeds = [13, 19] if bad else ([13, 18] if endless else [1, 2, 3, 4])   # 19: this chart has no bad ground at 18
	for n: int in seeds:
		arena.forced_deep_seed = n
		pr.deep_seed = 402
		var ids: Array = DeepChart.of(pr).keys().filter(func(id): return id != DeepChart.GATE)
		var id: int = ids[(n * 11) % ids.size()]
		if endless:      # `n` is the depth: one road held down to it
			pr.deep_held.assign([DeepChart.FIRST])
			pr.deep_best = 1
			id = DeepChart.FIRST
			while pr.deep_best < n:
				var below: Array = DeepChart.of(pr)[id].links.filter(func(k: int) -> bool: return DeepChart.of(pr)[k].depth == pr.deep_best + 1)
				id = below[0]
				if pr.deep_best == n - 1:
					if bad:      # step 460: the road to this depth is held; any bad ground there will do
						var hazards := DeepChart.of(pr).values().filter(func(c): return c.depth == n and c.kind == DeepChart.HAZARD)
						if hazards.is_empty():
							_ok(false, "depth %d has no bad ground on this chart: name another" % n)
							return
						id = hazards[0].id
						for k: int in DeepChart.of(pr)[id].links:
							if DeepChart.of(pr)[k].depth < n:
								DeepChart.hold(pr, k)
					break
				DeepChart.hold(pr, id)
		_ok(arena.enter_deep(p, id), "seed %d: down" % n)
		var d := _deep()
		print("     depth %d, %s, Overload %d" % [d.depth, d.kind, d.overload])
		print("     ", ", ".join(d.map.sections))
		_ok(d.map.seed == n, "a generated cave, not the first one")
		await _frames(60)
		_ok(d.seg.beetle.state == Glimmerwick.State.WAIT, "the beetle waits")
		var live := d.hazards.size() + d.falls.size()
		_ok(d.seg.biome == DeepBiome.at(d.depth, arena.progress.deep_seed) and arena._deep_look == d.seg.biome and live >= 2, "%s, its own air, %d hazards" % [DeepBiome.NAMES[d.seg.biome], live])
		var struck := [0]
		d.hazard_hit.connect(func(_h, _q, _a): struck[0] += 1)
		for f in d.falls:
			f.hurt.connect(func(_q, _a): struck[0] += 1)
		_stand(d.seg.road.sample_baked(12.0))
		await _frames(10)
		_ok(d.seg.beetle.state == Glimmerwick.State.CRAWL, "and sets off")
		await _frames(20)
		for i in d.triggers.size():      # step 451: there from the start, hidden but for their eyes
			var t: DeepStop = d.triggers[i]
			var lying := get_nodes_in_group(t.group_name())
			if d.map.lurks[i].size() > 4:
				_ok(lying.is_empty(), "a gate lamp's sleepers wait for the lamp")
				continue
			var hid := lying.filter(func(e): return e.veiled and e.model.veil > 0.99)
			var lit := lying.filter(func(e): return d.seg.light.light_at(e.global_position) > -DeepVeil.SLACK)
			var rock: float = lying.map(func(e): return d.seg.rock.edge_distance(e.global_position.x, e.global_position.z)).max() if not lying.is_empty() else 0.0
			_ok(lying.size() > 0 and lying.all(func(e): return e._dormant()) and hid.size() + lit.size() == lying.size() and rock < -0.5,
				"pocket %d: %d asleep, %d hidden, %d lit, %.1f m clear of rock" % [i + 1, lying.size(), hid.size(), lit.size(), -rock])
		for k in d.stops.size():
			var r: Dictionary = await _follow(func(): return d.stops[k].is_cleared(), 120.0)
			_ok(r.ok and r.seen > 0 and r.rock < -0.6, "stop %d won over %d (%.1f m clear of rock)" % [k + 1, r.seen, -r.rock])
			await _follow(func(): return d.seg.beetle.state == Glimmerwick.State.CRAWL, 5.0)
		if d.kind == DeepChart.HAZARD:      # this bot walks beside the beetle and never waits
			_ok(d.map.bands.size() >= 4 and struck[0] > 0, "the bad ground is live: %d hits on one who never looks" % struck[0])
		else:
			_ok(struck[0] == 0, "beside the beetle no hazard ever reached you (%d hits)" % struck[0])
		d.seg.beetle.set_physics_process(false)
		for h: Node3D in (d.hazards + d.falls).filter(func(x): return x is DeepFall or x.kind != FloorHazard.Kind.MIRE).slice(0, 4):
			struck[0] = 0
			_stand(h.to_global(h.marks[0]) if h is DeepFall else h.global_position)
			for i in 60 * 11:
				_heal()
				if struck[0] > 0 or p.statuses.has(Enums.Status.POISON):
					break
				await physics_frame
			_ok(struck[0] > 0 or p.statuses.has(Enums.Status.POISON), "but stand in its %s and you know it" % h.map_kind())
			p.statuses.clear_debuffs(true)
		for t in d.triggers:
			for i in 60 * 30:
				_heal()
				if t.is_cleared():
					break
				if i % 60 == 0:
					_stand(t.global_position)
				await physics_frame
				for e in get_nodes_in_group("enemies"):
					if e is Enemy and not e.is_dead() and i % 20 == 0:
						_fell(e)
			_ok(t.is_cleared(), "the pocket's sleepers wake and fall")
		for c in d.seg.cracks:
			for i in BreakableWall.HITS_TO_BREAK:
				c.strike()
		for c in d.chests:
			c.interact(p)
		await _frames(5)
		_ok(d.chests.all(func(c): return c.opened), "%d cache(s) opened" % d.chests.size())
		for m in d.seg.seams:
			m.interact(p)
		d.seg.beetle.set_physics_process(true)
		var end: Dictionary = await _follow(func(): return d.done, 150.0)
		_ok(end.ok, "the lampstead is held against %d" % end.seen)
		_room_at_the_end(d)
		if endless:
			await _frames(5)
			_ok(int(pr.deep_record.get("depth", 0)) == n and int(SaveService.load_progress(SAVE).deep_record.depth) == n, "the record says depth %d, and is saved" % n)
			_ok(DeepChart.bottom(pr) == n + DeepChart.AHEAD, "and the chart goes on")
		print("     %d deepglass on the whole map" % d.glass)
		arena._on_portal_used(p)
		await _frames(200)
		_ok(not arena.in_deep() and arena.zone == "camp", "home")
	_done()


## A held lampstead: the beetle can be fed without stepping in the way up, and every chest stands clear.
func _room_at_the_end(d: DeepDungeon) -> void:
	var on: DeepOnward = d.find_children("*", "DeepOnward", true, false)[0]
	var at := Vector3.INF
	for i in 24:
		var q := on.global_position + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 24.0) * 2.0
		if d.open_at(q) and q.distance_to(d.portal.global_position) > 2.4:
			at = q
			break
	_ok(at != Vector3.INF, "there is room to feed the beetle, clear of the way up")
	_stand(at)
	_ok(on.in_range(p), "within its reach")
	for c in d.chests:
		_ok(d.seg.rock.edge_distance(c.position.x, c.position.z) < -0.7, "a chest stands clear of the rock")
	var stead := d.chests.filter(func(c): return c.position.distance_to(d.chest.position) < 6.0)
	_ok(stead.size() == (2 if d.kind in [DeepChart.CACHE, DeepChart.HAZARD, DeepChart.COLOSSUS] else 1), "%d chest(s) at the lampstead (%s)" % [stead.size(), d.kind])


## Wins the cave you are in by script.
func _hold() -> DeepDungeon:
	var d := _deep()
	d.run.start()
	d.seg.beetle.place_at(d.seg.road.get_baked_length())
	d._win()
	await _frames(5)
	return d


func _chart_run() -> void:
	var pr: PlayerProgress = arena.progress
	pr.deep_seed = 402
	arena.enter_deep(p)
	_ok(pr.deep_moss == Tuning.DEEP_MOSS.start, "your first time down comes with a handful of glowmoss")
	await _frames(30)
	arena.menu.close()
	_ok(not arena.travel_deep(11, DeepChart.FIRST), "no going on before the lampstead is held")
	var d: DeepDungeon = await _hold()
	_ok(pr.deep_held == ([DeepChart.FIRST] as Array[int]) and SaveService.load_progress(SAVE).deep_held == pr.deep_held, "the first cave is held, and saved at once")
	_room_at_the_end(d)
	await _frames(3)
	_ok(arena._nearest_interactable(p) is DeepOnward, "the beetle is in reach")
	arena._on_interact(p)
	_ok(arena.menu.is_open() and arena.menu._view is DeepChartView and arena.menu._view.accept_text == "Go on", "it opens the chart")
	var links: Array = DeepChart.of(pr)[DeepChart.FIRST].links
	var es: Array = arena.menu._entries
	_ok(es[0].chart_id in links and not es[0].disabled, "on a cave you can go on to")
	var to: int = es[0].chart_id
	var glass := d.glass
	var cost := DeepChart.cost(pr, to, DeepChart.FIRST)
	es[0].action.call()
	await _frames(20)
	d = _deep()
	_ok(d != null and d.cave == to and d.depth == 2 and not arena.menu.is_open(), "down to depth 2 without going home")
	_ok(pr.deepglass == glass and d.glass == 0 and pr.deep_moss == Tuning.DEEP_MOSS.start - cost, "the glass is banked and the beetle fed")
	_ok(not arena.camp.is_inside_tree() and root.find_children("*", "DeepDungeon", true, false).size() == 1, "one cave at a time, the camp still away")
	_ok(p.global_position.distance_to(d.arrival_point()) < 3.0, "you stand at its shaft")
	d.marrow.interact(p)
	await _frames(2)
	GameMenus._marrow_page(arena.menu, p, arena).filter(func(e): return e.text == "The Deep Chart")[0].action.call()
	_ok(arena.menu._entries.all(func(e): return e.disabled) and arena.menu._view.preview, "Marrow's copy is only to look at")
	arena.menu.close()
	d = await _hold()
	arena._on_portal_used(p)
	await _frames(200)
	_ok(arena.zone == "camp" and to in pr.deep_held, "home, with both held")
	# From the camp's shaft, to a great lamp and past it.
	var lamp: int = DeepChart.of(pr).keys().filter(func(id): return DeepChart.of(pr)[id].kind == DeepChart.LAMP)[0]
	pr.deep_held.assign(DeepChart.of(pr).keys().filter(func(id): return id < 30))
	_stand(arena.camp.shaft.global_position + Vector3(0, 0.1, 2.6))
	await _frames(20)
	_ok(arena._nearest_interactable(p) == arena.camp.shaft, "the camp's shaft is in reach")
	arena._on_interact(p)
	await _frames(2)
	_ok(arena.menu._view is DeepChartView and arena.menu._view.accept_text == "Set off", "it shows the chart")
	pr.deep_moss = 0
	_ok(not arena.travel_deep(lamp) and arena.zone == "camp", "no moss, no trip")
	pr.deep_moss = 12
	_ok(DeepChart.walk(pr, lamp) == 2 and arena.travel_deep(lamp), "and with moss you go")
	await _frames(20)
	_ok(_deep().depth == 3 and _deep().overload == 1 and arena._timer_text().contains("Great lamp") and pr.deep_moss == 12 - 5, "depth 3, a great lamp, five glowmoss")
	var foe: Enemy = _deep().stops[0]._materialize("Gristlehop", 20, 0, _deep().stops[0].global_position)
	_ok(foe.overload == 1, "its enemies are tougher")
	foe.free()
	await _hold()
	var past: int = DeepChart.of(pr)[lamp].links.filter(func(id): return id > 40)[0]
	_ok(DeepChart.walk(pr, past) == 0, "a lit great lamp is a way in")
	arena._on_portal_used(p)
	await _frames(200)
	# Region 1 pays in glowmoss; the Spire's shaft opens the chart once you hold a cave.
	arena.travel_to_region(p, arena.regions()[0].id)
	await _frames(10)
	pr.deep_moss = 0
	arena._drop_moss(p.global_position, 2)
	await _frames(150)
	_ok(pr.deep_moss == 2, "glowmoss lands in the pack")
	arena.dungeon.run.start()
	arena.dungeon.open_portal()
	arena.ask_descend(p)
	_ok(arena.menu.is_open() and arena.menu._view is DeepChartView, "the shaft asks where to")
	_ok(arena.travel_deep(11, 0, arena._leave_spire_downward), "and takes you there")
	await _frames(20)
	_ok(arena.in_deep() and _deep().cave == 11 and pr.deep_moss == 0 and not pr.dungeon_records.get(DrownedSpire.ID, {}).is_empty(), "with the Spire's clear written")
	_done()


## Waits up to `seconds` for `until`, healing you; `each` runs every step.
func _wait(until: Callable, seconds: float, each := Callable()) -> bool:
	for i in int(seconds * 60.0):
		if until.call():
			return true
		_heal()
		if each.is_valid():
			each.call()
		await physics_frame
	return until.call()


# --- The Drowned Gate (step 441) ----------------------------------------------------------------------

## Cells from here to there, never through a wall, a shut door or a cracked seam.
func _path(from: Vector3, to: Vector3) -> Array[Vector3]:
	var d := _deep()
	var goal := d.layout.cell_of(d.to_local(to))
	var start := d.layout.cell_of(d.to_local(from))
	var back := {start: start}
	var ring: Array[Vector2i] = [start]
	while not ring.is_empty() and not back.has(goal):
		var c: Vector2i = ring.pop_front()
		for q: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + q
			if not back.has(n) and d.layout.is_floor(n.x, n.y) and not d.is_blocked(n) and d.layout.at(n.x, n.y) != "c":
				back[n] = c
				ring.append(n)
	var out: Array[Vector3] = [to]
	var c := goal
	while back.has(c) and back[c] != c and back[c] != start:
		c = back[c]
		out.push_front(d.to_global(d.layout.center_v(c)))
	return out


## Goes there on foot, at your own speed, healed and with the way kept clear, lighting every waylamp passed if told to.
## Returns how low the flame got, and how long it took.
func _carry(to: Vector3, lamps: bool) -> Dictionary:
	var d := _deep()
	var least := INF
	var ticks := 0
	for spot in _path(p.global_position, to):
		while Vector2(p.global_position.x - spot.x, p.global_position.z - spot.z).length() > 0.25 and ticks < 60 * 60:
			ticks += 1
			_stand(p.global_position.move_toward(Vector3(spot.x, 0, spot.z), PlayerController.BASE_MOVE_SPEED / 60.0) * Vector3(1, 0, 1))
			await physics_frame
			_heal()
			if d.carrying():
				least = minf(least, d.flame.left)
			else:
				least = 0.0
			if lamps:
				for w in d.seg.waylamps:
					if not w.lit and w.in_range(p):
						w.interact(p)
			for e in get_nodes_in_group("enemies"):
				if e is Enemy and not e.is_dead() and ticks % 20 == 0:
					_fell(e)
	return {"least": least, "took": ticks / 60.0}


func _beside(at: Vector3, from: Vector3) -> Vector3:
	return at + (from - at).normalized() * Vector3(1, 0, 1) * 1.8


func _open_the_gate(d: DeepDungeon) -> void:
	var r: Dictionary = await _follow(func(): return d.seg.beetle.halted_at() == d.gate_stop(), 60.0)
	_ok(r.ok and d.gate.global_position.distance_to(d.seg.beetle.global_position) > 5.0, "the beetle stops short of the doors and waits")
	await _frames(120)
	_ok(d.seg.beetle.halted_at() == d.gate_stop() and d.stops[d.gate_stop()].alive() == 0 and d.panel_text().contains("Gate lamps 0 / 3"), "no fight, only the doors (%s)" % d.panel_text())
	var lit := d.gate_lamps
	_stand(lit[0].global_position + Vector3(0, 0, 1.8))
	await _frames(3)
	arena._on_interact(p)
	_ok(not lit[0].lit and not lit[0].needs_button(), "a dead lamp wants a flame")
	for i in 3:
		_stand(d.seg.beetle.global_position + d.seg.beetle.global_basis.x * 2.2)
		await _frames(3)
		if not d.carrying():
			_ok(arena._nearest_interactable(p) is FlameSource, "the Glimmerwick has a flame to give")
			arena._on_interact(p)
		await _frames(2)
		_ok(d.carrying() and d.flame.left > Tuning.DEEP_GATE.flame - 1.0, "you carry one")
		var way: Dictionary = await _carry(_beside(lit[i].global_position, _path(p.global_position, lit[i].global_position)[-2]), i > 0)
		print("     lamp %d: %.1f s on foot, the flame never under %.1f s" % [i + 1, way.took, way.least])
		_ok(way.least > 1.5 and arena._nearest_interactable(p) == lit[i], "it lasts as far as lamp %d" % (i + 1))
		_ok(i == 0 or not d.triggers[1].is_sealed(), "nothing stirs yet")
		arena._on_interact(p)
		await _frames(90)
		_ok(lit[i].lit and d.gate.lit == i + 1 and d.seg.light.light_at(lit[i].global_position) > 7.0, "it burns, and so does one on the doors")
		if i == 2:
			_ok(not d.gate.is_open and not d.gate.moving, "the doors wait for you to come and see")
			var woke: bool = await _wait(func(): return d.triggers[1].alive() > 0, 6.0)
			_ok(woke, "the last lamp wakes something")
			for k in 1200:
				await physics_frame
				_heal()
				if d.triggers[1].is_cleared():
					break
				for e in get_nodes_in_group("enemies"):
					if e is Enemy and not e.is_dead() and k % 30 == 0:
						_fell(e)
			_ok(d.triggers[1].is_cleared(), "and it can be beaten")
	var home: Dictionary = await _carry(d.seg.beetle.global_position + d.seg.beetle.global_basis.x * 2.4, false)
	print("     back at the doors in %.1f s" % home.took)
	await _frames(30)
	_ok(d.gate.moving, "you are back: the lock turns")
	var open: bool = await _wait(func(): return d.gate.is_open, 10.0)
	_ok(open and not d.carrying() and d.stops[d.gate_stop()].is_cleared() and not d.is_blocked(d.layout.cell_of(d.gate.position)), "the wings lift, and the way is open")
	r = await _follow(func(): return d.seg.beetle.global_position.z < d.gate.global_position.z - 3.0, 20.0)
	_ok(r.ok, "the beetle goes through")


## The dungeon, and then the Lode Warden, met as a trip meets them and played by a script that knows the way.
func _gate_run() -> void:
	var pr: PlayerProgress = arena.progress
	pr.deep_best = 11
	if "hard" in OS.get_cmdline_user_args():
		arena.mode = Enums.Mode.HARD
		_heal()
	_ok(arena.enter_deep(p, DeepChart.GATE), "down to the gate")
	var d := _deep()
	_ok(d.hall != null and d.hall.lit_posts() == 4 and d.hall.asleep, "its hall waits in the dark")
	_ok(d.gate != null and not d.gate.is_open and d.gate_lamps.size() == 3 and d.lamps_lit() == 0 and d.hazards.size() + d.falls.size() == 8, "the doors are shut, three lamps dead, eight hazards on the side roads")
	await _frames(60)
	_stand(d.seg.road.sample_baked(8.0))
	await _frames(10)
	for k in d.stops.size():
		if k == d.gate_stop():
			await _open_the_gate(d)
			continue
		var r: Dictionary = await _follow(func(): return d.stops[k].is_cleared(), 90.0)
		_ok(r.ok and r.rock < -0.6, "stop %d won over %d" % [k + 1, r.seen])
	var got: Dictionary = await _follow(func(): return d.seg.beetle.state == Glimmerwick.State.DONE, 60.0)
	_ok(got.ok and d.hall.asleep, "the beetle comes in through the doorway, and it is still dark")
	await _wait(func(): return d.stead.is_sealed(), 8.0, func(): _stand(d.hall.global_position + Vector3(0, 0, 5)))
	_ok(d.stead.is_sealed() and d.stead.gates_closed(), "you walk in and the bars rise")
	var found := func() -> Array: return get_nodes_in_group("enemies").filter(func(e): return e is LodeWarden)
	await _wait(func(): return not found.call().is_empty(), 10.0)
	_ok(found.call().size() == 1, "it comes up out of the floor")
	var b: LodeWarden = found.call()[0]
	await _frames(100)
	_ok(b.hall == d.hall and not d.hall.asleep and arena.hud.boss == b, "in this hall, its posts lit, its name on the bar")
	_ok(is_equal_approx(arena.rig.frame_distance, 35.0 * Tuning.CAMERA_ROOM_FRAME_LODE), "the camera holds the hall (%.0f m)" % arena.rig.frame_distance)
	print("     Lv %d, %d HP, Overload %d" % [b.level, b.max_hp, b.overload])
	# Lamplight: keep a post between you and it.
	var h := d.hall
	var behind := func() -> void:
		var best := 0
		for i in 4:
			if h.posts[i].state != LodeHall.Post.FELLED and (h.posts[best].state == LodeHall.Post.FELLED or h.post_at(i).distance_to(b.global_position) > h.post_at(best).distance_to(b.global_position)):
				best = i
		var away: Vector3 = h.post_at(best) - b.global_position
		away.y = 0.0
		_stand(h.post_at(best) + away.normalized() * 1.6)
	var ok: bool = await _wait(func(): return b.caught > 0, 40.0, behind)
	_ok(ok and b.is_open() and h.lit_posts() == 3, "a post between you and its rush: stuck fast, and that post is dark")
	_ok(b.bar_state_text().begins_with("STUCK FAST"), "the bar says so (%s)" % b.bar_state_text())
	b.receive({"damage": roundi(b.lamp_hp / Tuning.LW_OPEN_MULT) + 40, "crit": false, "blocked": false}, p)
	await _frames(100)
	_ok(b.lamps == 4 and h.free_lamps.size() == 1 and d.seg.light.light_at(h.free_lamps[0].node.global_position) > 2.0, "a lamp breaks free, rolls out and holds off the dark")
	_ok(d.seg.rock.edge_distance(h.free_lamps[0].node.global_position.x, h.free_lamps[0].node.global_position.z) < -1.0, "clear of the rock")
	var hung := h.posts.find(h.posts.filter(func(q): return q.state == LodeHall.Post.DARK)[0])
	await _wait(func(): return b.stage == LodeWarden.Stage.IDLE, 8.0)
	var gaps: Array = range(4).map(func(i): return snappedf(b.global_position.distance_to(h.post_at(i)), 0.1))
	_ok(gaps[hung] > 6.0 and gaps.min() >= LodeWarden.POST_CLEAR - 0.1, "it tears loose of post %d and backs off, clear of the others (%s m)" % [hung, gaps])
	# In the open lane, standing still: it runs you over and on.
	b.moves.cancel_all()
	b._idle(5.0)
	b.global_position = h.global_position + Vector3(0, 0, -8)
	_stand(h.global_position + Vector3(0, 0, 0.5))
	await _frames(2)
	b.target = p
	b.use("rush")
	ok = await _wait(func(): return not (b._cur is LaneRush), 8.0)
	await _wait(func(): return false, 1.5)
	var moved: float = p.global_position.distance_to(h.global_position + Vector3(0, 0, 0.5))
	_ok(ok and moved < 6.0 and p.global_position.distance_to(b.global_position) > b.body_radius and d.seg.rock.edge_distance(p.global_position.x, p.global_position.z) < -0.5,
		"a rush runs over you, not into the wall with you (you moved %.1f m, it is %.1f m off)" % [moved, p.global_position.distance_to(b.global_position)])
	# The Pull.
	b.hp = b.max_hp * 0.6
	ok = await _wait(func(): return b.phase == 2, 40.0, behind)
	_ok(ok, "at 65% it turns")
	ok = await _wait(func(): return b._cur is LodeMoves.Pull and b._cur.pulling, 30.0)
	_stand(b.global_position + (h.global_position - b.global_position).normalized() * 9.0 + Vector3(0, 0, 0.5))
	var was: float = p.global_position.distance_to(b.global_position)
	await _frames(60)
	var drag: float = was - p.global_position.distance_to(b.global_position)
	_ok(ok and drag > 1.5 and drag < 5.5, "the Pull drags you in, slower than you run (%.1f m in a second)" % drag)
	ok = await _wait(func(): return b.armoured, 8.0)
	_ok(ok and h.irons.all(func(w): return not w.node.visible), "the iron is off the walls and on its back")
	var before := b.hp
	b.receive({"damage": 100, "crit": false, "blocked": false}, p)
	_ok(before - b.hp < 60.0, "and turns blows (%d of 100)" % roundi(before - b.hp))
	ok = await _wait(func(): return not b.armoured and b.is_open(), 30.0)
	_ok(ok and h.iron_home, "it throws the iron off, and is open")
	# Lights Out.
	b.hp = b.max_hp * 0.25
	ok = await _wait(func(): return b.phase == 3, 60.0, behind)
	await _wait(func(): return false, 2.5)
	_ok(ok and h.lit_posts() == 0 and d.seg.beetle.circle.power < 0.01, "at 30% it drinks every lamp")
	_ok(d.seg.light.light_at(h.free_lamps[0].node.global_position) > 2.0 and d.seg.light.light_at(b.global_position) > 2.0, "but not the one you freed, nor its own")
	# What crawls in for the dark carries light (step 667).
	ok = await _wait(func(): return not h.carried.is_empty(), 12.0)
	_ok(ok and b.bearers_alive() <= Tuning.LW_BEARERS_MAX, "things crawl in with lamps on their backs (%d)" % b.bearers_alive())
	if ok:
		var g: Enemy = h.carried[0].who
		var there := g.global_position
		_ok(d.seg.light.light_at(there) > 1.0 and not g.is_queued_for_deletion(), "a small light goes with it")
		g.receive({"damage": g.max_hp * 4.0, "crit": false, "blocked": false}, p)
		await _frames(5)
		_ok(h.drops.size() == 1 and d.seg.light.light_at(h.drops[0].node.global_position) > 3.0 and is_equal_approx(d.hush.strength, 1.0), "killed, it leaves its light, and the Hush is at full strength")
	ok = await _wait(func(): return b.under, 40.0)
	_ok(ok and b.out_of_reach() and not b.is_in_group("enemies") and not d.stead.is_cleared() and d.stead.alive() == 1 + b.bearers_alive(), "it goes under, out of reach, and the fight goes on")
	ok = await _wait(func(): return not b.under, 10.0)
	_ok(ok and b.is_in_group("enemies"), "and comes up again")
	var far := h.global_position + Vector3(13.0, 0, 10.5)
	b.hold = true
	b.moves.cancel_all()
	# None of its bearers about: one that walks up to you brings its light, and the Hush never starts (step 667).
	for adds in b._bearers:
		if is_instance_valid(adds):
			adds.dismiss()
	h.clear_lights()
	_stand(far)
	print("     falls %d, HP %d" % [h.falls.size(), roundi(p.hp)])
	await _wait(func(): return d.hush.count() > 0, 8.0)
	print("     HP %d of %d" % [roundi(p.hp), roundi(p.max_hp)])
	_ok(d.hush.count() > 0, "stand away from every lamp and the Hush builds (%d; light %.1f, it %.1f m off, freed %s)" % [d.hush.count(), d.seg.light.light_at(p.global_position),
		p.global_position.distance_to(b.global_position), h.free_lamps.map(func(f): return snappedf(f.node.global_position.distance_to(p.global_position), 0.1))])
	b.hold = false
	_heal()
	# Won.
	b.hp = 1.0
	var fell := [false]
	b.died.connect(func(_w): fell[0] = true)
	await _wait(func(): return fell[0], 40.0, func():
		if not fell[0] and not b.under:
			b.pressure.clear()
			b.receive({"damage": 50, "crit": false, "blocked": false}, p))
	_ok(fell[0], "it falls")
	ok = await _wait(func(): return d.done, 15.0)
	await _wait(func(): return false, 4.0)
	_ok(ok and d.chest != null and d.portal != null and not d.stead.gates_closed(), "won: a chest, a way up, and the bars are down")
	_ok(h.lit_posts() == h.standing() and h.standing() > 0 and d.seg.light.light_at(far) > 2.0 and d.seg.beetle.circle.power > 0.9, "every lamp is back, to the last corner (%d posts still standing, %.1f in the corner, beetle %.2f)" % [h.lit_posts(), d.seg.light.light_at(far), d.seg.beetle.circle.power])
	_ok(h.free_lamps.size() == 5, "all five great lamps lie in the hall")
	_ok(int(pr.kills.get(&"lode_warden", 0)) == 1, "it counts as beaten")
	_ok(d.seg.rock.edge_distance(d.chest.position.x, d.chest.position.z) < -0.7, "the chest stands clear of the rock")
	# And on, below any map (step 446).
	_ok(DeepChart.GATE in pr.deep_held and pr.deep_record.is_empty(), "the Gate is held; it is not ranked")
	_room_at_the_end(d)
	await _frames(3)
	_ok(arena._nearest_interactable(p) is DeepOnward, "the beetle can be fed in the hall")
	pr.deep_moss = 12
	arena._on_interact(p)
	await _frames(2)
	var under: Array = arena.menu._entries.filter(func(e: Dictionary) -> bool: return not e.disabled and e.chart_id > DeepChart.GATE)
	@warning_ignore("integer_division")
	_ok(under.size() >= 3 and under.all(func(e: Dictionary) -> bool: return e.chart_id / 10 == 13), "%d roads lead on" % under.size())
	if not under.is_empty():
		under[0].action.call()
		await _frames(30)
		_ok(_deep() != null and _deep().depth == 13 and _deep().seg.biome == DeepBiome.BASALT and arena._deep_look == DeepBiome.BASALT, "down into the Basalt Organ")
		await _hold()
		_ok(int(pr.deep_record.get("depth", 0)) == 13, "its lampstead is the first on the board")
	arena._on_portal_used(p)
	await _frames(200)
	_ok(not arena.in_deep() and arena.zone == "camp" and get_nodes_in_group("lode_hall").is_empty(), "home, and the hall is gone")
	_done()


## A colossus's cave, from the shaft: its stops, then the Wickgulper, met as a trip meets it and played by a script that knows the way.
func _colossus_run() -> void:
	var args := OS.get_cmdline_user_args()
	var pr: PlayerProgress = arena.progress
	var depth := 20
	for a in args:
		if a.is_valid_int():
			depth = int(a)
	var hard := "nightmare" in args
	if hard:
		arena.mode = Enums.Mode.NIGHTMARE
		pr.overload_open = true
	var key_before := pr.fault_key
	pr.deep_best = depth - 1
	pr.deep_held.assign([DeepChart.FIRST, DeepChart.GATE])
	var id: int = DeepChart.of(pr).values().filter(func(c): return c.depth == depth and c.kind == DeepChart.COLOSSUS)[0].id
	_ok(arena.enter_deep(p, id), "down to cave %d" % id)
	var d := _deep()
	_ok(d.lair != null and d.lair.asleep and d.lair.lit() == 0 and d.hall == null, "its lair waits in the dark")
	await _frames(60)
	_heal()
	_stand(d.seg.road.sample_baked(8.0))
	await _frames(10)
	if hard:      # the way there is the same in every mode: straight to the lair
		for s in d.stops:
			s.logic.state = AmbushRoomState.State.CLEARED
			s.set_physics_process(false)
		d.seg.beetle._halt = d.stops.size()
		d.seg.beetle.state = Glimmerwick.State.CRAWL
		d.seg.beetle.place_at(d.seg.road.get_baked_length() - 14.0)
	for k in 0 if hard else d.stops.size():
		var r: Dictionary = await _follow(func(): return d.stops[k].is_cleared(), 90.0)
		_ok(r.ok and r.rock < -0.6, "stop %d won over %d" % [k + 1, r.seen])
	var got: Dictionary = await _follow(func(): return d.seg.beetle.state == Glimmerwick.State.DONE, 60.0)
	_ok(got.ok and d.lair.asleep and d.seg.stead_circle.power < 0.01, "the beetle comes in through the doorway; the lampstead stays dark")
	var l := d.lair
	await _wait(func(): return d.stead.is_sealed(), 8.0, func(): _stand(l.global_position + Vector3(0, 0, 6)))
	_ok(d.stead.is_sealed() and d.stead.gates_closed(), "you walk in and the bars rise")
	var found := func() -> Array: return get_nodes_in_group("enemies").filter(func(e): return e is Wickgulper)
	await _wait(func(): return not found.call().is_empty(), 10.0)
	_ok(found.call().size() == 1, "it comes up out of the dark")
	var b: Wickgulper = found.call()[0]
	await _frames(100)
	_ok(b.lair == l and l.lit() == 4 and arena.hud.boss == b, "in this lair, its caps open, its name on the bar")
	_ok(is_equal_approx(arena.rig.frame_distance, 35.0 * Tuning.CAMERA_ROOM_FRAME_LODE), "the camera holds the lair (%.0f m)" % arena.rig.frame_distance)
	print("     Lv %d, %d HP, Overload %d" % [b.level, b.max_hp, b.overload])
	# Hungry: it goes for the cap you stand by; you step out of the lane.
	var dodge := func() -> void:
		if b._cur is LaneRush and b._cur.is_running():
			var run := b._cur as LaneRush
			var side := run.dir.cross(Vector3.UP)
			var at := run.from + run.dir * 4.0 + side * 6.0
			_stand(b.move_clamp(at if at.distance_to(l.global_position) < (at - side * 12.0).distance_to(l.global_position) else at - side * 12.0))
	var ok: bool = await _wait(func(): return b.fed > 0, 40.0, dodge)
	await _frames(20)
	_ok(ok and b.is_open() and l.lit() == 3, "it eats a cap, and chokes")
	_ok(b.bar_state_text().begins_with("CHOKING"), "the bar says so (%s)" % b.bar_state_text())
	_ok(d.seg.light.light_at(b.global_position + Vector3(2.5, 0, 0)) > 1.0, "what it ate shines through: you are safe beside it")
	b.receive({"damage": roundi(b.lure_max / Tuning.WG_OPEN_MULT) + 40, "crit": false, "blocked": false}, p)
	_ok(b.lure_broken, "its lure breaks")
	# A glowseed of yours, thrown as the game throws it.
	await _wait(func(): return b.stage == Wickgulper.Stage.IDLE, 8.0)
	b._attack_timer = 99.0
	_stand(l.global_position + Vector3(0, 0, 7))
	b.global_position = l.global_position + Vector3(0, 0, -8)
	var t := d.throw(p, DeepShop.SEED)
	ok = await _wait(func(): return is_instance_valid(t) and t.landed, 3.0)
	b.target = p
	b.use("gulp")
	_ok(ok and b._cur is WickMoves.Gulp and (b._cur as WickMoves.Gulp).meal.seed == t, "a glowseed on the floor is what it wants")
	var was := b.fed
	ok = await _wait(func(): return b.fed > was, 6.0, dodge)
	await _frames(3)
	_ok(ok and not is_instance_valid(t) and b.is_open(), "it is gone, and it chokes on that")
	# Standing still in a lunge: it runs you over and on.
	b.moves.cancel_all()
	b._idle(5.0)
	b.global_position = l.global_position + Vector3(0, 0, -8)
	_heal()
	_stand(l.global_position + Vector3(0, 0, 0.5))
	await _frames(2)
	b.target = p
	b.use("lunge")
	ok = await _wait(func(): return not (b._cur is LaneRush), 9.0)
	await _wait(func(): return false, 1.5)
	var moved: float = p.global_position.distance_to(l.global_position + Vector3(0, 0, 0.5))
	_ok(ok and moved < 6.0 and p.global_position.distance_to(b.global_position) > b.body_radius and d.seg.rock.edge_distance(p.global_position.x, p.global_position.z) < -0.5,
		"a lunge runs over you, not into the wall with you (you moved %.1f m, it is %.1f m off)" % [moved, p.global_position.distance_to(b.global_position)])
	# Dark Water.
	b.hp = b.max_hp * 0.45
	ok = await _wait(func(): return b.phase == 2, 40.0, dodge)
	await _wait(func(): return false, 2.0)
	_ok(ok and d.seg.beetle.circle.power < 0.01 and l.hazards.size() >= 4, "at half it drinks the beetle's lamp, and %d hazards wake" % l.hazards.size())
	_ok(l.hazards.all(func(h): return d.seg.rock.edge_distance(h.global_position.x, h.global_position.z) < -0.5), "all on open floor")
	b.pressure.since_topple = 99
	b.break_gauge = b.break_max
	ok = await _wait(func(): return b.stage == Wickgulper.Stage.TOPPLED, 20.0, dodge)
	await _wait(func(): return false, 1.5)
	_ok(ok and d.seg.beetle.circle.power > 0.9, "toppled, it coughs the lamp up")
	# Won.
	b.hp = 1.0
	var fell := [false]
	b.died.connect(func(_w): fell[0] = true)
	await _wait(func(): return fell[0], 40.0, func():
		if not fell[0]:
			b.pressure.clear()
			b.receive({"damage": 50, "crit": false, "blocked": false}, p))
	_ok(fell[0], "it falls")
	ok = await _wait(func(): return d.done, 15.0)
	await _wait(func(): return false, 4.0)
	_ok(ok and d.chest != null and d.portal != null and not d.stead.gates_closed(), "won: a chest, a way up, and the bars are down")
	_ok(l.hazards.is_empty() and l.lit() == 4 and d.seg.stead_circle.power > 0.9 and d.seg.light.light_at(l.global_position + Vector3(13, 0, 11)) > 2.0, "the lampstead burns, and all of it is lit")
	_ok(int(pr.kills.get(&"wickgulper", 0)) == 1 and id in pr.deep_held and int(pr.deep_record.get("depth", 0)) == depth, "it counts, the cave is held and ranked")
	_ok(pr.fault_key == (FaultRun.colossus_key(depth, Enums.Mode.NIGHTMARE) if hard else key_before), "Fault Key tier %d (it was %d)" % [pr.fault_key, key_before])
	var disk := SaveService.load_progress(SAVE)
	_ok(disk != null and disk.fault_key == pr.fault_key and id in disk.deep_held, "and it is saved")
	_room_at_the_end(d)
	arena._on_portal_used(p)
	await _frames(200)
	_ok(not arena.in_deep() and arena.zone == "camp" and get_nodes_in_group("gulper_lair").is_empty(), "home, and the lair is gone")
	_done()


func _fall_run() -> void:
	var pr: PlayerProgress = arena.progress
	_ok(not arena.camp.shaft.is_open() and not arena.camp.shaft.needs_button(), "the camp's shaft is boarded up")
	arena.travel_to_region(p, arena.regions()[0].id)
	await _frames(10)
	arena.ask_descend(p)
	_ok(not arena.menu.is_open(), "no shaft before the Leviathan falls")
	arena.dungeon.run.start()
	arena.dungeon.open_portal()
	var shaft: DeepShaft = (arena.dungeon as DrownedSpire).shaft
	_stand(shaft.global_position + Vector3(0, 0, 2.6))
	await _frames(20)
	_ok(arena._nearest_interactable(p) == shaft, "the shaft opens with the portal, in reach")
	arena._on_interact(p)
	await _frames(2)
	_ok(arena.menu.is_open(), "it asks first")
	arena.menu.close()
	arena._finish_dungeon()
	arena.go_to_hub(p)
	_ok(arena.enter_deep(p), "down from the Spire")
	_ok(not pr.dungeon_records.get(DrownedSpire.ID, {}).is_empty(), "the Spire's clear is written")
	await _frames(10)
	var d := _deep()
	arena._on_gate_requested(p)
	_ok(arena.in_deep() and pr.gate_return.is_empty(), "the Gate Disk refuses")
	d._gain(9)
	p.hp = 0.0
	p.died.emit(p)
	await _frames(400)
	_ok(not arena.in_deep() and not p.is_dead() and arena.zone == "camp", "a fall ends the trip in camp")
	_ok(pr.deepglass == 4, "with half the deepglass (%d of 9)" % pr.deepglass)
	_ok(arena.camp.shaft.is_open() and arena.camp.shaft.needs_button(), "now the camp's shaft is open")
	_ok(GameMenus._realm_page(arena.menu, p, arena).all(func(x): return x.text != DeepDungeon.NAME), "and the Realm Portal only lists regions")
	arena.enter_deep(p)
	d = _deep()
	d._gain(10)
	await _frames(5)
	arena.ask_leave_deep(p)
	_ok(arena.menu.is_open(), "the way out asks")
	arena.menu.close()
	arena._leave_place(arena._bank_deep(arena._deep_share()))
	await _frames(100)
	_ok(pr.deepglass == 9 and arena.zone == "camp", "leaving early keeps half")
	_done()


func _done() -> void:
	print("deep_check %s: %d failure(s)" % [part, fails])
	SaveService.erase(SAVE)
	quit(1 if fails > 0 else 0)
