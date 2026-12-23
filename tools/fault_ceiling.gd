extends SceneTree
## Step 407 (PLAN-top-tier row T8): plays one whole Aether Fault in the real scene with a finished build, against the real
## clock: rooms, hazards, falls and the Warden, exactly as the game runs them. `tools/fault_ceiling.py` runs many of
## these side by side and works out the highest tier each build closes in time.
##
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/fault_ceiling.gd -- kit=omega tier=20 seed=1
##       [form=pyrefang|magmaul] [build=crit|burn|tank] [up=0.6] [care=clean|person|model] [warden=<FaultWardens row>] [only=warden: its fight alone] [secs=660: play on past the clock, for the driver]
##   $GODOT --headless --path . --script res://tools/fault_ceiling.gd -- tech        (the tech road on Nightmare, no fight)
##
## The player is a person, not the smoke bot: real HP, walks at the form's own speed, swings `up` of the time, uses HP
## disks, and each blow is avoided, guarded or eaten by the odds of balance_run.gd's skilled player (rolled per blow, so
## one blow over your max HP fells you). Prints one `FAULT {json}` line.
## `care`: `model` = those odds as they are; `person` = the same in rooms, BOSS_CARE of them against the Warden (the model says
## the Normal Leviathan costs 630% of max HP; the owner cleared it on 0-2 disks); `clean` = never felled, so only the
## clock can stop the build: the upper limit.
## Not played: spells, parry and guard triggers, dodging that costs swings beyond `up`.

## The finished builds, weakest first. Extends BuildStages' kits: `asc_on` = ascended (GDD 11), `perfect` = every roll at its
## top (Pure-cut), `aether` = Aetherforged's +25%, `delta` / `plus5` = Delta chips in every slot, at level 0 / 5 (step 436). Tech is the grade's requirement where nobody has measured it.
const KITS := {
	"expected": {"stage": &"expected"},
	"strong": {"stage": &"strong"},
	"zeta": {"grade": 5, "rarity": 4, "tech": 1900},
	"omega": {"grade": 6, "rarity": 4, "tech": 2600},
	"ascended": {"grade": 6, "rarity": 4, "tech": 2600, "asc_on": true},
	"perfect": {"grade": 6, "rarity": 4, "tech": 3000, "asc_on": true, "perfect": true},
	"aether": {"grade": 6, "rarity": 4, "tech": 3000, "asc_on": true, "perfect": true, "aether": true},
	"delta": {"grade": 6, "rarity": 4, "tech": 3000, "asc_on": true, "perfect": true, "aether": true, "chip": 3},
	"plus5": {"grade": 6, "rarity": 4, "tech": 3000, "asc_on": true, "perfect": true, "aether": true, "chip": 3, "chip_level": 5},
}
const FULL := {"chips": 2, "shards": 400000, "etree": 8, "asc": 3, "mw": 10, "prime": 10, "perk": true}
const FILL := {&"weapon": [&"power", &"keen", &"haste"], &"core": [&"ward", &"ward", &"ward"], &"board": [&"ward", &"ward", &"ward"]}
const DODGE_TAKEN := 0.25   # as balance_run.gd
const PARRIED := 0.25
const GUARDED := 0.5
const TRAP_TAKEN := 0.15
const BEAT := 2.5           # seconds of one attack-then-back-off beat
const BOSS_CARE := 0.3
const DISKS := 10
const DISK_AT := 0.5

var opt := {"kit": "omega", "tier": "20", "seed": "1", "form": "pyrefang", "build": "crit", "up": "0.6", "care": "clean", "warden": "drowned_spire", "only": "", "secs": str(Tuning.FAULT_TIME)}
var arena
var p: PlayerController
var f: FaultDungeon
var dice := RandomNumberGenerator.new()
var save := ""
var _hp := 0.0
var _ward := 0.0
var _clock := 0.0
var _swings := 0
var _nav: Array = []
var _nav_t := 0.0
var _hurt := {}
var _boss_from := -1.0
var _boss_hp := 1.0
var _room_falls := []
var _t := {"hit": 0.0, "walk": 0.0, "wait": 0.0, "dead": 0.0, "boss_hit": 0.0, "boss_walk": 0.0, "boss_wait": 0.0}
var _dealt := 0.0
var _tech0 := 0.0
var _pool := 0.0        # HP of everything met, by the time it fell


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "tech" in args:
		_tech()
		quit(0)
		return
	for a in args:
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	if not KITS.has(opt.kit):
		print("FAIL no kit '%s' (known: %s)" % [opt.kit, KITS.keys()])
		quit(1)
		return
	dice.seed = hash("%s%s%s" % [opt.kit, opt.tier, opt.seed])
	seed(dice.seed)
	save = "user://fault_ceiling_%d.json" % OS.get_process_id()
	SaveService.save(_build(), save)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = save
	root.add_child(arena)
	_run.call_deferred()


func _build() -> PlayerProgress:
	var kit: Dictionary = KITS[opt.kit]
	var line := StringName(opt.form)
	var pr := PlayerProgress.new()
	pr.level = Tuning.LEVEL_CAP
	pr.mode = Enums.Mode.NIGHTMARE
	pr.modes_unlocked = [1, 2, 3]
	var k: Dictionary = BuildStages.KITS[&"nightmare"][kit.stage] if kit.has("stage") else FULL.merged(kit)
	BuildStages.equip_kit(pr, k, line, StringName(opt.build), true)
	if not kit.has("stage"):
		for slot in [[&"weapon", pr.equipment.weapon], [&"core", pr.equipment.core], [&"board", pr.equipment.board]]:
			_finish(slot[1], slot[0], kit)
	pr.inventory.add_disk(SliceContent.disk(&"hp_disk_a"), DISKS)
	return pr


func _finish(g: GearItem, slot: StringName, kit: Dictionary) -> void:
	var want: Array = FILL[slot].duplicate()
	for i in g.chip_slots:   # the preset's kit leaves a Mythic's last slots empty
		while g.chips[i] == null and not want.is_empty():
			var chip := BuildPresets._chip([want.pop_front(), 2])
			if g.can_socket(chip, i):
				g.socket(chip, i)
	if kit.has("chip"):   # step 436: every chip a Delta, and at its level
		for i in g.chips.size():
			if g.chips[i] != null:
				g.chips[i] = g.chips[i].at_grade(kit.chip)
				g.chips[i].level = kit.get("chip_level", 0)
	g.unique = _implicit(slot, 1)
	if kit.get("asc_on", false):
		g.implicit = _implicit(slot, 0)
	if kit.get("perfect", false):
		g.stat_roll = Tuning.STAT_ROLL[g.rarity][1]
		for a in g.affixes:
			a.value = float(a.value) * Tuning.AFFIX_ROLL[1]
	if kit.get("aether", false):
		g.stat_roll *= 1.25


static func _implicit(slot: StringName, n: int) -> StringName:
	return ([&"stormcaller", &"bloodletter"] if slot == &"weapon" else [&"sheltered", &"thorned"])[n]


func _run() -> void:
	for i in 5:
		await physics_frame
	p = arena.player
	p.recompute_stats(true)
	var pr: PlayerProgress = arena.progress
	var tier := int(opt.tier)
	for id in FaultRooms.DATA:
		pr.record_clear(id, 600.0, Enums.Mode.NIGHTMARE)
	pr.overload_open = true
	pr.fault_key = tier
	arena.forced_fault_seed = 4070 + int(opt.seed)
	arena.forced_warden = StringName(opt.warden)
	if not p.weapon_item or p.weapon_item != pr.equipment.weapon or not arena.enter_fault(p, tier):
		print("FAIL the build or the Fault did not start (weapon %s)" % p.weapon_item)
		_quit(1)
		return
	f = arena.dungeon
	for r in f.rooms:
		r.enemy_spawned.connect(func(e):
			e.damaged.connect(func(_w, hit): _dealt += float(hit.get("damage", 0)) if not hit.get("heal", false) else 0.0)
			e.died.connect(func(w): _pool += w.max_hp)
			if e.has_signal(&"aimed_miss"):
				e.aimed_miss.connect(func(who, hit): if who == p: _missed(hit)))
	p.damaged.connect(_blow)
	arena.hud.process_mode = Node.PROCESS_MODE_DISABLED   # nobody is watching: a third of the run's time
	arena.hud.hide()
	if opt.only == "warden":
		f.fault.start()
		f.fault.state = FaultRun.State.WARDEN
		f.gate.open()
		p.global_position = f.warden_room.global_position + Vector3(0, 0.1, f.warden_room.size.y * 0.5 - 3.0)
		p.snap_visual()
	_tech0 = pr.tech.get_tech(p.weapon.type)
	_hp = p.hp
	var dt := 1.0 / Engine.physics_ticks_per_second
	var idle := 0.0
	while f.fault.state != FaultRun.State.DONE and f.fault.used() < float(opt.secs) and idle < 1500.0:
		await physics_frame
		idle += dt
		if p.is_dead():
			_t.dead += dt
			continue
		_step(dt)
		_hp = p.hp
		_ward = p.barrier
	var won := f.fault.state == FaultRun.State.DONE and f.fault.used() < Tuning.FAULT_TIME
	print("FAULT " + JSON.stringify({"kit": opt.kit, "form": opt.form, "build": opt.build, "up": float(opt.up), "care": opt.care, "warden": opt.warden, "only": opt.only, "twist": f.plan.twist, "tier": tier, "seed": int(opt.seed),
		"won": won, "done": f.fault.state == FaultRun.State.DONE, "used": snappedf(f.fault.used(), 0.1), "meter": snappedf(f.fault.meter(), 0.01), "falls": f.fault.falls,
		"boss_from": snappedf(_boss_from, 0.1), "boss_hp": 0.0 if f.fault.state == FaultRun.State.DONE else snappedf(_boss_hp, 0.01), "fell_in": _room_falls,
		"hp": roundi(p.stats.hp), "atk": roundi(p.weapon_item.shown_atk()), "time": _t, "tech": roundi(_tech0), "tech_up": snappedf(pr.tech.get_tech(p.weapon.type) - _tech0, 0.1), "dealt": roundi(_dealt), "pool": roundi(_pool),
		"stalled": idle >= 1500.0, "hurt": _top(_hurt)}))
	_quit(0)


func _quit(code: int) -> void:
	SaveService.erase(save)
	quit(code)


func _step(dt: float) -> void:
	_clock += dt
	if p.hp < p.max_hp * DISK_AT and p._disk_cd <= 0.0:
		p.use_disk_id(&"hp_disk_a")
	var boss_time := f.fault.state == FaultRun.State.WARDEN
	var room: AmbushRoom = f.warden_room
	if not boss_time:
		for r in f.rooms:
			if r != f.warden_room and not r.is_cleared():
				room = r
				break
	elif _boss_from < 0.0:
		_boss_from = f.fault.used()
	var foe := _target(room)
	var part := "boss_" if boss_time else ""
	if foe == null:
		_t[part + "wait"] += dt
		_walk(room.global_position, dt, 1.0)
		return
	if foe.boss_rank == "boss":
		_boss_hp = foe.hp / foe.max_hp
	var to := foe.global_position - p.global_position
	to.y = 0.0
	if to.length() > 0.05:
		p.rotation.y = atan2(-to.x, -to.z)
	var want := foe.hit_radius() + p.weapon.reach * 0.6
	_t[part + ("walk" if to.length() > want else "hit")] += dt
	if to.length() > want:
		_walk(foe.global_position, dt, want * 0.9)
	elif fmod(_clock, BEAT) < BEAT * float(opt.up) and p._swing_cd <= 0.0:
		_swings += 1
		if p.weapon.family == "Double-Head Axe" and _swings % 2 == 0:
			p.charge_attack()
		else:
			p.attack_once()


## The nearest enemy that can be hit; healers and warders first when they are close behind.
func _target(room: AmbushRoom) -> Enemy:
	var best: Enemy = null
	var least := INF
	for e in get_nodes_in_group(room.group_name()):
		if not e is Enemy or e.is_dead() or (e.collision_layer == 0 and e._latch_host == null):
			continue
		var d: float = p.global_position.distance_to(e.global_position) + (30.0 if e.shielded() else 0.0) \
			- (4.0 if Encounter.role(e.kind) == "support" else 0.0)
		if d < least:
			least = d
			best = e
	return best


func _walk(to: Vector3, dt: float, stop: float) -> void:
	_nav_t -= dt
	var me := p.global_position
	if _nav_t <= 0.0:
		_nav_t = 0.4
		_nav = f.nav_path(me, to)
	while _nav.size() > 1 and Vector2(me.x - _nav[0].x, me.z - _nav[0].z).length() < 0.6:
		_nav.pop_front()
	var gap: Vector3 = to - me
	gap.y = 0.0
	if gap.length() <= stop or p.statuses.has(Enums.Status.BIND) or p.is_jolted():
		return
	var at: Vector3 = (to if _nav.is_empty() or gap.length() < 3.0 else _nav[0]) - me
	at.y = 0.0
	var step := at.normalized() * minf(p.move_speed() * dt, at.length())
	p.global_position += step
	p.velocity = Vector3(step.x, p.velocity.y, step.z) / Vector3(dt, 1.0, dt)


# --- What a person takes ----------------------------------------------------------------------------

## The share of this blow the skilled player takes, rolled.
func _share(r: Dictionary) -> float:
	if r.get("dot", false):
		return DODGE_TAKEN   # the statuses telegraphed blows leave: a quarter of them would have landed
	if r.get("hazard", false):
		return 1.0 if dice.randf() < TRAP_TAKEN else 0.0
	if r.get("telegraphed", false):
		return 1.0 if dice.randf() < DODGE_TAKEN else 0.0
	if not r.get("guardable", false):
		return 1.0
	var x := dice.randf()
	if x < PARRIED:
		return 0.0
	return (1.0 if r.get("blocked", false) else Tuning.GUARD_DAMAGE_MULT) if x < PARRIED + GUARDED else 1.0


func _taken(r: Dictionary) -> float:
	if opt.care == "clean":
		return 0.0
	var share := _share(r)
	if opt.care == "person" and f.fault.state == FaultRun.State.WARDEN:
		if r.get("dot", false):
			return share * BOSS_CARE
		return share if dice.randf() < BOSS_CARE else 0.0
	return share


## `damaged` fires after the HP is off and before the death check, so what a person would have avoided goes back here.
func _blow(_who, r: Dictionary) -> void:
	if r.get("heal", false):
		return
	var dmg := float(r.get("damage", 0))
	var share := _taken(r)
	if share <= 0.0 and p.barrier < _ward:
		p.barrier = _ward
	var full := p.hp + dmg if p.hp > 0.0 else _hp
	p.hp = maxf(0.0, minf(full, p.max_hp) - dmg * share)
	_hp = p.hp
	_ward = p.barrier
	_note(r, dmg * share)


## A Warden's blow aimed at where the bot happened to walk out of: a person stood in a quarter of them.
func _missed(hit: Dictionary) -> void:
	if p.is_dead() or _taken(hit) <= 0.0:
		return
	var r := hit.duplicate()
	r["by"] = f.warden().kind
	p.damaged.disconnect(_blow)
	p.damaged.connect(_note_landed)
	p.receive(r)
	p.damaged.disconnect(_note_landed)
	p.damaged.connect(_blow)
	_hp = p.hp


func _note_landed(_who, r: Dictionary) -> void:
	_note(r, float(r.get("damage", 0)))


func _note(r: Dictionary, took: float) -> void:
	var by: String = r.get("by", "trap" if r.get("hazard", false) else ("status" if r.get("dot", false) else "other"))
	_hurt[by] = _hurt.get(by, 0.0) + took / p.max_hp
	if p.hp <= 0.0:
		_room_falls.append("%s @%d" % [by, roundi(f.fault.meter() * 100.0)])


static func _top(d: Dictionary) -> Dictionary:
	var keys := d.keys()
	keys.sort_custom(func(a, b): return d[a] > d[b])
	var out := {}
	for k in keys.slice(0, 4):
		out[k] = snappedf(d[k], 0.01)
	return out


# --- Tech -------------------------------------------------------------------------------------------

## Hits with a specialty weapon on Nightmare from the measured start to each grade, at the level cap.
func _tech() -> void:
	var lv := Tuning.LEVEL_CAP
	var foe: int = lv + Tuning.MODE_LEVEL_LEAD[Enums.Mode.NIGHTMARE]
	print("TECH  hits on Lv %d enemies, Nightmare, specialty weapon, player Lv %d" % [foe, lv])
	for from in [1100.0, 1370.0, 1580.0]:
		var out := []
		for to in [1900.0, 2600.0, 3000.0]:
			var pr := TechProgress.new()
			pr.values[Enums.WeaponType.SLASH] = from
			var n := 0
			while pr.values[Enums.WeaponType.SLASH] < to and n < 5000000:
				pr.add_hit(Enums.WeaponType.SLASH, true, lv, foe, false, Enums.Mode.NIGHTMARE)
				n += 1
			out.append("%d: %d" % [to, n])
		print("from %d  ->  %s" % [from, "   ".join(out)])
