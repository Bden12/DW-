extends SceneTree
## Step 369 (GDD 22 "Build progression"): how strong a player is as they enter each stage, for three tiers of build
## (BuildStages), against that stage's enemies. Every cell is a real fight: a PlayerController with the build's gear,
## trees, chips, perks and relics swings its weapon at a training enemy for SECS game seconds, so combos, crits, triggers,
## statuses, echoes and Prime waves all count. All cells fight at once; about half a minute.
##
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/power_table.gd [-- form=magmaul kind=crit play=charge
##       save=<path to a save> at=skyreach   (adds that save as a row at that stage, tier "save")
##       (always ends with BOSSES: nonstop seconds to kill every boss on every mode, thin / expected / strong)
##       csv=<out.csv>   write=fixtures     (writes tests/fixtures/<region>_entry.json from the expected tier)]
##       neutral       (enemies without resistances: compare kinds with this on, each carries its own element chip)
##       stage=<key>   (that stage alone, a few seconds; no BOSSES page)   weapon=<family>  (every kit holds this one, e.g. Staff; spaces as _)   tap=1  (its spells tapped, not held into charged ones)
##       relic=<id>|none   (every kit wears this slot-1 relic; else the first starter that fits)   pick=1  (a Prime's second options)   (step 536)
##       without=tree,asc,pillar   (the kit leaves out the form's own tree, its ascendancy, Inferno Pillar; step 539)
##       slots=a,b     (SPELLS: these two spells in the slots, e.g. ember_bolt,falling_star; a support spell is cast whenever it is ready; step 548)
##   ... -- spells [form=pyrefang tier=expected casttech=1.0]   the SPELLS page instead: weapon against spells, stage by stage (see _spells)
##
##   ... -- armor [stage=hard tier=expected form=pyrefang kind=crit play=swing|charge|mix hp=0.35 boss weapon=Rifle only=Siege,Bloodrust]   the ARMOR page (step 519): one kit, with
##       each armor perk in turn (and the stacks in STACKS), against the same enemy. hp= holds the player at that share of HP (Red Line);
##       chips=power (or keen, haste, focus) fills every core and board socket with Beta ones (step 723); `boss` gives the training enemy a boss's rank (Breaker, Overheat). play=mix: every fourth blow is a charged one (mix=10: every tenth).
##       pairs (step 724): the four AL3 pairs bare, and each with one key-stat affix on its core, its board, both, and as many as it takes, instead of the perk rows. pairs=bare: no affixes at all. pairs=all: all 36 pairs, no perks.
##       foe=guard|parry (step 724): every FOE_EVERY s the stage's middle regular lands a plain blow that you guard or parry, for GUARD_SECS of not hitting (every third is twice as hard and hits you);
##       `lost` is then the share of your HP those blows and your own prices took in a minute. Pair it with `boss`: a parried regular is stunned for good here.
##       rolls=2 | rolls=1:0 (step 732): that many average key-stat affixes, and no others, on every core and board (or core:board), with pairs=all. foes=5: a pack of five in front of
##       you, their damage added up. play=cast: spells whenever one is ready, blows between (use form=ashveil kind=caster, and secs=90: in 30 s one cast more or less is 10%). `parry` alone is foe=parry.
##       A hit looks at every enemy, so many fights in one world are slow: run it as `part=1/3` ... `part=3/3` side by side (about 80 s).
##
## Columns: dps = damage a second after the enemy's defence; regular / elite / boss = seconds to kill the stage's middle
## regular, an Elite of it, and the region's boss (nonstop hitting: a person takes longer); blows = plain blows of the
## middle regular you survive (no block, guard or heal). x thin = dps against the thin tier. `!` = outside
## BuildStages.TARGETS.
## play=charge: every swing is held into a fully charged blow (press, hold, release), what Magmaul's tree is
## built for (its default; the others default to play=swing).
## Seconds are GAME seconds (step 509). A hit freezes the whole game for a moment (hitstop: Engine.time_scale), so fights side by side used to
## slow each other and everything read 1.5 to 1.9 times too weak. The freeze is now undone before it reaches a tick (_thaw),
## so a fight reads the same alone or beside twenty others. On the clock a real fight lasts about a tenth longer: its own freezes.
## Not counted here: spells (their own page), parries, kill triggers (the enemy never dies), and movement.

var SECS := 30.0   # secs=N: a longer fight, for casters (in 30 s one cast more or less is 10%)
const KINDS := {
	"saltmere": ["Gullrake", "Gristlehop", "Siltmaw", "Stormwing", "Reedlash", "Mirebulb", "Hexlantern", "Tidepot", "Rustcarapace"],
	"gloamfen": Encounter.REGION2_KINDS, "aetherworks": Encounter.REGION3_KINDS, "skyreach": Encounter.REGION4_KINDS}
const BOSS := {"saltmere": "Spire Leviathan", "gloamfen": "Gloam Matriarch", "aetherworks": "Specimen Zero", "skyreach": "Solarch"}
const BOSS_LEAD := 3   # a region's boss stands this far over its floor
const POOL := 1.0e7    # the training enemy's HP: it never dies

var line := &"pyrefang"
var kind := &"crit"
var play := "swing"
var mix := 4             # play=mix: every so manieth blow is the charged one (mix=10: room for whole combos and their finishers, step 742)
var slots: PackedStringArray = []
var tap := false   # SPELLS with a staff: tap=1 taps its spells instead of holding for charged ones
var cells: Array = []
var armor := false      # the ARMOR page
var hp_at := 1.0
var neutral := false
var as_boss := false
var foe := ""           # ARMOR: "guard" or "parry" (step 724)
var pairs := false
var bare := false
var every := false
const FOE_EVERY := 3.0
const GUARD_SECS := 0.35
var rolls: Array = []   # ARMOR: key-stat affixes on [core, board] (step 732)
var foes := 1           # ARMOR: enemies in front of each player (step 732)
var fill := ""          # ARMOR: the chip family in every core and board socket
var spells := false     # the SPELLS page
var cast_tech := 1.0    # SPELLS: Cast tech as a share of the kit's weapon tech (a guess until row F0 measures a real caster)


func _initialize() -> void:
	_go.call_deferred()


func _process(_delta: float) -> bool:
	_thaw()
	return false


func _thaw(_v: float = 0.0) -> void:
	Engine.time_scale = 1.0


func _go() -> void:
	var opt := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else ""
	line = StringName(opt.get("form", "pyrefang"))
	kind = StringName(opt.get("kind", "crit"))
	BuildStages.weapon_instead = String(opt.get("weapon", "")).replace("_", " ")
	BuildStages.relic_instead = StringName(opt.get("relic", ""))
	BuildStages.without = String(opt.get("without", "")).split(",", false)
	BuildStages.prime_pick = int(opt.get("pick", "-1"))
	play = opt.get("play", "charge" if line == &"magmaul" else "swing")
	mix = int(opt.get("mix", "4"))
	if opt.get("write", "") == "fixtures":
		_write_fixtures()
		quit(0)
		return
	spells = "spells" in opt
	cast_tech = float(opt.get("casttech", "1.0"))
	tap = opt.get("tap", "0") == "1"
	slots = String(opt.get("slots", "")).split(",", false)
	armor = "armor" in opt
	hp_at = float(opt.get("hp", "1.0"))
	as_boss = "boss" in opt
	foe = opt.get("foe", "")
	pairs = "pairs" in opt
	bare = opt.get("pairs", "") == "bare"
	every = opt.get("pairs", "") == "all"
	fill = opt.get("chips", "")
	foes = int(opt.get("foes", "1"))
	seeds = int(opt.get("seeds", "3"))
	SECS = float(opt.get("secs", "30"))
	if opt.has("rolls"):
		var n: PackedStringArray = String(opt.rolls).split(":")
		rolls = [int(n[0]), int(n[-1])]
	neutral = "neutral" in opt
	seed(369)
	Sfx.enabled = false
	FxKit.enabled = false   # nobody looks (step 732): half the time of a pack
	# Timers land most hits, and they run after _process; a tween runs after them. Without it a freeze slips into the next tick and shifts
	# every other fight's rhythm (the `both` column moved by a third).
	create_tween().tween_method(_thaw, 0.0, 1.0, 1.0e6)
	await process_frame
	var world := Node3D.new()
	root.add_child(world)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(shape)
	world.add_child(floor_body)
	if armor:
		_add_armor(world, BuildStages.stage(StringName(opt.get("stage", "hard"))), StringName(opt.get("tier", "expected")), opt.get("part", "1/1"),
			opt.get("only", ""))
	for s in BuildStages.STAGES if not armor else []:
		if opt.get("stage", String(s.key)) != String(s.key):
			continue
		if spells:
			_add_spells(world, s, StringName(opt.get("tier", "expected")))
			continue
		for tier in BuildStages.TIERS:
			_add(world, s, tier, BuildStages.make(s.key, tier, line, kind))
	if opt.has("save"):
		var at := BuildStages.stage(StringName(opt.get("at", "skyreach")))
		var p := SaveService.load_progress(opt.save)
		if p == null or at.is_empty():
			print("FAIL no save at %s, or no stage %s" % [opt.save, opt.get("at", "skyreach")])
			quit(1)
			return
		_add(world, at, &"save", p)
	var t := 0.0
	while t < SECS:
		await physics_frame
		var step := 1.0 / Engine.physics_ticks_per_second
		if root.get_physics_process_delta_time() < step * 0.99:   # the tick itself, not time_scale: a bolt that lands sets that just before this, and _thaw undoes it in time (step 542)
			print("FAIL a freeze got through: the fights are slowing each other")
			quit(1)
			return
		t += step
		Reactions.clock_override = t   # their 3 s pause reads the wall clock, which has nothing to do with these seconds
		for c in cells:
			var pc: PlayerController = c.pc
			pc.global_position = c.at
			for i in c.pack.size():   # Tide drags them in, a heavy round shoves them
				c.pack[i].global_position = c.spots[i]
			pc.look_at(c.enemy.global_position, Vector3.UP)
			c["lost"] = float(c.get("lost", 0.0)) + maxf(0.0, pc.max_hp * hp_at - pc.hp) / pc.max_hp if t > step * 1.5 else 0.0
			pc.hp = pc.max_hp * hp_at
			c.hold -= step
			if foe != "" and _foe_blow(c, pc, step):
				continue
			if c.how == "free":
				pc.caster.mp = pc.caster.max_mp
			var release: bool = armor and (play == "charge" and c.held or play == "mix" and int(c.get("swings", 0)) == mix - 1)   # letting a full charge go doesn't wait for the tap's swing to end
			if pc._swing_cd > 0.0 and not release or pc._cast_lock > 0.0 or c.hold > 0.0:
				continue
			if c.charging >= 0:   # a staff's hold is full: the spell goes
				if pc.charged_cast(c.charging):
					c.casts += 1
				c.charging = -1
				continue
			if not c.how in ["swing", "own"] and not c.held and (c.how != "swing5" or t >= c.casts * 5.0) and _cast(c, t) or c.how in ["cast", "free"]:
				continue
			if play == "mix":   # two swings, then a held one
				c.swings = (int(c.get("swings", 0)) + 1) % mix
				if c.swings == 0:
					pc.charge_attack()
				else:
					pc.attack_once()
					c.hold = _to_charge(pc) if c.swings == mix - 1 else 0.0
				continue
			if play == "charge" and c.held:
				pc.charge_attack()
			else:
				pc.attack_once()
				c.hold = _to_charge(pc) if play == "charge" else 0.0
			c.held = not c.held
	if armor:
		_armor()
		quit(0)
		return
	if spells:
		_spells()
		quit(0)
		return
	_report(opt.get("csv", ""))
	quit(0)


## Seconds a fresh press has to hold: a Siege Board's signature has filled part of it (step 724).
func _to_charge(pc: PlayerController) -> float:
	return pc.charge_needed() * (1.0 - (pc.links.start() if pc.get("links") != null else 0.0))


## Step 724: the blow you guard or parry. True while the guard is up (no hitting then).
func _foe_blow(c: Dictionary, pc: PlayerController, step: float) -> bool:
	c["foe_t"] = float(c.get("foe_t", 1.0)) - step
	if pc.guarding:
		pc.guard_down()   # no button is held here, so the game would drop it anyway: GUARD_SECS is kept by foe_t below
	if c.foe_t > FOE_EVERY - GUARD_SECS:
		c.hold += step   # a charge waits for the guard
		return true
	if c.foe_t > 0.0 or pc._swing_cd > 0.0 or pc._cast_lock > 0.0:
		return false
	c.foe_t = FOE_EVERY
	pc.guard_up()
	pc._parry_t = 1.0 if foe == "parry" else 0.0
	pc._window_caught = false
	var blow := roundi(DamageCalc.physical(0.0, c.blow, 0.0, 1.0, pc.stats.defense, 0.0))
	c["blows_met"] = int(c.get("blows_met", 0)) + 1
	if c.blows_met % 3 == 0:   # every third one gets through, twice as hard: what a ward is worth
		pc.guard_down()
		pc._parry_t = 0.0
		pc.receive({"damage": blow * 2, "crit": false, "blocked": false}, c.enemy)
		return false
	pc.receive({"damage": blow, "crit": false, "blocked": false, "guardable": true}, c.enemy)
	if c.held and not (pc.get("links") != null and pc.links.worn("Siege Board") != null):   # only a Siege Board keeps the charge
		c.hold = pc.charge_needed()
	return true


func _add(world: Node3D, s: Dictionary, tier: StringName, p: PlayerProgress) -> void:
	var lv := BuildStages.enemy_level(s.key, p.level)
	var mid := _middle(s.region, lv, s.mode, p.equipment.weapon.weapon.ranged)
	var e := SliceContent.make_enemy(mid)
	e.setup(mid, lv, Enums.Variant.NORMAL, 3, s.mode)
	world.add_child(e)
	var at := Vector3(60.0 * cells.size(), 0.0, 0.0)
	e.global_position = at
	e.set_physics_process(false)
	_still(e)
	var c := {"stage": s, "tier": tier, "p": p, "enemy": e, "elv": lv, "mid": mid, "hp": e.max_hp, "def": e.stats.spirit if p.equipment.weapon.weapon.uses_wisdom() else e.stats.defense,
		"blow": e.stats.strength * e.dmg_mult, "hold": 0.0, "held": false,
		"pack": [e], "spots": [at], "how": "swing", "casts": 0, "dry": -1.0, "charging": -1}
	if neutral:
		e.stats.resistances.fill(0.0)
	e.max_hp = POOL
	e.hp = POOL
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(p.form_id))
	world.add_child(pc)
	pc.rng.seed = 369
	pc.build.rng.seed = 369
	c.pc = pc
	c.at = at + Vector3(0, 0, e.hit_radius() + pc.weapon.reach * 0.6)
	pc.global_position = c.at
	var b := SliceContent.make_enemy(BOSS[s.region])
	b.setup(BOSS[s.region], lv + BOSS_LEAD, Enums.Variant.NORMAL, 3, s.mode)
	c.boss_hp = b.max_hp
	c.boss_def = b.stats.spirit if pc.weapon.uses_wisdom() else b.stats.defense
	b.free()
	for i in range(1, foes if armor else 1):   # two a side of the first, in reach of a swing
		var o := SliceContent.make_enemy(mid)
		o.setup(mid, lv, Enums.Variant.NORMAL, 3, s.mode)
		world.add_child(o)
		var side := deg_to_rad(24.0 * ((i + 1) / 2) * (1 if i % 2 == 1 else -1))
		var spot: Vector3 = c.at + (at - c.at).rotated(Vector3.UP, side)
		o.global_position = spot
		o.set_physics_process(false)
		if neutral:
			o.stats.resistances.fill(0.0)
		o.max_hp = POOL
		o.hp = POOL
		_still(o)
		c.pack.append(o)
		c.spots.append(spot)
	cells.append(c)


## A training enemy's body never moves: its model and plates needn't work (step 732).
func _still(e: Enemy) -> void:
	for n in e.get_children():
		if n is Node3D and not n is CollisionShape3D:
			n.process_mode = Node.PROCESS_MODE_DISABLED


## The SPELLS page's seven fights for one stage, all in the same tier's kit. The enemy has no resistances, so a kind that likes fire doesn't
## decide the answer.
const HOWS := ["swing", "swing+", "own", "mix", "cast", "free", "swing5"]

func _add_spells(world: Node3D, s: Dictionary, tier: StringName) -> void:
	for how in HOWS:
		var p := BuildStages.make(s.key, tier, line, kind if how.begins_with("swing") else &"caster")
		p.tech.values[Enums.WeaponType.CAST] = float(BuildStages.KITS[s.key][tier].tech) * cast_tech
		_add(world, s, tier, p)
		var c: Dictionary = cells[-1]
		c.how = how
		c.enemy.stats.resistances.fill(0.0)
		if not slots.is_empty():
			c.pc.caster.slots.assign(Array(slots).map(func(id): return SliceContent.spell(StringName(id))))


## Step 519: every armor perk alone on the same kit, and the stacks no single perk shows. [core family, perk], [board family, perk].
const PLAIN := [["Bark Plate", &""], ["Bulwark Board", &""]]
const STACKS := [
	[["Cinder Coat", &"stoke"], ["Scout Board", &"slipstream"]],
	[["Storm Harness", &"live_wire"], ["Scout Board", &"hit_and_run"]],
	[["Storm Harness", &"overcharge"], ["Longsight Board", &"steady_hand"]],
	[["Gloam Shroud", &"festering"], ["Catalyst Board", &"residue"]],
	[["Gloam Shroud", &"harvest"], ["Catalyst Board", &"volatile"]],
	[["Bloodrust Cage", &"blood_price"], ["Siege Board", &"breaker"]],
	[["Bloodrust Cage", &"red_line"], ["Siege Board", &"breaker"]],
]
var seeds := 3   # fights a row: crits and procs are dice (seeds=1: a quick look)

func _add_armor(world: Node3D, s: Dictionary, tier: StringName, part: String, only: String) -> void:
	var sets: Array = []
	for f in SliceContent.ARMOR_FAMILIES.filter(func(x): return not ArmorPool.ORIGINAL.has(x) or x == "Scout Board"):
		var core := SliceContent.armor(f).slot == ArmorDef.Slot.CORE
		sets.append([[f, &""], PLAIN[1]] if core else [PLAIN[0], [f, &""]])
		for perk in ArmorPerks.pool(f):
			if _shows(perk):
				sets.append([[f, perk], PLAIN[1]] if core else [PLAIN[0], [f, perk]])
	sets += STACKS
	if only != "":
		sets = sets.filter(func(x): return Array(only.split(",")).any(func(f): return String(x[0][0]).begins_with(f) or String(x[1][0]).begins_with(f)))
	if pairs:
		sets = []
		for a in ["Bark Plate", "Bloodrust Cage"]:
			for b in ["Bulwark Board", "Siege Board"]:
				for n in [[0, 0], [1, 0], [0, 1], [1, 1], [3, 3]] if not bare else [[0, 0]]:
					sets.append([[a, &"", n[0]], [b, &"", n[1]]])
	if every:
		sets = []
		for a in SliceContent.ARMOR_FAMILIES.filter(func(x): return SliceContent.armor(x).slot == ArmorDef.Slot.CORE):
			for b in SliceContent.ARMOR_FAMILIES.filter(func(x): return SliceContent.armor(x).slot == ArmorDef.Slot.BOARD):
				if only == "" or Array(only.split(",")).any(func(f): return a.begins_with(f) or b.begins_with(f)):
					sets.append([[a, &""], [b, &""]] if rolls.is_empty() else [[a, &"", rolls[0]], [b, &"", rolls[1]]])
	var of := part.split("/")
	for set_ in [PLAIN] + range(sets.size()).filter(func(n): return n % int(of[1]) == int(of[0]) - 1).map(func(n): return sets[n]):
		for i in seeds:
			var p := BuildStages.make(s.key, tier, line, kind)
			if play == "cast":
				p.tech.values[Enums.WeaponType.CAST] = float(BuildStages.KITS[s.key][tier].tech)
			for a in set_:
				BuildPresets.wear(p, a[0], a[1])
				if a.size() > 2:   # pairs: only key-stat affixes, `a[2]` of them
					var g: GearItem = p.equipment.core if SliceContent.armor(a[0]).slot == ArmorDef.Slot.CORE else p.equipment.board
					var key: int = ArmorLinks.key_stat(a[0]) if ArmorLinks.has(a[0]) else Enums.Stat.DEF
					g.affixes = []
					for k in a[2]:
						g.affixes.append({"kind": "pct", "key": key, "value": (Tuning.AFFIX_PCT_BASE.hp if key == Enums.Stat.HP else Tuning.AFFIX_PCT_BASE.stat) * Tuning.AFFIX_PCT_GRADE_MULT[g.grade()]})
			if fill != "":
				for g: GearItem in [p.equipment.core, p.equipment.board]:
					g.unsocket_all()
					for n in g.chip_slots:
						g.socket(ChipDef.make(ChipDef.FAMILY_KEYS.find(fill) as ChipDef.Family, 1), n)
			_add(world, s, tier, p)
			var c: Dictionary = cells[-1]
			c.pc.rng.seed = 369 + i
			c.pc.build.rng.seed = 369 + i
			c.set = set_
			if play == "cast":
				c.how = "both"
			if as_boss:
				for o in c.pack:
					o.boss_rank = "boss"


## Whether a perk can do anything in these fights: one enemy, alone, that never dies or hits back, and nobody walks.
static func _shows(perk: StringName) -> bool:
	return ArmorPerks.rules(perk).any(func(r):
		return not r.get("trigger", &"") in [BuildEvents.KILL, BuildEvents.DOT_KILL, BuildEvents.TAKEN, BuildEvents.DODGE, BuildEvents.RUN] \
			and not r.get("mod", &"") in [BuildEvents.MOD_DODGE, BuildEvents.MOD_DMG_TAKEN, BuildEvents.MOD_BURST_RADIUS, BuildEvents.MOD_CHARGE_COST])


## dps = damage a second. A perk that needs a kill, a hit taken, a dodge or a run is left out: it would read as its piece's stats alone.
## % = of the first row. blows = plain blows survived.
func _armor() -> void:
	print("\nARMOR  %s line, %s kit, play=%s, HP held at %d%%%s, %d x %d s a row" % [line, kind, play, roundi(hp_at * 100), ", boss" if as_boss else "", seeds, int(SECS)])
	var base := 0.0
	for i in range(0, cells.size(), seeds):
		var row := cells.slice(i, i + seeds)
		var dps := row.map(func(c): return c.pack.reduce(func(sum, o): return sum + POOL - o.hp, 0.0) / SECS)
		var mean: float = dps.reduce(func(a, b): return a + b) / seeds
		base = mean if i == 0 else base
		var pc: PlayerController = row[0].pc
		var hurt := DamageCalc.physical(0.0, row[0].blow, 0.0, 1.0, pc.stats.defense, 0.0)
		print("%-58s %7d  %4d%%  (%d-%d)  blows %5.1f" % [" + ".join(row[0].set.map(func(a): return a[0] + (": " + ArmorPerks.display_name(a[1]) if a[1] != &"" else "") + (" +%d" % a[2] if a.size() > 2 and a[2] > 0 else ""))),
			mean, roundi(mean / base * 100), roundi(dps.min() / base * 100), roundi(dps.max() / base * 100), pc.max_hp / hurt] + ("  lost %3d%% a min" % roundi(row.reduce(func(a, c): return a + c.lost, 0.0) / seeds * 60.0 / SECS * 100.0) if foe != "" else ""))


## Casts the form's strongest damage spell that is ready. False when there is none (`dry` = the first time MP was the reason).
func _cast(c: Dictionary, t: float) -> bool:
	var pc: PlayerController = c.pc
	var best: SpellDef = null
	var short := false
	for s: SpellDef in pc.caster.slots:
		if not s.shape in SpellDef.HARMFUL:
			if not slots.is_empty() and s.shape in [SpellDef.Shape.BUFF, SpellDef.Shape.WARD] and pc.caster.can_cast(s) and pc.cast(s):
				return true
			continue
		short = short or pc.caster.mp < pc.caster.cost(s)
		if pc.caster.can_cast(s) and (best == null or s.mult > best.mult):
			best = s
	if best != null and pc.weapon.charges_spells and not tap:   # held into a charged cast (row SP5)
		c.charging = pc.caster.slots.find(best)
		c.hold = pc.charge_needed()
		return true
	if best != null and pc.cast(best):
		c.casts += 1
		return true
	if short and c.dry < 0.0:
		c.dry = t
	return false


## SPELLS (steps 509, 512, docs/PLAN-new-forms.md section 9). Damage a second on one target that stands still and never hits back.
## weapon = the `kind` build only swinging; +1in5s = the same build casting once every 5 s; +cast = the same build casting whenever MP allows; own = the caster build only swinging (% of
## weapon); both = it casting whenever MP allows; spells = it only casting; free = the same with endless MP. The rules (! marks a miss,
## past the few points of noise a 30 s fight has): both is never under own, one cast in 5 s costs a weapon build nothing you can measure,
## casting without a pause costs it 15% at most, and spells alone stay under half of weapon.
func _spells() -> void:
	print("\nSPELLS  %s line, %s tier, Cast tech x%.2f of the weapon's, %d game seconds a fight" % [line, cells[0].tier, cast_tech, int(SECS)])
	print("%-16s %3s | %6s %6s %6s | %6s %5s %6s | %6s %5s | %6s %5s | %4s %5s %5s  %s" % ["entering", "lv", "weapon", "+1in5s", "+cast", "own", "", "both", "spells", "", "free", "", "WIS", "MP", "short", "casts: + / both / spells"])
	for i in range(0, cells.size(), HOWS.size()):
		var row := cells.slice(i, i + HOWS.size())
		var d := row.map(func(c): return (POOL - c.enemy.hp) / SECS)
		var pc: PlayerController = row[4].pc
		var pct := func(a: float, b: float) -> String: return "%d%%" % roundi(a / b * 100)
		var why := []
		if d[1] < d[0] * 0.85:
			why.append("casting costs a weapon build damage")
		if d[6] < d[0] * 0.94:
			why.append("one cast in 5 s costs a weapon build damage")
		if d[3] < d[2] * 0.97:
			why.append("casting costs a caster build damage")
		if d[4] > d[0] * 0.5 and not pc.weapon.uses_wisdom():   # a casting weapon is meant to live off its spells
			why.append("spells alone too strong")
		print("%-16s %3d | %6d %6s %6s | %6d %5s %6s | %6d %5s | %6d %5s | %4d %5d %5s  %d / %d / %d%s" % [row[0].stage.name + ("*" if row[0].stage.est else ""), pc.progress.level,
			d[0], pct.call(d[6], d[0]), pct.call(d[1], d[0]), d[2], pct.call(d[2], d[0]), pct.call(d[3], d[2]), d[4], pct.call(d[4], d[0]), d[5], pct.call(d[5], d[0]),
			pc.stats.wisdom, pc.caster.max_mp, "%.0f s" % row[4].dry if row[4].dry >= 0.0 else "never", row[1].casts, row[3].casts, row[4].casts,
			"  ! " + ", ".join(why) if not why.is_empty() else ""])
	print("* = an estimated stage. short = when only casting first ran out of MP. ! = breaks a rule of docs/PLAN-new-forms.md section 9")


## The region's middle regular at this level: the median by HP behind its defence. A ranged weapon never gets the Starshell Sentinel (step 539):
## its shell throws every shot back until the Starhook pulls it off, so the Skyreach read a wand at a quarter of its damage.
func _middle(region: String, lv: int, mode: int, ranged := false) -> String:
	var list: Array = []
	for k in KINDS[region]:
		if ranged and k == "Starshell Sentinel":
			continue
		var e := SliceContent.make_enemy(k)
		e.setup(k, lv, Enums.Variant.NORMAL, 3, mode)
		list.append([e.max_hp / DamageCalc.mitigation(e.stats.defense), k])
		e.free()
	list.sort()
	return list[list.size() / 2][1]


func _report(csv: String) -> void:
	print("\nPOWER TABLE  %s line (%s), %s build, play=%s, %d s a fight" % [line, BuildStages.weapon_instead if BuildStages.weapon_instead != "" else BuildStages.WEAPON[line], kind, play, int(SECS)])
	print("%-16s %-9s %3s %4s %6s %6s %5s %8s %7s %7s %6s %6s" % ["entering", "tier", "lv", "foe", "HP", "DEF", "atk", "dps", "regular", "elite", "boss", "blows"])
	var out := ["stage,tier,est,level,enemy_level,middle,hp,def,atk,str,dps,x_thin,regular_s,elite_s,boss_s,blows"]
	var off := 0
	var thin := {}
	for c in cells:
		var pc: PlayerController = c.pc
		var dps: float = (POOL - c.enemy.hp) / SECS
		var raw := dps / DamageCalc.mitigation(c.def)
		var st := pc.stats
		var em := VariantRoller.mults(Enums.Variant.ELITE)
		var reg: float = c.hp / dps
		var elite: float = c.hp * em.hp / (raw * DamageCalc.mitigation(c.def * em.def))
		var boss: float = c.boss_hp / (raw * DamageCalc.mitigation(c.boss_def))
		var hurt := DamageCalc.physical(0.0, c.blow, 0.0, 1.0, st.defense, 0.0) * (1.0 + pc.progress.equipment.glass_taken())
		var blows := pc.max_hp / hurt
		if c.tier == &"thin":
			thin[c.stage.key] = dps
		var x: float = dps / thin[c.stage.key]
		var why := BuildStages.judge(c.tier, reg, blows, x)
		off += 1 if why != "" else 0
		print("%-16s %-9s %3d %4d %6d %6d %5d %8d %6.1fs %6.1fs %5ds %6.1f  x%.1f%s%s" % [c.stage.name + ("*" if c.stage.est else ""), c.tier,
			pc.progress.level, c.elv, pc.max_hp, st.defense, pc.weapon_item.shown_atk(), dps, reg, elite, boss, blows, x,
			"  ! " if why != "" else "", why])
		out.append(",".join([c.stage.key, c.tier, c.stage.est, pc.progress.level, c.elv, c.mid, roundi(pc.max_hp), roundi(st.defense),
			roundi(pc.weapon_item.shown_atk()), roundi(st.strength), roundi(dps), snappedf(x, 0.01), snappedf(reg, 0.01),
			snappedf(elite, 0.1), roundi(boss), snappedf(blows, 0.1)].map(func(v): return str(v))))
	if cells.size() >= BuildStages.STAGES.size() * BuildStages.TIERS.size():
		_boss_grid()
	print("* = an estimated stage (no measured arrival yet)\n%d off target" % off)
	if csv != "":
		var f := FileAccess.open(csv, FileAccess.WRITE)
		f.store_string("\n".join(out) + "\n")


## The bot's region starts: each keeps its story flags, records, disks and spare gear; level, form, trees, tech and worn
## gear become the stage's expected build. The Spire's fixture is a measured bot run and is left alone.
func _write_fixtures() -> void:
	for key in [&"gloamfen", &"aetherworks", &"skyreach"]:
		var path := RegionDef.by_key(String(key)).entry_fixture()
		var p := SaveService.load_progress(path)
		p.level = BuildStages.stage(key).level
		p.xp = 0
		p.inventory.gear.clear()
		p.equipment = Equipment.new()
		p.fav_weapons = [null, null, null, null]
		p.modes_unlocked = []   # a player on their first Normal run has no other mode open (step 341)
		p.tree_nodes.clear()
		p.ascendancy.clear()
		BuildStages.equip_kit(p, BuildStages.KITS[key][&"expected"], BuildStages.form_at(key, line), kind, true)
		print("%s %s" % ["wrote" if SaveService.save(p, path) else "FAILED", path])


## Step 385: every boss in every mode. Levels a region is met at (Hard's are the Hard start plus what the bot gained per dungeon; Very
## Hard's and Nightmare's are guesses); damage a second between two measured rows is interpolated by level.
const BOSSES := {"saltmere": ["Sluiceguard", "Spire Leviathan", "Tolmarrow", "Lode Warden", "Wickgulper"], "gloamfen": ["Thornwarden", "Gloam Matriarch", "Bellwether"],
	"aetherworks": ["Patient Nine", "Custodian", "Specimen Zero", "Klaxon"], "skyreach": ["Solarch", "Lunarch", "Astrarch", "Zenith Sovereign", "Vesper"]}
const MET_AT := {"saltmere": [8, 60, 87, 99], "gloamfen": [18, 66, 91, 99], "aetherworks": [44, 74, 95, 99], "skyreach": [54, 80, 98, 99]}


func _boss_grid() -> void:
	var raw := {}
	for tier in BuildStages.TIERS:
		raw[tier] = []
		for c in cells:
			if c.tier == tier:
				raw[tier].append([c.pc.progress.level, (POOL - c.enemy.hp) / SECS / DamageCalc.mitigation(c.def)])
	print("\nBOSSES: nonstop seconds to kill, thin / expected / strong (a boss's openings, dives and shields come on top)")
	print("%-18s %s" % ["", " ".join(Enums.MODE_NAMES.map(func(m): return "%-22s" % m))])
	for region in BOSSES:
		for b in BOSSES[region]:
			var cols: Array = []
			for m in 4:
				var plv: int = MET_AT[region][m]
				var r := RegionDef.by_key(region)
				var band := r.dungeon_band_for(m)
				var e := SliceContent.make_enemy(b)
				e.setup(b, Difficulty.enemy_level(band.x, band.y, plv, m) + BOSS_LEAD + (Tuning.KB_FLOOR_LEVELS if e is Knellborn else 0), Enums.Variant.NORMAL, 3, m)
				var ts: Array = BuildStages.TIERS.map(func(t): return "%d" % roundi(e.max_hp / (_at_level(raw[t], plv) * DamageCalc.mitigation(e.stats.defense))))
				cols.append("%-22s" % (" / ".join(ts)))
				e.free()
			print("%-18s %s" % [b, " ".join(cols)])


## Damage a second at player level `lv`, on a log line between the rows either side.
func _at_level(rows: Array, lv: float) -> float:
	for i in range(1, rows.size()):
		if lv <= rows[i][0]:
			var t := clampf((lv - rows[i - 1][0]) / float(rows[i][0] - rows[i - 1][0]), 0.0, 1.0)
			return exp(lerpf(log(rows[i - 1][1]), log(rows[i][1]), t))
	return rows[-1][1]
